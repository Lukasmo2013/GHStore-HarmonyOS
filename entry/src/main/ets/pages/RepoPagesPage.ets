import { Issue } from '../model/Models';
import { Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { GlassBackdrop, GlassCard, GlassTopBar, GlassButton, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { AppContext } from '../common/AppContext';

/** Issues / Pull Requests / Security Advisory */
@Component
export struct RepoPagesPage {
  @State mode: string = 'repo_issues';
  @State param: string = '';
  @State items: Issue[] = [];
  @State state: string = 'open';
  @State detail: Issue | null = null;
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.mode = Nav.current().name;
    this.param = Nav.current().param;
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    const parts = this.param.split('/');
    const owner = parts.length > 0 ? parts[0] : '';
    const name = parts.length > 1 ? parts[1] : '';
    if (this.mode === 'repo_pulls') {
      this.items = await Api.pulls(owner, name, this.state);
    } else if (this.mode === 'repo_security') {
      this.items = await Api.security(owner, name);
    } else {
      this.items = await Api.issues(owner, name, this.state);
    }
    this.loading = false;
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: this.mode === 'repo_pulls' ? '拉取请求' :
          (this.mode === 'repo_security' ? '安全公告' : 'Issues') })
        if (this.mode !== 'repo_security') {
          Row({ space: 8 }) {
            Text('开放').fontSize(12)
              .fontColor(this.state === 'open' ? Palette.PRIMARY : Palette.TEXT_SUB)
              .backgroundColor(this.state === 'open' ? Palette.PRIMARY_SOFT : Color.Transparent)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(14)
              .onClick(() => { this.state = 'open'; this.load(); })
            Text('已关闭').fontSize(12)
              .fontColor(this.state === 'closed' ? Palette.PRIMARY : Palette.TEXT_SUB)
              .backgroundColor(this.state === 'closed' ? Palette.PRIMARY_SOFT : Color.Transparent)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(14)
              .onClick(() => { this.state = 'closed'; this.load(); })
          }.padding({ left: Space.PAGE, bottom: 8 })
        }
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.loading) {
              GlassCard({ paddingValue: 18 }) {
                Text('正在加载…').fontSize(13).fontColor(Palette.TEXT_SUB)
              }
            } else if (this.items.length === 0) {
              EmptyState({ message: '暂无内容', onRetry: () => this.load() })
            } else {
              ForEach(this.items, (issue: Issue) => {
                GlassCard({ paddingValue: 14 }) {
                  Column({ space: 6 }) {
                    Row({ space: 8 }) {
                      Text(`#${issue.number ?? ''}`).fontSize(12).fontColor(Palette.TEXT_HINT)
                      Text(issue.state ?? '').fontSize(10).fontColor(Palette.TEAL)
                      ForEach(issue.labels ?? [], (label: string) => {
                        Text(label).fontSize(10).fontColor(Palette.PRIMARY)
                          .backgroundColor(Palette.PRIMARY_SOFT)
                          .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(8)
                      }, (label: string): string => label)
                    }
                    Text(issue.title ?? '').fontSize(14).fontWeight(FontWeight.Medium).fontColor(Palette.TEXT)
                      .onClick(() => { this.detail = issue; })
                    Text((issue.body ?? '').slice(0, 120)).fontSize(11).fontColor(Palette.TEXT_SUB)
                      .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                    Row({ space: 12 }) {
                      Text(issue.user?.login ?? '').fontSize(11).fontColor(Palette.TEXT_HINT)
                      Text(`💬 ${issue.comments ?? 0}`).fontSize(11).fontColor(Palette.TEXT_HINT)
                      Text((issue.created_at ?? '').slice(0, 10)).fontSize(11).fontColor(Palette.TEXT_HINT)
                    }
                  }
                }
              }, (issue: Issue): string => `${issue.number}`)
            }
            Blank().height(20)
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }

        if (this.detail !== null) {
          Stack() {
            Column().width('100%').height('100%').backgroundColor('#550E1626')
              .hitTestBehavior(HitTestMode.Block).onClick(() => { this.detail = null; })
            GlassCard({ paddingValue: 16, widthValue: '88%', hitMode: HitTestMode.Block }) {
              Column({ space: 10 }) {
                Text(`#${this.detail.number ?? ''} ${this.detail.title ?? ''}`)
                  .fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Scroll() {
                  Text(this.detail.body ?? '').fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(19)
                }.height(260)
                Text('评论与 Reaction 可通过浏览器查看完整讨论').fontSize(11).fontColor(Palette.TEXT_HINT)
                GlassButton({ label: '在浏览器中打开', small: true, onTap: () => {
                  AppContext.openUrl(this.detail?.html_url ?? '');
                } })
                GlassButton({ label: '关闭', small: true, onTap: () => { this.detail = null; } })
              }
            }
          }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
