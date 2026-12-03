import { promptAction } from '@kit.ArkUI';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav, Route } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar, TabHeader } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { User } from '../model/Models';

/** 个人中心：登录状态、收藏与历史入口、设置与关于 */
@Component
export struct ProfilePage {
  @State user: User | null = null;
  @State loggedIn: boolean = false;
  @State favouriteCount: number = 0;
  @State starredCount: number = 0;
  @State recentCount: number = 0;
  @State noticeCount: number = 0;
  @StorageProp('safe_top_vp') safeTop: number = 38;
  @StorageLink('nav_route') route: Route = new Route('tabs');

  /** 作为二级页被打开时（route=profile），使用与全局一致的返回键 */
  isSubPage(): boolean {
    return this.route.name === 'profile';
  }

  aboutToAppear(): void {
    this.refresh();
  }

  refresh(): void {
    const token = Store.get(Keys.TOKEN);
    this.loggedIn = token.length > 0;
    this.user = AppStorage.get<User>('komi_user') ?? null;
    ApiConfigSync(token);
    this.favouriteCount = Store.getList(Keys.FAVOURITES).length;
    this.starredCount = Store.getList(Keys.STARRED).length;
    this.recentCount = Store.getList(Keys.SEEN).length;
    const dismissed = Store.getList(Keys.DISMISSED);
    this.noticeCount = dismissed.length > 0 ? 0 : 1;
  }

  @Builder
  row(label: string, route: string, badge: string = '') {
    Row({ space: 10 }) {
      Text(label).fontSize(14).fontColor(Palette.TEXT).layoutWeight(1)
      if (badge.length > 0) {
        Text(badge).fontSize(12).fontColor(Palette.PRIMARY)
      }
      Text('›').fontSize(18).fontColor(Palette.TEXT_HINT)
    }
    .width('100%').padding({ top: 13, bottom: 13 })
    .onClick(() => Nav.push(route, label))
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        if (this.isSubPage()) {
          GlassTopBar({ title: '我的', subtitle: 'Account & Settings' })
        } else {
          TabHeader({
            title: '我的', subtitle: 'Account & Settings',
            rightIcon: '↻', onRight: () => this.refresh()
          })
        }

        PullRefresh({ onRefresh: (): Promise<void> => { this.refresh(); return Promise.resolve(); } }) {
          Scroll() {
          Column({ space: 14 }) {
            GlassCard({ paddingValue: 18 }) {
              Column({ space: 14 }) {
                Row({ space: 14 }) {
                  Column() {
                    Text(this.loggedIn ? (this.user?.login ?? 'K').substring(0, 1).toUpperCase() : '◉')
                      .fontSize(24).fontWeight(FontWeight.Bold).fontColor(Color.White)
                  }.width(56).height(56).borderRadius(20)
                  .backgroundColor(Palette.PRIMARY).justifyContent(FlexAlign.Center)
                  Column({ space: 4 }) {
                    Text(this.loggedIn ? (this.user?.login ?? '已登录开发者') : '未登录')
                      .fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                    Text(this.loggedIn ? '使用 GitHub Token 同步星标' : '登录后可同步星标与发布')
                      .fontSize(11).fontColor(Palette.TEXT_SUB)
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                }.width('100%')
                Row({ space: 10 }) {
                  GlassButton({ label: this.loggedIn ? '退出登录' : '登录 GitHub',
                    primary: !this.loggedIn, onTap: () => {
                      if (this.loggedIn) {
                        Store.set(Keys.TOKEN, '');
                        Store.set('login_name', '');
                        ApiConfigSync('');
                        this.loggedIn = false;
                        this.user = null;
                      } else {
                        Nav.push('auth');
                      }
                    } })
                  GlassButton({ label: '外部导入', small: true, onTap: () => Nav.push('collection', 'starred') })
                }
              }
            }

            GlassCard({ paddingValue: 8 }) {
              Column() {
                this.row('个人仓库', 'my_repos', this.loggedIn ? `${this.user?.public_repos ?? ''}` : '需登录')
                Divider().color(Palette.DIVIDER)
                this.row('星标仓库', 'collection', `${this.starredCount}`)
                Divider().color(Palette.DIVIDER)
                this.row('我的收藏', 'collection', `${this.favouriteCount}`)
                Divider().color(Palette.DIVIDER)
                this.row('最近浏览', 'collection', `${this.recentCount}`)
                Divider().color(Palette.DIVIDER)
                this.row('更新日志', 'collection')
              }
            }

            GlassCard({ paddingValue: 8 }) {
              Column() {
                this.row('公告', 'announcements', this.noticeCount > 0 ? '新' : '')
                Divider().color(Palette.DIVIDER)
                this.row('设置 (Tweaks)', 'settings')
                Divider().color(Palette.DIVIDER)
                this.row('关于 GHStore', 'about')
                Divider().color(Palette.DIVIDER)
                this.row('开源许可', 'collection')
              }
            }

            GlassCard({ paddingValue: 16 }) {
              Column({ space: 8 }) {
                Text('关于本 App').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Text('GHStore 是基于 Komi Store 开源项目（github.com/komi-store/komi-store）二次开发而成的 HarmonyOS 7 原生应用商店，采用液态玻璃设计语言，支持发现 GitHub、Forgejo / Gitea 与鸿蒙生态的开源应用发布。')
                  .fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(19)
                Divider().color(Palette.DIVIDER)
                Text('版权信息').fontSize(14).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Text('版权所有 © 2026 莫洁安。保留所有权利。')
                  .fontSize(12).fontColor(Palette.TEXT_SUB)
                Text('原项目版权归 Komi Store 贡献者所有，遵循 Apache-2.0 开源许可证。')
                  .fontSize(11).fontColor(Palette.TEXT_HINT)
                Text('版本 2.4.1 (2040101) · API 26').fontSize(11).fontColor(Palette.TEXT_HINT)
                Text('查看完整关于与开源许可 ›').fontSize(12).fontColor(Palette.PRIMARY)
                  .onClick(() => Nav.push('about'))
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

function ApiConfigSync(token: string): void {
  Api.ApiConfig.token = token;
  if (token.length > 0) {
    Api.verifyToken(token).then((u: User | null) => {
      if (u !== null) {
        AppStorage.setOrCreate<User>('komi_user', u);
      }
    });
  }
}
