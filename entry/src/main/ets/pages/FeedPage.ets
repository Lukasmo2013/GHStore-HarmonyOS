import { Repo } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassButton, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { RepoCard } from '../components/RepoCard';

/** 最近发布：时间流、平台过滤、隐藏与已读管理 */
@Component
export struct FeedPage {
  @State platform: string = 'all';
  @State repos: Repo[] = [];
  @State loading: boolean = true;
  @State page: number = 1;
  @State actionRepo: Repo | null = null;
  @State query: string = '';
  @StorageProp('safe_top_vp') safeTop: number = 38;

  aboutToAppear(): void {
    this.load();
  }

  async load(append: boolean = false, silent: boolean = false): Promise<void> {
    if (append && this.platform === 'harmony') {
      return;
    }
    this.loading = !append && !silent;
    if (!append) {
      this.page = 1;
    }
    const data = await Api.feed(this.page, this.platform);
    const hidden = Store.getList(Keys.HIDDEN);
    const hideSeen = Store.getBool(Keys.HIDE_SEEN, false);
    const seen = Store.getList(Keys.SEEN);
    const filtered = data.filter((r: Repo): boolean =>
      hidden.indexOf(r.name ?? '') < 0 && (!hideSeen || seen.indexOf(r.name ?? '') < 0));
    this.repos = append ? this.repos.concat(filtered) : filtered;
    if (append) {
      this.page++;
    }
    this.loading = false;
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        Row() {
          Column({ space: 2 }) {
            Text('最近发布').fontSize(26).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
            Text('Recently Released').fontSize(11).fontColor(Palette.TEXT_SUB)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Text('↻').fontSize(20).fontColor(Palette.PRIMARY).padding(8).onClick(() => this.load())
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: this.safeTop + 4, bottom: 12 })

        Row({ space: 10 }) {
          TextInput({ placeholder: '在当前列表中筛选…', text: this.query })
            .height(38).layoutWeight(1).fontSize(13)
            .backgroundColor(Glass.SURFACE_STRONG).backgroundBlurStyle(BlurStyle.Thin)
            .border({ width: 1, color: Glass.STROKE }).borderRadius(19)
            .onChange((v: string) => { this.query = v; })
          Text('⌕').fontSize(20).fontColor(Palette.PRIMARY).padding(6)
            .onClick(() => {
              if (this.query.length > 0) {
                Store.rememberSearch(this.query);
                Nav.push('search', this.query);
              }
            })
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 10 })

        Row({ space: 8 }) {
          Text('全部').fontSize(12)
            .fontColor(this.platform === 'all' ? Palette.PRIMARY : Palette.TEXT_SUB)
            .backgroundColor(this.platform === 'all' ? Palette.PRIMARY_SOFT : Color.Transparent)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(12)
            .onClick(() => { this.platform = 'all'; this.load(); })
          Text('GitHub').fontSize(12)
            .fontColor(this.platform === 'github' ? Palette.PRIMARY : Palette.TEXT_SUB)
            .backgroundColor(this.platform === 'github' ? Palette.PRIMARY_SOFT : Color.Transparent)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(12)
            .onClick(() => { this.platform = 'github'; this.load(); })
          Text('Codeberg').fontSize(12)
            .fontColor(this.platform === 'codeberg' ? Palette.PRIMARY : Palette.TEXT_SUB)
            .backgroundColor(this.platform === 'codeberg' ? Palette.PRIMARY_SOFT : Color.Transparent)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(12)
            .onClick(() => { this.platform = 'codeberg'; this.load(); })
          Text('鸿蒙').fontSize(12)
            .fontColor(this.platform === 'harmony' ? Palette.PRIMARY : Palette.TEXT_SUB)
            .backgroundColor(this.platform === 'harmony' ? Palette.PRIMARY_SOFT : Color.Transparent)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 }).borderRadius(12)
            .onClick(() => { this.platform = 'harmony'; this.load(); })
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 8 })

        PullRefresh({ onRefresh: (): Promise<void> => this.load(false, true) }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.loading && this.repos.length === 0) {
              GlassCard({ paddingValue: 18 }) {
                Text('正在加载最新发布…').fontSize(13).fontColor(Palette.TEXT_SUB)
              }
            } else if (this.repos.length === 0) {
              EmptyState({ message: '暂无发布内容', onRetry: () => this.load() })
            } else {
              ForEach(this.repos.filter((r: Repo): boolean =>
                this.query.length === 0 || (r.name ?? '').toLowerCase().includes(this.query.toLowerCase()) ||
                (r.description ?? '').toLowerCase().includes(this.query.toLowerCase())),
              (repo: Repo) => {
                RepoCard({
                  repo: repo,
                  onOpen: (r: Repo) => {
                    Store.toggle(Keys.SEEN, r.name ?? '');
                    Nav.push('details', r.name ?? '');
                  },
                  onLongPress: (r: Repo) => { this.actionRepo = r; },
                  onFavourite: () => {}
                })
              }, (repo: Repo): string => repo.name ?? '')
              GlassButton({ label: '加载更多', onTap: () => this.load(true) })
              Blank().height(20)
            }
          }
          .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 8 })
          }
          .width('100%').height('100%')
          .onReachEnd(() => {
            if (!this.loading) {
              this.load(true);
            }
          })
        }

        if (this.actionRepo !== null) {
          Stack() {
            Column().width('100%').height('100%').backgroundColor('#550E1626')
              .hitTestBehavior(HitTestMode.Block).onClick(() => { this.actionRepo = null; })
            GlassCard({ paddingValue: 18, widthValue: '84%', hitMode: HitTestMode.Block }) {
              Column({ space: 10 }) {
                Text(this.actionRepo.name ?? '').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                GlassButton({ label: '标记已看', small: true, onTap: () => {
                  Store.toggle(Keys.SEEN, this.actionRepo?.name ?? '');
                  this.actionRepo = null;
                } })
                GlassButton({ label: '隐藏此仓库', small: true, onTap: () => {
                  Store.toggle(Keys.HIDDEN, this.actionRepo?.name ?? '');
                  this.actionRepo = null;
                  this.load();
                } })
                GlassButton({ label: '取消', small: true, onTap: () => { this.actionRepo = null; } })
              }
            }
          }
          .width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
        }
      }
      .width('100%').height('100%')
    }
    .width('100%').height('100%')
  }
}
