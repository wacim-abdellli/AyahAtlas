import crypto from 'node:crypto';
import { z } from 'zod';
import type {
  AudioEdition,
  CanonicalVerse,
  MindMapDocument,
  QuranEdition,
  QuranSourceRecord,
  ValidationReport,
  ValidatorCheckResult,
  VerseEditionAlignment,
} from '@ayahatlas/shared-types';

export const VALIDATOR_VERSION = '1.0.0';

export const SemanticRelationshipSchema = z.enum([
  'sequential',
  'thematic',
  'parallel',
  'contrast',
  'cause_consequence',
  'chronological',
  'question_answer',
  'intro_conclusion',
  'supporting',
]);

export const MindMapDocumentSchema = z.object({
  schema_version: z.literal('1.0.0'),
  surah_number: z.number().int().min(1).max(114),
  surah_name_ar: z.string().min(1),
  surah_name_en: z.string().min(1),
  surah_name_fr: z.string().min(1),
  revelation_place: z.enum(['makkah', 'madinah']),
  map_version: z.string().min(1),
  status: z.enum([
    'draft',
    'ai_analysis_pending',
    'ai_review_failed',
    'awaiting_owner_review',
    'beta_published',
    'awaiting_qualified_review',
    'approved',
    'published',
    'archived',
    'superseded',
  ]),
  edition_bindings: z.array(
    z.object({
      edition_id: z.string().min(1),
      expected_verse_count: z.number().int().min(3),
      sha256_surah_hash: z.string().length(64),
    })
  ).min(1),
  nodes: z.array(
    z.object({
      node_id: z.string().min(1),
      parent_node_id: z.string().nullable(),
      node_type: z.enum(['theme', 'thematic_section', 'subsection', 'verse_ref', 'shared_stem_hub']),
      order_index: z.number().int().min(0),
      layout_preset: z.enum([
        'layered_vertical_rtl',
        'horizontal_sequence_rtl',
        'two_sided_comparison',
        'hierarchical_tree',
        'radial_hub',
        'nested_thematic_groups',
        'shared_stem_fan',
      ]),
      title_i18n: z.object({ ar: z.string().min(1), en: z.string().optional(), fr: z.string().optional() }),
      hint_i18n: z.object({ ar: z.string(), en: z.string().optional(), fr: z.string().optional() }).optional(),
      color_token: z.enum([
        'theme_slate_teal',
        'theme_indigo',
        'theme_amber_ochre',
        'theme_emerald_earth',
        'theme_sage_garden',
        'theme_terracotta',
        'theme_deep_gold',
      ]),
      icon_key: z.string().optional(),
      complexity_min: z.enum(['simple', 'standard', 'advanced']),
      edition_ranges: z.record(z.object({ start_verse: z.number().int().min(1), end_verse: z.number().int().min(1) })),
      source_citations: z.array(
        z.object({
          source_id: z.string().min(1),
          reference_locator: z.string().min(1),
          citation_kind: z.enum(['thematic_summary', 'linguistic_note', 'historical_context', 'relationship_basis']),
        })
      ),
      is_editorial_hypothesis: z.boolean(),
    })
  ).min(1),
  clause_projections: z.array(
    z.object({
      projection_id: z.string().min(1),
      node_id: z.string().min(1),
      canonical_verse_uid: z.string().min(1),
      edition_id: z.string().min(1),
      surah_number: z.number().int().min(1).max(114),
      verse_number: z.number().int().min(1),
      start_codepoint: z.number().int().min(0),
      end_codepoint: z.number().int().min(1),
      display_role: z.enum(['stem_hub', 'branch_tail', 'standalone_full']),
      order_in_verse: z.number().int().min(0),
    })
  ),
  edges: z.array(
    z.object({
      edge_id: z.string().min(1),
      from_node_id: z.string().min(1),
      to_node_id: z.string().min(1),
      relationship_type: SemanticRelationshipSchema,
      label_i18n: z.object({ ar: z.string().min(1), en: z.string().optional(), fr: z.string().optional() }),
      rationale_i18n: z.object({ ar: z.string(), en: z.string().optional(), fr: z.string().optional() }).optional(),
      source_citations: z.array(
        z.object({
          source_id: z.string().min(1),
          reference_locator: z.string().min(1),
          citation_kind: z.enum(['thematic_summary', 'linguistic_note', 'historical_context', 'relationship_basis']),
        })
      ),
      is_editorial_hypothesis: z.boolean(),
    })
  ),
  precomputed_layouts: z.object({
    compact_phone: z.any(),
    large_phone: z.any(),
    tablet_desktop: z.any(),
  }),
  bound_audio_edition_ids: z.array(z.string()).optional(),
});

