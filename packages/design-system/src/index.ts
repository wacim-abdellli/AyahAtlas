import type {
  MasteryStatus,
  SemanticRelationshipType,
  ThematicColorToken,
} from '@ayahatlas/shared-types';

export type ThemeMode = 'light' | 'dark';

export interface SurfacePalette {
  bgCanvas: string;
  bgSurface: string;
  bgElevated: string;
  borderSubtle: string;
  textPrimary: string;
  textSecondary: string;
  textMuted: string;
  brandPrimary: string;
  brandPrimaryText: string;
  brandAccent: string;
  overlayMask: string;
}

export interface ThematicSwatch {
  fill: string;
  stroke: string;
  text: string;
  accent: string;
}

export const lightSurfaces: SurfacePalette = {
  bgCanvas: '#F9F6F0',
  bgSurface: '#FFFFFF',
  bgElevated: '#F2ECE1',
  borderSubtle: '#E4DDD0',
  textPrimary: '#1A2421',
  textSecondary: '#4E5B56',
  textMuted: '#6E7A75',
  brandPrimary: '#1B5E4B',
  brandPrimaryText: '#FFFFFF',
  brandAccent: '#B88A3B',
  overlayMask: 'rgba(26, 36, 33, 0.42)',
};

export const darkSurfaces: SurfacePalette = {
  bgCanvas: '#0F1419',
  bgSurface: '#161E26',
  bgElevated: '#1E2832',
  borderSubtle: '#2A3642',
  textPrimary: '#F0ECE3',
  textSecondary: '#A9B4B0',
  textMuted: '#7E8B86',
  brandPrimary: '#4CA98C',
  brandPrimaryText: '#0B1613',
  brandAccent: '#D9AE5F',
  overlayMask: 'rgba(7, 11, 14, 0.68)',
};

export const thematicPalettes: Record<ThemeMode, Record<ThematicColorToken, ThematicSwatch>> = {
  light: {
    theme_slate_teal: { fill: '#EAF3F5', stroke: '#2C6E7E', text: '#16424D', accent: '#2C6E7E' },
    theme_indigo: { fill: '#EEF0F8', stroke: '#475890', text: '#253058', accent: '#475890' },
    theme_amber_ochre: { fill: '#FDF5E6', stroke: '#B67B1E', text: '#66410A', accent: '#B67B1E' },
    theme_emerald_earth: { fill: '#EAF4EF', stroke: '#2D7358', text: '#164231', accent: '#2D7358' },
    theme_sage_garden: { fill: '#E8F5E9', stroke: '#3B7A47', text: '#1D4424', accent: '#3B7A47' },
    theme_terracotta: { fill: '#FBECE8', stroke: '#A84A38', text: '#622418', accent: '#A84A38' },
    theme_deep_gold: { fill: '#FBF5E4', stroke: '#9A7421', text: '#553D0A', accent: '#9A7421' },
  },
  dark: {
    theme_slate_teal: { fill: '#14272C', stroke: '#5CA9BC', text: '#D6EEF4', accent: '#5CA9BC' },
    theme_indigo: { fill: '#1B2034', stroke: '#8394CF', text: '#DFE5FA', accent: '#8394CF' },
    theme_amber_ochre: { fill: '#2C2212', stroke: '#DFAC52', text: '#FBEBC9', accent: '#DFAC52' },
    theme_emerald_earth: { fill: '#142820', stroke: '#60B491', text: '#D7F0E5', accent: '#60B491' },
    theme_sage_garden: { fill: '#15291A', stroke: '#6DB87B', text: '#DAF2DE', accent: '#6DB87B' },
    theme_terracotta: { fill: '#2E1A16', stroke: '#DC7A66', text: '#FADAD3', accent: '#DC7A66' },
    theme_deep_gold: { fill: '#292211', stroke: '#CEAA52', text: '#F7EBC8', accent: '#CEAA52' },
  },
};

export interface RelationshipStyle {
  dashArray?: string;
  strokeWidth: number;
  lightColor: string;
  darkColor: string;
  symbol: string;
}

export const relationshipStyles: Record<SemanticRelationshipType, RelationshipStyle> = {
  sequential: { strokeWidth: 2, lightColor: '#5B6B66', darkColor: '#98A8A2', symbol: '↓' },
  thematic: { strokeWidth: 2, lightColor: '#2C6E7E', darkColor: '#5CA9BC', symbol: '◇' },
  parallel: { dashArray: '4,3', strokeWidth: 2.2, lightColor: '#2D7358', darkColor: '#60B491', symbol: '∥' },
  contrast: { dashArray: '6,3', strokeWidth: 2.4, lightColor: '#A84A38', darkColor: '#DC7A66', symbol: '⇄' },
  cause_consequence: { strokeWidth: 2.2, lightColor: '#B67B1E', darkColor: '#DFAC52', symbol: '◆' },
  chronological: { strokeWidth: 2.2, lightColor: '#9A7421', darkColor: '#CEAA52', symbol: '→' },
  question_answer: { dashArray: '3,3', strokeWidth: 2.2, lightColor: '#475890', darkColor: '#8394CF', symbol: '؟' },
  intro_conclusion: { dashArray: '2,5', strokeWidth: 1.8, lightColor: '#B88A3B', darkColor: '#D9AE5F', symbol: '⟲' },
  supporting: { dashArray: '5,4', strokeWidth: 1.8, lightColor: '#3B7A47', darkColor: '#6DB87B', symbol: '•' },
};

export const masteryColorTokens: Record<MasteryStatus, { light: string; dark: string; icon: string }> = {
  not_started: { light: '#B8B0A2', dark: '#4A5560', icon: '○' },
  currently_learning: { light: '#B67B1E', dark: '#DFAC52', icon: '◔' },
  memorized_self_assessed: { light: '#2C6E7E', dark: '#5CA9BC', icon: '✓' },
  needs_revision: { light: '#B88A3B', dark: '#D9AE5F', icon: '↻' },
  recently_revised: { light: '#2D7358', dark: '#60B491', icon: '✔' },
  strongly_retained: { light: '#1B5E4B', dark: '#4CA98C', icon: '★' },
};

export const spacing = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 20,
  xxl: 24,
  xxxl: 32,
  huge: 48,
} as const;

export const radii = {
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  full: 999,
} as const;

export const typography = {
  displaySurah: 28,
  titleScreen: 20,
  titleSection: 17,
  bodyMd: 15,
  bodySm: 13,
  labelChip: 12,
  quranStudy: 23,
  quranNodeCompact: 18,
  quranLineHeightRatio: 2.05,
  uiLineHeightRatio: 1.48,
} as const;

export const touchTargets = {
  simple: 52,
  standard: 48,
  advanced: 44,
} as const;

export function getThemeTokens(mode: ThemeMode) {
  return {
    mode,
    surfaces: mode === 'dark' ? darkSurfaces : lightSurfaces,
    thematic: thematicPalettes[mode],
    relationships: relationshipStyles,
    mastery: masteryColorTokens,
    spacing,
    radii,
    typography,
    touchTargets,
  };
}
