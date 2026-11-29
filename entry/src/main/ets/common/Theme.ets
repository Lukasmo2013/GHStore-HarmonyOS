/**
 * Komi Store HarmonyOS · 液态玻璃设计语言
 * HarmonyOS 7 风格：清透、层叠、柔和光晕、细腻描边、克制动效
 */
export class Glass {
  static readonly SURFACE: string = '#C7FFFFFF';
  static readonly SURFACE_STRONG: string = '#EAFFFFFF';
  static readonly SURFACE_SOFT: string = '#8CFFFFFF';
  static readonly STROKE: string = '#3DFFFFFF';
  static readonly SHADOW: string = '#1A274A6B';
  static readonly RADIUS_XL: number = 30;
  static readonly RADIUS_L: number = 24;
  static readonly RADIUS_M: number = 18;
  static readonly RADIUS_S: number = 12;
  static readonly BLUR: BlurStyle = BlurStyle.Thin;
  /** 底部胶囊：更通透的玻璃质感 */
  static readonly BAR_FILL: string = '#BFFFFFFF';
  static readonly BAR_STROKE: string = '#8CFFFFFF';
  static readonly BAR_SHADOW: string = '#24203A66';
  static readonly BAR_GLOW: string = '#668FB6FF';
}

export class Palette {
  static readonly BG: string = '#F3F6FC';
  static readonly TINT_BLUE: string = '#BFD4FF';
  static readonly TINT_MINT: string = '#C6F0E2';
  static readonly TINT_PEACH: string = '#FBDCC8';
  static readonly TINT_LILAC: string = '#DFD2FB';
  static readonly PRIMARY: string = '#3B6FED';
  static readonly PRIMARY_DARK: string = '#2554C7';
  static readonly PRIMARY_SOFT: string = '#E7EEFF';
  static readonly TEAL: string = '#159C74';
  static readonly AMBER: string = '#E89124';
  static readonly ROSE: string = '#D9536E';
  static readonly TEXT: string = '#171B26';
  static readonly TEXT_SUB: string = '#606A7D';
  static readonly TEXT_HINT: string = '#9AA4B6';
  static readonly DIVIDER: string = '#1A26364D';
}

export class Space {
  static readonly PAGE: number = 20;
  static readonly GAP: number = 14;
  static readonly CARD: number = 16;
  static readonly SECTION: number = 26;
}

export class Motion {
  static readonly FAST: number = 160;
  static readonly NORMAL: number = 280;
}
