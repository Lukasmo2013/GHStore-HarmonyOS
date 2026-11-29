/**
 * 安全区：全屏沉浸式布局下，页面内容需要主动避开状态栏与底部手势条。
 * EntryAbility 启动时把窗口避让区高度写入 AppStorage，页面通过 @StorageProp 读取。
 */
export class SafeArea {
  /** 状态栏高度（vp） */
  static readonly TOP_KEY: string = 'safe_top_vp';
  /** 底部导航条 / 手势条高度（vp） */
  static readonly BOTTOM_KEY: string = 'safe_bottom_vp';
  /** 兜底：多数手机状态栏约 38vp */
  static readonly TOP_FALLBACK: number = 38;

  static top(): number {
    const v = AppStorage.get<number>(SafeArea.TOP_KEY);
    return v === undefined ? SafeArea.TOP_FALLBACK : v;
  }

  static bottom(): number {
    const v = AppStorage.get<number>(SafeArea.BOTTOM_KEY);
    return v === undefined ? 0 : v;
  }
}
