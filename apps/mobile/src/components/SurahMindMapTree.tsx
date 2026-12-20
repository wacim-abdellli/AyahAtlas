import React, { useMemo, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import type { getThemeTokens } from '@ayahatlas/design-system';
import { buildClozePrompt, buildProgressiveHint, toArabicIndicDigits } from '@ayahatlas/domain';
import type { CanonicalVerse } from '@ayahatlas/shared-types';
import type { SurahTreeSpec, TreeBlock, TreeBranch, TreeVerseSlot } from '../data/surahTrees';

export type TreeHideMode = 'full' | 'first_words' | 'hidden' | 'cloze';

interface Props {
  spec: SurahTreeSpec;
  verses: CanonicalVerse[];
  isWarsh: boolean;
  tokens: ReturnType<typeof getThemeTokens>;
  quranFontFamily?: string;
  hideMode: TreeHideMode;
  zoom: number;
  playingVerse: number | null;
  onPlayVerse: (verseNum: number) => void;
  onPeekVerse: (verseNum: number) => void;
  revealedVerses: Record<number, boolean>;
}

function sliceLeadingWords(text: string, count: number): string {
  return text.trim().split(/\s+/).slice(0, count).join(' ');
}

function dropLeadingWords(text: string, count: number): string {
  const parts = text.trim().split(/\s+/);
  return parts.slice(count).join(' ');
}

/**
 * Interactive Visual Surah Mind-Map Tree Component.
 * Renders the ENTIRE Surah as a flowing, color-coded, branching tree of ayah bubbles
 * connected by crisp vertical lines, fork T-junctions, shared-stem hubs (أَلَمْ / لِنُخْرِجَ بِهِ),
 * and opposing side-by-side contrast columns — matching the founder's reference vision!
 */
export function SurahMindMapTree({
  spec,
  verses,
  isWarsh,
  tokens,
  quranFontFamily,
  hideMode,
  zoom,
  playingVerse,
  onPlayVerse,
  onPeekVerse,
  revealedVerses,
}: Props) {
  const [collapsed, setCollapsed] = useState<Record<string, boolean>>({});
  const s = tokens.surfaces;
  const verseByNum = useMemo(() => new Map(verses.map((v) => [v.verse_number, v])), [verses]);

  const fontSize = Math.round(18 * zoom);
  const lineHeight = Math.round(35 * zoom);

  function getVerseText(verseNum: number, skipLeading = 0): string {
    const v = verseByNum.get(verseNum);
    if (!v) return '';
    return skipLeading > 0 ? dropLeadingWords(v.text_uthmani, skipLeading) : v.text_uthmani;
  }

  function renderBubbleText(verseNum: number, displayText: string, colorText: string) {
    const revealed = !!revealedVerses[verseNum];
    if (hideMode === 'full' || revealed) {
      return (
        <Text
          style={{
            fontFamily: quranFontFamily,
            fontSize,
            lineHeight,
            color: colorText,
            textAlign: 'center',
          }}
        >
          {displayText}
        </Text>
      );
    }
    if (hideMode === 'first_words') {
      return (
        <Text
          style={{
            fontFamily: quranFontFamily,
            fontSize: Math.max(14, fontSize - 2),
            lineHeight: Math.max(26, lineHeight - 6),
            color: colorText,
            textAlign: 'center',
          }}
        >
          {buildProgressiveHint(displayText, 'first_words')}
        </Text>
      );
    }
    if (hideMode === 'cloze') {
      return (
        <Text
          style={{
            fontFamily: quranFontFamily,
            fontSize: Math.max(14, fontSize - 1),
            lineHeight: Math.max(28, lineHeight - 4),
            color: colorText,
            textAlign: 'center',
          }}
        >
          {buildClozePrompt(displayText, 2)
            .tokens.map((tk) => tk.text)
            .join(' ')}
        </Text>
      );
    }
    return (
      <Text style={{ fontSize: 13, color: s.textMuted, textAlign: 'center', paddingVertical: 6 }}>
        ••• اضغط للكشف •••
      </Text>
    );
  }

  function renderAyahBubble(
    slot: TreeVerseSlot,
    swatch: ReturnType<typeof getThemeTokens>['thematic'][keyof ReturnType<typeof getThemeTokens>['thematic']],
    compact = false
  ) {
    const vNum = isWarsh && slot.warshVerse ? slot.warshVerse : slot.verse;
    const text = getVerseText(vNum, slot.skipLeadingWords ?? 0);
    const isPlaying = playingVerse === vNum;
    const isHidden = hideMode !== 'full' && !revealedVerses[vNum];

    return (
      <Pressable
        key={`v-${vNum}-${slot.skipLeadingWords ?? 0}`}
        onPress={() => {
          if (isHidden) {
            onPeekVerse(vNum);
          } else {
            onPlayVerse(vNum);
          }
        }}
        style={[
          styles.bubble,
          compact && styles.bubbleCompact,
          {
            backgroundColor: isPlaying ? tokens.thematic.theme_emerald_earth.fill : swatch.fill,
            borderColor: isPlaying ? s.brandPrimary : swatch.stroke,
            borderWidth: isPlaying ? 2.5 : 1.5,
          },
        ]}
      >
        {/* Ornate Ayah Rosette Badge on corner */}
        <View style={[styles.rosette, { backgroundColor: s.bgSurface, borderColor: s.brandAccent }]}>
          <Text style={{ fontSize: 10, fontWeight: '700', color: s.brandAccent }}>
            {toArabicIndicDigits(vNum)}
          </Text>
        </View>

        {/* Subtle optional cue badge (؟ / ✓ / ⛰ / ☀ / 🌧 / 🌳) */}
        {slot.cueIcon && (
          <View style={[styles.cueBadge, { backgroundColor: s.bgSurface, borderColor: swatch.stroke }]}>
            <Text style={{ fontSize: 10, color: swatch.text, fontWeight: '700' }}>{slot.cueIcon}</Text>
          </View>
        )}

        {renderBubbleText(vNum, text, swatch.text)}
      </Pressable>
    );
  }

  function renderConnectorLine(color: string, height = 14) {
    return <View style={{ width: 2, height, backgroundColor: color, alignSelf: 'center', opacity: 0.65 }} />;
  }

  function renderBlock(block: TreeBlock, branch: TreeBranch, blockIdx: number) {
    const swatch = tokens.thematic[branch.colorToken];

    if (block.kind === 'single') {
      return (
        <View key={`${branch.branchId}-b${blockIdx}`} style={{ alignItems: 'center' }}>
          {blockIdx > 0 && renderConnectorLine(swatch.stroke, 12)}
          <View style={{ width: '90%' }}>{renderAyahBubble(block.slot, swatch)}</View>
        </View>
      );
    }

    if (block.kind === 'fork_row') {
      const hubVerseNum = block.stemHub
        ? isWarsh && block.stemHub.warshFromVerse
          ? block.stemHub.warshFromVerse
          : block.stemHub.fromVerse
        : null;
      const hubText =
        block.stemHub && hubVerseNum !== null
          ? sliceLeadingWords(getVerseText(hubVerseNum, 0), block.stemHub.leadingWords)
          : null;

      return (
        <View key={`${branch.branchId}-b${blockIdx}`} style={{ alignItems: 'center' }}>
          {blockIdx > 0 && renderConnectorLine(swatch.stroke, 10)}

          {/* Optional circular/oval shared-stem hub (e.g., أَلَمْ or لِنُخْرِجَ بِهِ) */}
          {hubText && (
            <>
              <View style={[styles.stemHub, { backgroundColor: s.bgSurface, borderColor: s.brandAccent }]}>
                <Text
                  style={{
                    fontFamily: quranFontFamily,
                    fontSize: Math.round(20 * zoom),
                    lineHeight: Math.round(34 * zoom),
                    color: s.textPrimary,
                    fontWeight: '700',
                    textAlign: 'center',
                  }}
                >
                  {hubText}
                </Text>
              </View>
              {renderConnectorLine(swatch.stroke, 8)}
            </>
          )}

          {/* Horizontal Tree Fork Bar */}
          <View style={[styles.forkBar, { width: block.slots.length === 3 ? '70%' : '54%', borderColor: swatch.stroke }]} />

          {/* Vertical Drop Stems + Child Pills (RTL order: first verse on RIGHT!) */}
          <View style={styles.forkRow}>
            {block.slots.map((sl) => (
              <View key={`f-${sl.verse}`} style={styles.forkCol}>
                <View style={{ width: 2, height: 8, backgroundColor: swatch.stroke, opacity: 0.65 }} />
                {renderAyahBubble(sl, swatch, block.slots.length >= 2)}
              </View>
            ))}
          </View>
        </View>
      );
    }

    // Two-sided Opposing Contrast Sub-Trees (Hellfire ↔ Paradise!)
    const rightSwatch = tokens.thematic[block.rightColor];
    const leftSwatch = tokens.thematic[block.leftColor];
    const rList = isWarsh ? block.rightWarshVerses : block.rightVerses;
    const lList = isWarsh ? block.leftWarshVerses : block.leftVerses;

    return (
      <View key={`${branch.branchId}-b${blockIdx}`} style={{ alignItems: 'center' }}>
        {renderConnectorLine(swatch.stroke, 10)}
        <View style={[styles.contrastPill, { backgroundColor: s.bgSurface, borderColor: s.brandAccent }]}>
          <Text style={{ fontSize: 11, fontWeight: '700', color: s.textPrimary }}>⇄ {block.labelAr}</Text>
        </View>
        <View style={[styles.forkBar, { width: '58%', borderColor: s.brandAccent }]} />

        {/* RTL: Right column = Transgressors (row-reverse keeps first item on RIGHT!) */}
        <View style={styles.contrastGrid}>
          <View style={styles.contrastCol}>
            <View style={{ width: 2, height: 8, backgroundColor: rightSwatch.stroke, alignSelf: 'center' }} />
            <View style={[styles.colHeader, { backgroundColor: rightSwatch.stroke }]}>
              <Text style={{ color: '#FFFFFF', fontSize: 11, fontWeight: '700', textAlign: 'center' }}>
                {block.rightHeaderAr}
              </Text>
            </View>
            {rList.map((vn) => (
              <View key={`rc-${vn}`} style={{ alignItems: 'center' }}>
                {renderConnectorLine(rightSwatch.stroke, 7)}
                {renderAyahBubble({ verse: vn }, rightSwatch, true)}
              </View>
            ))}
          </View>

          <View style={styles.contrastCol}>
            <View style={{ width: 2, height: 8, backgroundColor: leftSwatch.stroke, alignSelf: 'center' }} />
            <View style={[styles.colHeader, { backgroundColor: leftSwatch.stroke }]}>
              <Text style={{ color: '#FFFFFF', fontSize: 11, fontWeight: '700', textAlign: 'center' }}>
                {block.leftHeaderAr}
              </Text>
            </View>
            {lList.map((vn) => (
              <View key={`lc-${vn}`} style={{ alignItems: 'center' }}>
                {renderConnectorLine(leftSwatch.stroke, 7)}
                {renderAyahBubble({ verse: vn }, leftSwatch, true)}
              </View>
            ))}
          </View>
        </View>
      </View>
    );
  }

  return (
    <View style={styles.treeContainer}>
      {/* Ornate Root Surah Title Node */}
      <View style={[styles.rootBanner, { backgroundColor: s.bgSurface, borderColor: s.brandAccent }]}>
        <Text style={{ fontSize: 22, fontWeight: '700', color: s.brandPrimary, textAlign: 'center' }}>
          ﴾ {spec.nameAr} ﴿
        </Text>
        <Text style={{ fontSize: 12, color: s.textSecondary, textAlign: 'center', marginTop: 4 }}>
          {spec.centralThemeAr}
        </Text>
        <Text style={{ fontSize: 10, color: s.textMuted, textAlign: 'center', marginTop: 4 }}>
          اضغط على أي آية للاستماع • بدّل «أول كلمة / مخفي / فراغات» للاختبار داخل الشجرة
        </Text>
      </View>

      {/* Flowing Thematic Tree Branches */}
      {spec.branches.map((branch, idx) => {
        const swatch = tokens.thematic[branch.colorToken];
        const isClosed = !!collapsed[branch.branchId];
        return (
          <View key={branch.branchId} style={{ alignItems: 'center', width: '100%' }}>
            {/* Vertical trunk connector between branches */}
            <View style={{ width: 2, height: 14, backgroundColor: swatch.stroke, opacity: 0.7 }} />
            {branch.transitionFromPrevAr && (
              <View style={[styles.transitionBadge, { backgroundColor: s.bgSurface, borderColor: swatch.stroke }]}>
                <Text style={{ fontSize: 10, fontWeight: '700', color: swatch.text }}>
                  ↓ {branch.transitionFromPrevAr}
                </Text>
              </View>
            )}
            {branch.transitionFromPrevAr && (
              <View style={{ width: 2, height: 8, backgroundColor: swatch.stroke, opacity: 0.7 }} />
            )}

            {/* Collapsible Branch Header Pill */}
            <Pressable
              onPress={() => setCollapsed((p) => ({ ...p, [branch.branchId]: !p[branch.branchId] }))}
              style={[styles.branchHeader, { backgroundColor: swatch.stroke }]}
            >
              <Text style={{ color: '#FFFFFF', fontSize: 12, fontWeight: '700' }}>
                {isClosed ? '◂' : '▾'}
              </Text>
              <Text style={{ color: '#FFFFFF', fontSize: 13, fontWeight: '700', flex: 1, textAlign: 'center' }}>
                {toArabicIndicDigits(idx + 1)}. {branch.titleAr}
              </Text>
              <Text style={{ color: '#FFFFFF', fontSize: 12 }}>{branch.headerIcon ?? '✦'}</Text>
            </Pressable>

            {/* Branch Tree Body */}
            {!isClosed && (
              <View style={{ width: '100%', paddingTop: 10 }}>
                {branch.blocks.map((blk, bi) => renderBlock(blk, branch, bi))}
              </View>
            )}
          </View>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  treeContainer: { alignItems: 'center', paddingBottom: 28, width: '100%' },
  rootBanner: {
    width: '94%',
    paddingVertical: 14,
    paddingHorizontal: 16,
    borderRadius: 22,
    borderWidth: 2,
    alignItems: 'center',
  },
  transitionBadge: {
    paddingHorizontal: 12,
    paddingVertical: 3,
    borderRadius: 999,
    borderWidth: 1,
    marginVertical: 2,
  },
  branchHeader: {
    width: '86%',
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 8,
    paddingHorizontal: 14,
    borderRadius: 999,
  },
  bubble: {
    position: 'relative',
    paddingVertical: 10,
    paddingHorizontal: 12,
    borderRadius: 16,
    width: '100%',
    alignItems: 'center',
    justifyContent: 'center',
  },
  bubbleCompact: {
    paddingVertical: 8,
    paddingHorizontal: 8,
    borderRadius: 14,
  },
  rosette: {
    position: 'absolute',
    top: -9,
    left: 10,
    minWidth: 22,
    height: 22,
    paddingHorizontal: 4,
    borderRadius: 999,
    borderWidth: 1.5,
    alignItems: 'center',
    justifyContent: 'center',
    zIndex: 5,
  },
  cueBadge: {
    position: 'absolute',
    top: -9,
    right: 10,
    minWidth: 20,
    height: 20,
    paddingHorizontal: 3,
    borderRadius: 999,
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
    zIndex: 5,
  },
  stemHub: {
    paddingVertical: 6,
    paddingHorizontal: 22,
    borderRadius: 999,
    borderWidth: 2,
    minWidth: 72,
    alignItems: 'center',
    justifyContent: 'center',
  },
  forkBar: {
    height: 2,
    borderTopWidth: 2,
    opacity: 0.7,
  },
  forkRow: {
    flexDirection: 'row-reverse', // RTL: first verse sits on the RIGHT!
    width: '100%',
    gap: 8,
    alignItems: 'flex-start',
  },
  forkCol: {
    flex: 1,
    alignItems: 'center',
  },
  contrastPill: {
    paddingHorizontal: 14,
    paddingVertical: 4,
    borderRadius: 999,
    borderWidth: 1.5,
    marginBottom: 4,
  },
  contrastGrid: {
    flexDirection: 'row-reverse', // RTL: right = Transgressors, left = God-Fearing
    width: '100%',
    gap: 8,
    alignItems: 'flex-start',
  },
  contrastCol: {
    flex: 1,
  },
  colHeader: {
    width: '100%',
    paddingVertical: 6,
    paddingHorizontal: 8,
    borderRadius: 12,
  },
});
