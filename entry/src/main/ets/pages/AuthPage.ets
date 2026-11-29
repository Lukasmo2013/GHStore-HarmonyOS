import { promptAction } from '@kit.ArkUI';
import { User } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { AppContext } from '../common/AppContext';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 认证：Personal Access Token 与设备码流程说明 */
@Component
export struct AuthPage {
  @State token: string = '';
  @State busy: boolean = false;
  @State mode: number = 0;

  async login(): Promise<void> {
    if (this.token.trim().length === 0) {
      promptAction.showToast({ message: '请输入 Token', duration: 1500 });
      return;
    }
    this.busy = true;
    const user: User | null = await Api.verifyToken(this.token.trim());
    this.busy = false;
    if (user === null) {
      promptAction.showToast({ message: 'Token 校验失败，请检查后重试', duration: 2000 });
      return;
    }
    Store.set(Keys.TOKEN, this.token.trim());
    Store.set('login_name', user.login ?? '');
    AppStorage.setOrCreate<User>('komi_user', user);
    promptAction.showToast({ message: `欢迎，${user.login ?? '开发者'}`, duration: 1800 });
    Nav.back();
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: '登录 GitHub' })
        PullRefresh({ onRefresh: (): Promise<void> => Promise.resolve() }) {
          Scroll() {
          Column({ space: 14 }) {
            GlassCard({ paddingValue: 18 }) {
              Column({ space: 12 }) {
                Text('选择登录方式').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Row({ space: 8 }) {
                  GlassButton({ label: 'Token', active: this.mode === 0, small: true, onTap: () => { this.mode = 0; } })
                  GlassButton({ label: '设备码', active: this.mode === 1, small: true, onTap: () => { this.mode = 1; } })
                }
                if (this.mode === 0) {
                  TextInput({ placeholder: 'ghp_xxxxxxxxxxxx', text: this.token })
                    .height(44).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
                    .borderRadius(14).border({ width: 1, color: Glass.STROKE })
                    .onChange((v: string) => { this.token = v; })
                  Text('Token 仅保存在本设备，用于读取公开仓库信息与星标列表。')
                    .fontSize(11).fontColor(Palette.TEXT_SUB)
                  GlassButton({ label: this.busy ? '校验中…' : '登录', primary: true, onTap: () => this.login() })
                } else {
                  Text('设备码流程需要在浏览器中完成授权：\n\n' +
                    '1. 打开 GitHub 设备授权页面\n' +
                    '2. 输入设备上显示的验证码\n' +
                    '3. 授权后回到此页面粘贴 Token')
                    .fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(20)
                  GlassButton({ label: '打开授权页面', onTap: () => {
                    AppContext.openUrl('https://github.com/login/device');
                  } })
                }
              }
            }
            Blank().height(20)
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
