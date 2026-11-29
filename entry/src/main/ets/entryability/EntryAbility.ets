import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { display, window } from '@kit.ArkUI';
import { AppContext } from '../common/AppContext';
import { SafeArea } from '../common/SafeArea';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'GHStore', 'onCreate');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, 'GHStore', `loadContent failed: ${JSON.stringify(err)}`);
        return;
      }
      const win = windowStage.getMainWindowSync();
      // 沉浸式：内容铺满全屏，由页面自行避让状态栏
      win.setWindowLayoutFullScreen(true);
      // 状态栏深色文字，配合浅色液态玻璃背景
      win.setWindowSystemBarProperties({ statusBarContentColor: '#171B26' })
        .catch((error: Error) => {
          hilog.warn(0x0000, 'GHStore', `setWindowSystemBarProperties failed: ${error.message}`);
        });
      this.syncSafeArea(win);
      // 避让区变化（旋转 / 折叠 / 手势条切换）时重新计算
      win.on('avoidAreaChange', () => {
        this.syncSafeArea(win);
      });
    });
    AppContext.set(this.context);
  }

  /** 读取状态栏与底部手势条高度，换算 vp 后写入 AppStorage */
  syncSafeArea(win: window.Window): void {
    try {
      const density: number = display.getDefaultDisplaySync().densityPixels;
      const sys = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const indicator = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      const topPx: number = sys.topRect.height;
      const bottomPx: number = indicator.bottomRect.height;
      const top: number = density > 0 ? topPx / density : SafeArea.TOP_FALLBACK;
      const bottom: number = density > 0 ? bottomPx / density : 0;
      AppStorage.setOrCreate<number>(SafeArea.TOP_KEY, Math.max(24, Math.round(top)));
      AppStorage.setOrCreate<number>(SafeArea.BOTTOM_KEY, Math.max(0, Math.round(bottom)));
    } catch (error) {
      hilog.warn(0x0000, 'GHStore', `syncSafeArea failed: ${JSON.stringify(error)}`);
      AppStorage.setOrCreate<number>(SafeArea.TOP_KEY, SafeArea.TOP_FALLBACK);
      AppStorage.setOrCreate<number>(SafeArea.BOTTOM_KEY, 0);
    }
  }

  onForeground(): void {
    AppContext.set(this.context);
  }

  onDestroy(): void {
    hilog.info(0x0000, 'GHStore', 'onDestroy');
  }
}
