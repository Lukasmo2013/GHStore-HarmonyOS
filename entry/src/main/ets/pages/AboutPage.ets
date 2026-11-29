import { Palette, Space } from '../common/Theme';
import { AppContext } from '../common/AppContext';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

@Component
export struct AboutPage {
  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: '关于' })
        PullRefresh({ onRefresh: (): Promise<void> => Promise.resolve() }) {
          Scroll() {
          Column({ space: 14 }) {
            GlassCard({ paddingValue: 18 }) {
              Column({ space: 10 }) {
                Text('GHStore').fontSize(24).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Text('开源应用商店 · HarmonyOS 7 液态玻璃版')
                  .fontSize(13).fontColor(Palette.PRIMARY)
                Text('发现、下载和管理来自 GitHub、Codeberg、Forgejo / Gitea 以及 HarmonyOS 生态的开源软件发布。\n\n本项目基于 Komi Store（github.com/komi-store/komi-store）二次开发而成。\n\n版权所有 © 2026 莫洁安。')
                  .fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(19)
              }
            }
            GlassCard({ paddingValue: 16 }) {
              Column({ space: 8 }) {
                Text('功能').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Text('• 智能发现、排行榜与最近发布\n• 搜索与多维过滤、历史记录\n' +
                  '• 版本与资源选择、多镜像下载\n• 收藏、星标、最近浏览与应用库\n' +
                  '• 开发者主页、Issues / PR / 安全公告\n• 用户评价、公告、设置与本地化')
                  .fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(21)
              }
            }
            GlassCard({ paddingValue: 16 }) {
              Column({ space: 10 }) {
                Text('链接').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                GlassButton({ label: '项目主页', small: true, onTap: () => {
                  AppContext.openUrl('https://github.com/komi-store/komi-store');
                } })
                GlassButton({ label: '问题反馈', small: true, onTap: () => {
                  AppContext.openUrl('https://github.com/komi-store/komi-store/issues');
                } })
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
