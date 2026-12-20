import ELK from 'elkjs/lib/elk.bundled.js';
import type {
  BreakpointKey,
  CanonicalVerse,
  ClauseProjection,
  MapEdge,
  MapNode,
  PrecomputedLayout,
} from '@ayahatlas/shared-types';

const elk = new ELK();

export const BREAKPOINT_DIMENSIONS: Record<BreakpointKey, { nodeW: number; nodeH: number; gapX: number; gapY: number }> = {
  compact_phone: { nodeW: 268, nodeH: 78, gapX: 28, gapY: 42 },
  large_phone: { nodeW: 320, nodeH: 82, gapX: 34, gapY: 46 },
  tablet_desktop: { nodeW: 256, nodeH: 88, gapX: 52, gapY: 56 },
};

/**
 * Splits a canonical immutable verse into non-destructive Unicode code-point slices (PD-14).
 * Guarantees exact byte-for-byte reassembly of `verse.text_uthmani`.
 */
export function buildTwoPartClauseProjection(params: {
  projectionIdPrefix: string;
  hubNodeId: string;
  tailNodeId: string;
  verse: CanonicalVerse;
  prefixSubstring: string;
}): ClauseProjection[] {
  const full = params.verse.text_uthmani;
  const idx = full.indexOf(params.prefixSubstring);
  if (idx !== 0) {
    throw new Error(
      `Prefix "${params.prefixSubstring}" does not match start of ${params.verse.edition_id} ${params.verse.surah_number}:${params.verse.verse_number}`
    );
  }
  const splitCp = Array.from(params.prefixSubstring).length;
  const totalCp = Array.from(full).length;
  return [
    {
      projection_id: `${params.projectionIdPrefix}-hub`,
      node_id: params.hubNodeId,
      canonical_verse_uid: params.verse.verse_uid,
      edition_id: params.verse.edition_id,
      surah_number: params.verse.surah_number,
      verse_number: params.verse.verse_number,
      start_codepoint: 0,
      end_codepoint: splitCp,
      display_role: 'stem_hub',
      order_in_verse: 0,
    },
    {
      projection_id: `${params.projectionIdPrefix}-tail`,
      node_id: params.tailNodeId,
      canonical_verse_uid: params.verse.verse_uid,
      edition_id: params.verse.edition_id,
      surah_number: params.verse.surah_number,
      verse_number: params.verse.verse_number,
      start_codepoint: splitCp,
      end_codepoint: totalCp,
      display_role: 'branch_tail',
      order_in_verse: 1,
    },
  ];
}

export function extractClauseSlice(verseText: string, projection: ClauseProjection): string {
  return Array.from(verseText).slice(projection.start_codepoint, projection.end_codepoint).join('');
}

/**
 * Deterministic ELK layout generator executed strictly in Content Studio / build scripts (ADR-003).
 */
export async function computeOverviewLayout(
  nodes: MapNode[],
  edges: MapEdge[],
  breakpoint: BreakpointKey
): Promise<PrecomputedLayout> {
  const dim = BREAKPOINT_DIMENSIONS[breakpoint];
  const visibleNodes = nodes.filter(
    (n) => n.node_type === 'thematic_section' || n.node_type === 'subsection'
  );
  const visibleIds = new Set(visibleNodes.map((n) => n.node_id));
  const visibleEdges = edges.filter(
    (e) =>
      visibleIds.has(e.from_node_id) &&
      visibleIds.has(e.to_node_id) &&
      e.relationship_type !== 'intro_conclusion'
  );

  const graph = {
    id: 'root',
    layoutOptions: {
      'elk.algorithm': 'layered',
      'elk.direction': 'DOWN',
      'elk.spacing.nodeNode': String(dim.gapX),
      'elk.layered.spacing.nodeNodeBetweenLayers': String(dim.gapY),
      'elk.padding': '[top=28,left=24,bottom=28,right=24]',
      'elk.edgeRouting': 'ORTHOGONAL',
    },
    children: visibleNodes.map((n) => ({
      id: n.node_id,
      width: n.node_type === 'subsection' && breakpoint === 'compact_phone' ? 148 : dim.nodeW,
      height: dim.nodeH,
    })),
    edges: visibleEdges.map((e) => ({
      id: e.edge_id,
      sources: [e.from_node_id],
      targets: [e.to_node_id],
    })),
  };

  const laid = (await elk.layout(graph)) as {
    width?: number;
    height?: number;
    children?: Array<{ id: string; x?: number; y?: number; width?: number; height?: number }>;
    edges?: Array<{
      id: string;
      sections?: Array<{
        startPoint: { x: number; y: number };
        bendPoints?: Array<{ x: number; y: number }>;
        endPoint: { x: number; y: number };
      }>;
    }>;
  };
  const positionedNodes = (laid.children ?? []).map((c) => ({
    node_id: c.id,
    x: Math.round(c.x ?? 0),
    y: Math.round(c.y ?? 0),
    width: Math.round(c.width ?? dim.nodeW),
    height: Math.round(c.height ?? dim.nodeH),
  }));

  const positionedEdges = (laid.edges ?? []).map((e) => {
    const pts: Array<{ x: number; y: number }> = [];
    for (const s of e.sections ?? []) {
      pts.push({ x: Math.round(s.startPoint.x), y: Math.round(s.startPoint.y) });
      for (const b of s.bendPoints ?? []) pts.push({ x: Math.round(b.x), y: Math.round(b.y) });
      pts.push({ x: Math.round(s.endPoint.x), y: Math.round(s.endPoint.y) });
    }
    return { edge_id: e.id, points: pts };
  });

  return {
    width: Math.round(laid.width ?? 360),
    height: Math.round(laid.height ?? 600),
    nodes: positionedNodes,
    edges: positionedEdges,
  };
}

export async function computeAllBreakpointLayouts(
  nodes: MapNode[],
  edges: MapEdge[]
): Promise<Record<BreakpointKey, PrecomputedLayout>> {
  const [compact_phone, large_phone, tablet_desktop] = await Promise.all([
    computeOverviewLayout(nodes, edges, 'compact_phone'),
    computeOverviewLayout(nodes, edges, 'large_phone'),
    computeOverviewLayout(nodes, edges, 'tablet_desktop'),
  ]);
  return { compact_phone, large_phone, tablet_desktop };
}