export interface ValidationContext {
  editions: QuranEdition[];
  sources: QuranSourceRecord[];
  versesByEdition: Record<string, CanonicalVerse[]>;
  alignments: VerseEditionAlignment[];
  audioEditions: AudioEdition[];
}

function sha256Text(text: string): string {
  return crypto.createHash('sha256').update(Buffer.from(text, 'utf8')).digest('hex');
}

export function assertSourceAllowedForAi(source: QuranSourceRecord): void {
  if (!source.ai_processing_ok) {
    throw new Error(
      `AI_POLICY_BLOCK: Source '${source.source_id}' forbids AI processing/training/evaluation.`
    );
  }
}

export function runAllValidators(doc: MindMapDocument, ctx: ValidationContext): ValidationReport {
  const checks: ValidatorCheckResult[] = [];
  const editionMap = new Map(ctx.editions.map((e) => [e.edition_id, e]));
  const nodeMap = new Map(doc.nodes.map((n) => [n.node_id, n]));
  const primarySectionNodes = doc.nodes.filter((n) => n.node_type === 'thematic_section');
  const verseByUid = new Map<string, CanonicalVerse>();

  for (const list of Object.values(ctx.versesByEdition)) {
    for (const v of list) verseByUid.set(v.verse_uid, v);
  }

  // V-01: Canonical text hash integrity
  {
    const errors: string[] = [];
    for (const binding of doc.edition_bindings) {
      const verses = ctx.versesByEdition[binding.edition_id] ?? [];
      for (const v of verses) {
        const computed = sha256Text(v.text_uthmani);
        if (computed !== v.sha256_verse_hash) {
          errors.push(`Hash mismatch on ${binding.edition_id} ${v.surah_number}:${v.verse_number}`);
        }
      }
    }
    checks.push({ code: 'V-01', name: 'Canonical Text Hash Integrity', passed: errors.length === 0, details: errors });
  }

  // V-02: Edition identity integrity
  {
    const errors: string[] = [];
    for (const binding of doc.edition_bindings) {
      if (!editionMap.has(binding.edition_id)) {
        errors.push(`Unknown edition_id: ${binding.edition_id}`);
      }
    }
    checks.push({ code: 'V-02', name: 'Edition Identity Integrity', passed: errors.length === 0, details: errors });
  }

  // V-03: Contiguous full coverage in every bound edition
  {
    const errors: string[] = [];
    for (const binding of doc.edition_bindings) {
      const seen = new Set<number>();
      for (const sec of primarySectionNodes) {
        const r = sec.edition_ranges[binding.edition_id];
        if (!r) {
          errors.push(`Section ${sec.node_id} missing range for ${binding.edition_id}`);
          continue;
        }
        for (let v = r.start_verse; v <= r.end_verse; v++) seen.add(v);
      }
      for (let v = 1; v <= binding.expected_verse_count; v++) {
        if (!seen.has(v)) errors.push(`Missing verse ${doc.surah_number}:${v} in ${binding.edition_id}`);
      }
    }
    checks.push({ code: 'V-03', name: 'Contiguous Full Verse Coverage', passed: errors.length === 0, details: errors });
  }

  // V-04: No duplicate primary verse ownership across thematic_section nodes
  {
    const errors: string[] = [];
    for (const binding of doc.edition_bindings) {
      const owner = new Map<number, string>();
      for (const sec of primarySectionNodes) {
        const r = sec.edition_ranges[binding.edition_id];
        if (!r) continue;
        for (let v = r.start_verse; v <= r.end_verse; v++) {
          const prev = owner.get(v);
          if (prev) {
            errors.push(`Verse ${v} (${binding.edition_id}) assigned to both ${prev} and ${sec.node_id}`);
          } else {
            owner.set(v, sec.node_id);
          }
        }
      }
    }
    checks.push({ code: 'V-04', name: 'No Duplicate Primary Ownership', passed: errors.length === 0, details: errors });
  }

  // V-05: Valid verse ranges
  {
    const errors: string[] = [];
    const expectedMap = new Map(doc.edition_bindings.map((b) => [b.edition_id, b.expected_verse_count]));
    for (const node of doc.nodes) {
      for (const [edId, range] of Object.entries(node.edition_ranges)) {
        const maxV = expectedMap.get(edId);
        if (!maxV) {
          errors.push(`Node ${node.node_id} references unbound edition ${edId}`);
          continue;
        }
        if (range.start_verse < 1 || range.end_verse < range.start_verse || range.end_verse > maxV) {
          errors.push(`Node ${node.node_id} has invalid range ${range.start_verse}-${range.end_verse} for ${edId} (max ${maxV})`);
        }
      }
    }
    checks.push({ code: 'V-05', name: 'Valid Verse Ranges', passed: errors.length === 0, details: errors });
  }

  // V-06: Cross-edition alignment span consistency
  {
    const errors: string[] = [];
    if (doc.edition_bindings.length >= 2) {
      const primary = doc.edition_bindings[0]!.edition_id;
      const secondary = doc.edition_bindings[1]!.edition_id;
      const spans = ctx.alignments.filter(
        (a) =>
          a.surah_number === doc.surah_number &&
          a.from_edition_id === primary &&
          a.to_edition_id === secondary
      );
      if (spans.length === 0) {
        errors.push(`No alignments found between ${primary} and ${secondary} for Surah ${doc.surah_number}`);
      } else {
        for (const sec of primarySectionNodes) {
          const rA = sec.edition_ranges[primary];
          const rB = sec.edition_ranges[secondary];
          if (!rA || !rB) continue;
          const matching = spans.filter(
            (s) => s.from_start_verse >= rA.start_verse && s.from_end_verse <= rA.end_verse
          );
          if (matching.length === 0) {
            errors.push(`Section ${sec.node_id} spans break alignment boundary in ${primary}`);
            continue;
          }
          const mappedStart = Math.min(...matching.map((m) => m.to_start_verse));
          const mappedEnd = Math.max(...matching.map((m) => m.to_end_verse));
          if (mappedStart !== rB.start_verse || mappedEnd !== rB.end_verse) {
            errors.push(
              `Section ${sec.node_id} misaligned: ${primary} ${rA.start_verse}-${rA.end_verse} maps to ${secondary} ${mappedStart}-${mappedEnd}, got ${rB.start_verse}-${rB.end_verse}`
            );
          }
        }
      }
    }
    checks.push({ code: 'V-06', name: 'Cross-Edition Alignment Consistency', passed: errors.length === 0, details: errors });
  }

  // V-07: Non-destructive Clause Projection Reassembly (PD-14)
  {
    const errors: string[] = [];
    const grouped = new Map<string, typeof doc.clause_projections>();
    for (const p of doc.clause_projections) {
      if (!nodeMap.has(p.node_id)) errors.push(`Projection ${p.projection_id} references unknown node ${p.node_id}`);
      const list = grouped.get(p.canonical_verse_uid) ?? [];
      list.push(p);
      grouped.set(p.canonical_verse_uid, list);
    }
    for (const [uid, slices] of grouped.entries()) {
      const verse = verseByUid.get(uid);
      if (!verse) {
        errors.push(`Projection references unknown canonical_verse_uid ${uid}`);
        continue;
      }
      const cps = Array.from(verse.text_uthmani);
      const sorted = [...slices].sort((a, b) => a.order_in_verse - b.order_in_verse);
      const rebuilt = sorted.map((s) => cps.slice(s.start_codepoint, s.end_codepoint).join('')).join('');
      if (rebuilt !== verse.text_uthmani) {
        errors.push(
          `Clause projection mismatch for ${verse.edition_id} ${verse.surah_number}:${verse.verse_number} (rebuilt len ${Array.from(rebuilt).length} vs canonical ${cps.length})`
        );
      }
    }
    checks.push({ code: 'V-07', name: 'Clause Projection Exact Reassembly', passed: errors.length === 0, details: errors });
  }

  // V-08: Graph hierarchy & acyclicity
  {
    const errors: string[] = [];
    for (const n of doc.nodes) {
      if (n.parent_node_id && !nodeMap.has(n.parent_node_id)) {
        errors.push(`Node ${n.node_id} has missing parent ${n.parent_node_id}`);
      }
      const visited = new Set<string>();
      let cur: string | null = n.node_id;
      while (cur) {
        if (visited.has(cur)) {
          errors.push(`Cycle detected in parent hierarchy at ${cur}`);
          break;
        }
        visited.add(cur);
        cur = nodeMap.get(cur)?.parent_node_id ?? null;
      }
    }
    checks.push({ code: 'V-08', name: 'Hierarchy Validity & Acyclicity', passed: errors.length === 0, details: errors });
  }

  // V-09: Zero orphan nodes
  {
    const errors: string[] = [];
    const connected = new Set<string>();
    for (const e of doc.edges) {
      connected.add(e.from_node_id);
      connected.add(e.to_node_id);
    }
    for (const n of doc.nodes) {
      if (n.parent_node_id === null && n.node_type !== 'theme' && !connected.has(n.node_id)) {
        errors.push(`Orphan non-theme node: ${n.node_id}`);
      }
    }
    checks.push({ code: 'V-09', name: 'Zero Orphan Nodes', passed: errors.length === 0, details: errors });
  }

  // V-10: No broken edge endpoints
  {
    const errors: string[] = [];
    for (const e of doc.edges) {
      if (!nodeMap.has(e.from_node_id)) errors.push(`Edge ${e.edge_id} missing from_node ${e.from_node_id}`);
      if (!nodeMap.has(e.to_node_id)) errors.push(`Edge ${e.edge_id} missing to_node ${e.to_node_id}`);
    }
    checks.push({ code: 'V-10', name: 'No Broken Edge Endpoints', passed: errors.length === 0, details: errors });
  }

  // V-11: Typed semantic edges only (with non-empty Arabic label)
  {
    const errors: string[] = [];
    for (const e of doc.edges) {
      if (!SemanticRelationshipSchema.safeParse(e.relationship_type).success) {
        errors.push(`Edge ${e.edge_id} invalid relationship_type ${String(e.relationship_type)}`);
      }
      if (!e.label_i18n.ar.trim()) {
        errors.push(`Edge ${e.edge_id} missing Arabic label`);
      }
    }
    checks.push({ code: 'V-11', name: 'Typed Semantic Edges Only', passed: errors.length === 0, details: errors });
  }

  // V-12: Citation or explicit editorial hypothesis flag
  {
    const errors: string[] = [];
    for (const sec of primarySectionNodes) {
      if (sec.source_citations.length === 0 && !sec.is_editorial_hypothesis) {
        errors.push(`Section ${sec.node_id} lacks source citation and is not flagged as editorial hypothesis`);
      }
    }
    for (const edge of doc.edges) {
      if (edge.relationship_type !== 'sequential' && edge.source_citations.length === 0 && !edge.is_editorial_hypothesis) {
        errors.push(`Non-sequential edge ${edge.edge_id} (${edge.relationship_type}) lacks citation or hypothesis flag`);
      }
    }
    checks.push({ code: 'V-12', name: 'Citation / Hypothesis Grounding', passed: errors.length === 0, details: errors });
  }

  // V-13: Audio edition match & boundary audit lock
  {
    const errors: string[] = [];
    const audioMap = new Map(ctx.audioEditions.map((a) => [a.audio_edition_id, a]));
    const boundEditionIds = new Set(doc.edition_bindings.map((b) => b.edition_id));
    for (const aid of doc.bound_audio_edition_ids ?? []) {
      const audio = audioMap.get(aid);
      if (!audio) {
        errors.push(`Unknown audio_edition_id: ${aid}`);
        continue;
      }
      if (!boundEditionIds.has(audio.edition_id)) {
        errors.push(`AUDIO_EDITION_MISMATCH: audio ${aid} targets ${audio.edition_id} not bound to map`);
      }
      if (!audio.boundary_audit_ok) {
        errors.push(`AUDIO_AUDIT_PENDING: audio ${aid} has not passed boundary audit`);
      }
    }
    checks.push({ code: 'V-13', name: 'Audio Edition Lock & Boundary Audit', passed: errors.length === 0, details: errors });
  }

  // V-14: Schema & publishing metadata validity
  {
    const parsed = MindMapDocumentSchema.safeParse(doc);
    const errors = parsed.success
      ? []
      : parsed.error.issues.map((i) => `${i.path.join('.')}: ${i.message}`);
    checks.push({ code: 'V-14', name: 'Zod Schema & Publishing Metadata', passed: errors.length === 0, details: errors });
  }

  return {
    validator_version: VALIDATOR_VERSION,
    map_version: doc.map_version,
    overall_pass: checks.every((c) => c.passed),
    executed_at: new Date().toISOString(),
    checks,
  };
}
