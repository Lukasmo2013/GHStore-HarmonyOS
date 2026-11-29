import { Repo } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { AppContext } from '../common/AppContext';
import { GlassBackdrop, GlassCard, GlassButton, Pill, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { RepoCard } from '../components/RepoCard';

/** 探索：分类话题 + 排行榜三标签 + 平台过滤 */
@Component
export struct ExplorePage {
  @State bucket: string = 'trending';
  @State platform: string = 'all';
  @State harmonyKind: string = 'all';
  @State repos: Repo[] = [];
  @State loading: boolean = true;
  @State actionRepo: Repo | null = null;
  @State refreshing: boolean = false;
  @State skeleton: number[] = [];
  @StorageProp('safe_top_vp') safeTop: number = 38;

  aboutToAppear(): void {
    for (let i = 0; i < 5; i++) {
      this.skeleton.push(i);
    }
    this.load();
  }

  async load(append: boolean = false, silent: boolean = false): Promise<void> {
    if (append && this.bucket === 'harmony') {
      return;
    }
    this.loading = !append && !silent;
    const data = await Api.charts(this.bucket, this.platform);
    const hidden = Store.getList(Keys.HIDDEN);
    const filtered = data.filter((r: Repo): boolean => hidden.indexOf(r.name ?? '') < 0);
    this.repos = append ? this.repos.concat(filtered) : filtered;
    this.loading = false;
    this.refreshing = false;
  }

  /** 鸿蒙页内分类：全部 / 应用 / 系统 / 框架工具 / 教程文档 */
  visibleRepos(): Repo[] {
    if (this.bucket !== 'harmony' || this.harmonyKind === 'all') {
      return this.repos;
    }
    return this.repos.filter((r: Repo): boolean => (r.kind ?? Api.harmonyKind(r)) === this.harmonyKind);
  }

  @Builder
  harmonyKinds() {
    Scroll() {
      Row({ space: 8 }) {
        this.kindChip('all', '全部')
        this.kindChip('app', '应用')
        this.kindChip('system', '系统')
        this.kindChip('tool', '框架工具')
        this.kindChip('doc', '教程文档')
      }
      .padding({ left: Space.PAGE, right: Space.PAGE })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .padding({ top: 10 })
  }

  @Builder
  kindChip(value: string, label: string) {
    Text(label)
      .fontSize(12)
      .fontColor(this.harmonyKind === value ? Palette.PRIMARY : Palette.TEXT_SUB)
      .backgroundColor(this.harmonyKind === value ? Palette.PRIMARY_SOFT : Glass.SURFACE)
      .backgroundBlurStyle(BlurStyle.Thin)
      .border({ width: 1, color: this.harmonyKind === value ? Palette.PRIMARY : Glass.STROKE })
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .borderRadius(14)
      .onClick(() => { this.harmonyKind = value; })
  }

  @Builder
  buckets() {
    Row({ space: 8 }) {
      this.chip('trending', '趋势')
      this.chip('releases', '最新发布')
      this.chip('popular', '最受欢迎')
      this.chip('harmony', '鸿蒙 Harmony')
    }
    .width('100%')
    .padding({ left: Space.PAGE, right: Space.PAGE })
  }

  @Builder
  chip(value: string, label: string) {
    Text(label)
      .fontSize(13)
      .fontColor(this.bucket === value ? Color.White : Palette.TEXT_SUB)
      .backgroundColor(this.bucket === value ? Palette.PRIMARY : Glass.SURFACE)
      .backgroundBlurStyle(BlurStyle.Thin)
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .borderRadius(16)
      .onClick(() => {
        this.bucket = value;
        this.load();
      })
  }

  @Builder
  platformChip(value: string, label: string) {
    Text(label)
      .fontSize(12)
      .fontColor(this.platform === value ? Palette.PRIMARY : Palette.TEXT_SUB)
      .backgroundColor(this.platform === value ? Palette.PRIMARY_SOFT : Color.Transparent)
      .border({ width: 1, color: this.platform === value ? Palette.PRIMARY : Glass.STROKE })
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .borderRadius(12)
      .onClick(() => {
        this.platform = value;
        this.load();
      })
  }

  @Builder
  actionSheet() {
    if (this.actionRepo !== null) {
      Stack() {
        Column()
          .width('100%').height('100%')
          .backgroundColor('#550E1626')
          .hitTestBehavior(HitTestMode.Block)
          .onClick(() => { this.actionRepo = null; })
        GlassCard({ paddingValue: 20, widthValue: '86%', hitMode: HitTestMode.Block }) {
          Column({ space: 12 }) {
            Text(this.actionRepo.name ?? '').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
            Text('长按操作').fontSize(12).fontColor(Palette.TEXT_SUB)
            Row({ space: 10 }) {
              GlassButton({ label: '收藏', small: true, onTap: () => {
                Store.toggle(Keys.FAVOURITES, this.actionRepo?.name ?? '');
                this.actionRepo = null;
              } })
              GlassButton({ label: '标记已看', small: true, onTap: () => {
                Store.toggle(Keys.SEEN, this.actionRepo?.name ?? '');
                this.actionRepo = null;
              } })
              GlassButton({ label: '隐藏', small: true, onTap: () => {
                Store.toggle(Keys.HIDDEN, this.actionRepo?.name ?? '');
                this.actionRepo = null;
                this.load();
              } })
            }
            GlassButton({ label: '分享链接', small: true, onTap: () => {
              AppContext.openUrl(this.actionRepo?.html_url ?? '');
              this.actionRepo = null;
            } })
            GlassButton({ label: '取消', small: true, onTap: () => { this.actionRepo = null; } })
          }
          .width('100%')
        }
      }
      .width('100%').height('100%')
      .hitTestBehavior(HitTestMode.Transparent)
    }
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column({ space: 0 }) {
        Row() {
          Column({ space: 2 }) {
            Text('发现').fontSize(26).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
            Text('Discover open-source apps').fontSize(11).fontColor(Palette.TEXT_SUB)
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Start)
          Text('⌕').fontSize(22).fontColor(Palette.PRIMARY)
            .padding(8).onClick(() => { Nav.replace('tabs_search'); })
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: this.safeTop + 4, bottom: 12 })

        Row({ space: 8 }) {
          this.platformChip('all', '全部来源')
          this.platformChip('github', 'GitHub')
          this.platformChip('codeberg', 'Codeberg')
          Blank()
          Text('↻').fontSize(18).fontColor(Palette.PRIMARY)
            .padding(8).onClick(() => {
              if (this.bucket === 'harmony') {
                Api.clearHarmonyCache();
              }
              this.load();
            })
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 10 })

        this.buckets()

        if (this.bucket === 'harmony') {
          this.harmonyKinds()
        }

        PullRefresh({ onRefresh: (): Promise<void> => this.load(false, true) }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.bucket === 'harmony') {
              GlassCard({ paddingValue: 14 }) {
                Column({ space: 6 }) {
                  Text('鸿蒙生态发现').fontSize(14).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                  Text('聚合 GitHub 上 HarmonyOS / OpenHarmony 的应用、系统与内核、框架工具、教程文档；点进详情可查看 Release 与资源。')
                    .fontSize(11).fontColor(Palette.TEXT_SUB).lineHeight(17)
                }
              }
            }
            if (this.loading && this.repos.length === 0) {
              ForEach(this.skeleton, (i: number) => {
                GlassCard({ paddingValue: 16 }) {
                  Row({ space: 12 }) {
                    Column().width(46).height(46).borderRadius(15).backgroundColor('#B3FFFFFF')
                    Column({ space: 8 }) {
                      Column().width('60%').height(12).borderRadius(6).backgroundColor('#B3FFFFFF')
                      Column().width('85%').height(10).borderRadius(6).backgroundColor('#99FFFFFF')
                    }.layoutWeight(1)
                  }
                }
              }, (i: number): string => `${i}`)
            } else if (this.repos.length === 0) {
              EmptyState({ message: this.bucket === 'harmony' ? '暂未获取到鸿蒙项目，请检查网络后点右上角刷新' : '暂无内容，点右上角刷新',
                onRetry: () => this.load() })
            } else if (this.visibleRepos().length === 0) {
              EmptyState({ message: '该分类下暂无项目，试试“全部”或刷新一下', onRetry: () => this.load() })
            } else {
              ForEach(this.visibleRepos(), (repo: Repo, index: number) => {
                RepoCard({
                  repo: repo,
                  index: index,
                  showRank: true,
                  onOpen: (r: Repo) => { Nav.push('details', r.name ?? ''); },
                  onLongPress: (r: Repo) => { this.actionRepo = r; },
                  onFavourite: () => {}
                })
              }, (repo: Repo): string => repo.name ?? `${Math.random()}`)
              if (this.bucket !== 'harmony') {
                GlassButton({ label: '加载更多', onTap: () => this.load(true) })
              }
            }
            Blank().height(24)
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
      }
      .width('100%').height('100%')
      this.actionSheet()
    }
    .width('100%').height('100%')
  }
}
