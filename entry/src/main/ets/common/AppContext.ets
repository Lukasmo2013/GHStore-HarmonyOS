import { common, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

/** 全局 UIAbilityContext，供文件下载、浏览器跳转等能力使用 */
export class AppContext {
  private static context: common.UIAbilityContext | undefined = undefined;

  static set(context: common.UIAbilityContext): void {
    AppContext.context = context;
  }

  static get(): common.UIAbilityContext | undefined {
    return AppContext.context;
  }

  static openUrl(url: string): void {
    const ctx = AppContext.get();
    if (!ctx || url.length === 0) {
      return;
    }
    const want: Want = {
      uri: url,
      action: 'ohos.want.action.viewData',
      entities: ['entity.system.browsable']
    };
    try {
      ctx.startAbility(want).catch((err: BusinessError) => {
        console.error(`openUrl failed: ${err.code} ${err.message}`);
      });
    } catch (err) {
      console.error(`openUrl error: ${JSON.stringify(err)}`);
    }
  }
}
