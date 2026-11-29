import { Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { GlassBackdrop, GlassCard, GlassTopBar } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 通用 Markdown / 更新日志阅读页 */
@Component
export struct MarkdownPage {
  @State param: string = '';
  @State title: string = '更新日志';
  @State content: string = '';

  aboutToAppear(): void {
    this.param = Nav.current().param;
    this.load();
  }

  async load(): Promise<void> {
    const parts = this.param.split('/');
    if (parts.length >= 2) {
      const list = await Api.releases(parts[0], parts[1]);
      if (list.length > 0) {
        this.title = `${parts[1]} 更新日志`;
        this.content = list.map((r) => `## ${r.tag_name ?? ''}\n${r.published_at ?? ''}\n${r.body ?? ''}`).join('\n\n');
        return;
      }
    }
    this.content = await Api.readme('komi-store', 'komi-store');
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: this.title })
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          GlassCard({ paddingValue: 16 }) {
            Text(this.content.replace(/```[\s\S]*?```/g, '')
              .replace(/\[([^\]]+)\]\([^)]*\)/g, '$1')
              .replace(/#+\s?/g, ''))
              .fontSize(13).fontColor(Palette.TEXT_SUB).lineHeight(21)
          }
          }.width('100%').height('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
