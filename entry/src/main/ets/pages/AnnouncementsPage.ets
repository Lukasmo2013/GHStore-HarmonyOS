import { Announcement } from '../model/Models';
import { Palette, Space } from '../common/Theme';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassTopBar, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 公告：静音、忽略与已读管理 */
@Component
export struct AnnouncementsPage {
  @State items: Announcement[] = [];
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    this.items = await Api.announcements();
    const dismissed = Store.getList(Keys.DISMISSED);
    this.items = this.items.filter((a: Announcement): boolean => dismissed.indexOf(a.id ?? '') < 0);
    if (this.items.length === 0) {
      this.items = [{
        id: 'welcome', title: '欢迎使用 GHStore',
        body: '这是基于 Komi Store 开源项目二次开发的 HarmonyOS 原生客户端。\n\n' +
          '支持发现 GitHub / Codeberg 上的开源应用、浏览 Release、选择资源下载，以及收藏、星标、应用库与设置。\n\n' +
          '受鸿蒙平台限制，本客户端提供下载与浏览器打开能力，无法直接安装 Android APK。',
        published_at: '2026-11-29'
      }];
    }
    Store.setList(Keys.DISMISSED, ['welcome']);
    this.loading = false;
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: '公告' })
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.loading) {
              GlassCard({ paddingValue: 18 }) {
                Text('正在加载…').fontSize(13).fontColor(Palette.TEXT_SUB)
              }
            } else if (this.items.length === 0) {
              EmptyState({ message: '暂无公告', onRetry: () => this.load() })
            } else {
              ForEach(this.items, (item: Announcement) => {
                GlassCard({ paddingValue: 16 }) {
                  Column({ space: 8 }) {
                    Text(item.title ?? '').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                    Text((item.published_at ?? '').slice(0, 10)).fontSize(11).fontColor(Palette.TEXT_HINT)
                    Text(item.body ?? '').fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(19)
                  }
                }
              }, (item: Announcement): string => item.id ?? '')
            }
            Blank().height(20)
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
