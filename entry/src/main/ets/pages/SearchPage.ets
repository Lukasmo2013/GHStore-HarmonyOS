import { Repo } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav, Route } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassButton, EmptyState, GlassTopBar, TabHeader } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { RepoCard } from '../components/RepoCard';

/** 搜索：来源/语言/排序过滤、搜索历史、GitHub 链接解析 */
@Component
export struct SearchPage {
  @State query: string = '';
  @State results: Repo[] = [];
  @State loading: boolean = false;
  @State source: string = 'all';
  @State language: string = '';
  @State sort: string = 'stars';
  @State showFilters: boolean = false;
  @State history: string[] = [];
  @State searched: boolean = false;
  @StorageProp('safe_top_vp') safeTop: number = 38;
  @StorageLink('nav_route') route: Route = new Route('tabs');
  /** 输入防抖：连续输入时只搜索最后一次，避免逐级触发多次请求 */
  private searchTimer: number = 0;

  /** 从“发现”的搜索入口进来是二级页，需要全局返回键；作为底栏 Tab 时不需要 */
  isSubPage(): boolean {
    return this.route.name === 'tabs_search' || this.route.name === 'search';
  }

  aboutToAppear(): void {
    this.history = Store.getList(Keys.HISTORY);
    if (this.isSubPage() && this.route.param.length > 0) {
      this.query = this.route.param;
      this.doSearch();
    }
  }

  async doSearch(force: boolean = false): Promise<void> {
    const trimmed = this.query.trim();
    if (trimmed.length === 0) {
      this.results = [];
      this.searched = false;
      this.loading = false;
      return;
    }
    if (this.searchTimer !== 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = 0;
    }
    // GitHub 链接解析：直接跳转仓库详情
    const match = trimmed.match(/github\.com\/([^/]+)\/([^/#?]+)/);
    if (match !== null && match.length >= 3) {
      Nav.push('details', `${match[1]}/${match[2].replace('.git', '')}`);
      return;
    }
    Store.rememberSearch(trimmed);
    this.history = Store.getList(Keys.HISTORY);
    this.loading = true;
    this.searched = true;
    const data = await Api.search(trimmed, this.source, this.language, this.sort, 0, force);
    const hidden = Store.getList(Keys.HIDDEN);
    this.results = data.filter((r: Repo): boolean => hidden.indexOf(r.name ?? '') < 0);
    this.loading = false;
  }

  /** 下拉刷新：有结果就按当前条件重搜，无关键词时仅刷新历史 */
  async pullRefresh(): Promise<void> {
    this.history = Store.getList(Keys.HISTORY);
    if (this.query.trim().length === 0) {
      return;
    }
    await this.doSearch(true);
  }

  /** 输入即搜：400ms 防抖，仅对最后一次输入发起请求 */
  scheduleSearch(value: string): void {
    this.query = value;
    if (this.searchTimer !== 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = 0;
    }
    const trimmed: string = value.trim();
    if (trimmed.length === 0) {
      this.results = [];
      this.searched = false;
      this.loading = false;
      return;
    }
    if (trimmed.length < 2) {
      return;
    }
    this.searchTimer = setTimeout((): void => {
      this.searchTimer = 0;
      if (this.query.trim() === trimmed) {
        this.doSearch();
      }
    }, 400);
  }

  @Builder
  filterSheet() {
    if (this.showFilters) {
      Stack() {
        Column().width('100%').height('100%').backgroundColor('#550E1626')
          .hitTestBehavior(HitTestMode.Block).onClick(() => { this.showFilters = false; })
        Column({ space: 14 }) {
          Text('筛选').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
          Text('来源').fontSize(12).fontColor(Palette.TEXT_SUB)
          Row({ space: 8 }) {
            ForEach(['all', 'github', 'codeberg', 'harmony'], (v: string) => {
              Text(v).fontSize(12)
                .fontColor(this.source === v ? Color.White : Palette.TEXT_SUB)
                .backgroundColor(this.source === v ? Palette.PRIMARY : Glass.SURFACE)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(14)
                .onClick(() => { this.source = v; })
            })
          }
          Text('编程语言').fontSize(12).fontColor(Palette.TEXT_SUB)
          TextInput({ placeholder: '如 Kotlin / Python', text: this.language })
            .height(38).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
            .border({ width: 1, color: Glass.STROKE }).borderRadius(12)
            .onChange((v: string) => { this.language = v; })
          Text('排序').fontSize(12).fontColor(Palette.TEXT_SUB)
          Row({ space: 8 }) {
            ForEach(['stars', 'forks', 'best-match', 'recently-released'], (v: string) => {
              Text(v).fontSize(11)
                .fontColor(this.sort === v ? Color.White : Palette.TEXT_SUB)
                .backgroundColor(this.sort === v ? Palette.PRIMARY : Glass.SURFACE)
                .padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(12)
                .onClick(() => { this.sort = v; })
            })
          }
          Row({ space: 10 }) {
            GlassButton({ label: '重置', onTap: () => {
              this.source = 'all'; this.language = ''; this.sort = 'stars';
            } })
            GlassButton({ label: '应用', primary: true, onTap: () => {
              this.showFilters = false;
              this.doSearch();
            } })
          }
          .width('100%')
        }
        .padding(20).width('86%')
        .borderRadius(Glass.RADIUS_XL)
        .backgroundColor(Glass.SURFACE_STRONG).backgroundBlurStyle(BlurStyle.Thick)
        .border({ width: 1, color: Glass.STROKE })
        .hitTestBehavior(HitTestMode.Block)
      }
      .width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
    }
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        if (this.isSubPage()) {
          GlassTopBar({ title: '搜索', subtitle: 'Search repositories' })
        } else {
          TabHeader({ title: '搜索', subtitle: 'Search repositories' })
        }

        Row({ space: 8 }) {
          TextInput({ placeholder: '搜索仓库、应用或粘贴 GitHub 链接', text: this.query })
            .height(42).layoutWeight(1).fontSize(13)
            .backgroundColor(Glass.SURFACE_STRONG).backgroundBlurStyle(BlurStyle.Thin)
            .border({ width: 1, color: Glass.STROKE }).borderRadius(21)
            .onChange((v: string) => { this.scheduleSearch(v); })
            .onSubmit(() => { this.doSearch(); })
          Text('⚙').fontSize(20).fontColor(Palette.PRIMARY).padding(6)
            .onClick(() => { this.showFilters = true; })
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 10 })

        if (this.history.length > 0 && this.query.length === 0) {
        GlassCard({ paddingValue: 14, outerPadLeft: Space.PAGE, outerPadRight: Space.PAGE }) {
          Column({ space: 8 }) {
            Row() {
              Text('搜索历史').fontSize(13).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Blank()
                Text('清空').fontSize(12).fontColor(Palette.PRIMARY)
                  .onClick(() => { Store.setList(Keys.HISTORY, []); this.history = []; })
              }.width('100%')
              ForEach(this.history.slice(0, 6), (item: string) => {
                Row({ space: 10 }) {
                  Text('◷').fontSize(13).fontColor(Palette.TEXT_HINT)
                  Text(item).fontSize(13).fontColor(Palette.TEXT_SUB).layoutWeight(1)
                    .onClick(() => { this.query = item; this.doSearch(); })
                  Text('×').fontSize(16).fontColor(Palette.TEXT_HINT)
                    .onClick(() => {
                      Store.setList(Keys.HISTORY, this.history.filter((v: string): boolean => v !== item));
                      this.history = Store.getList(Keys.HISTORY);
                    })
                }
                .width('100%').padding({ top: 4, bottom: 4 })
              }, (item: string): string => item)
            }
          }
        }

        PullRefresh({ onRefresh: (): Promise<void> => this.pullRefresh() }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.loading) {
              GlassCard({ paddingValue: 18 }) {
                Text('正在搜索…').fontSize(13).fontColor(Palette.TEXT_SUB)
              }
            } else if (this.searched && this.results.length === 0) {
              EmptyState({ message: '没有找到匹配结果，试试其他关键词', onRetry: () => this.doSearch() })
            } else {
              ForEach(this.results, (repo: Repo) => {
                RepoCard({ repo: repo,
                  onOpen: (r: Repo) => { Nav.push('details', r.name ?? ''); },
                  onLongPress: () => {},
                  onFavourite: () => {} })
              }, (repo: Repo): string => repo.name ?? '')
              if (this.results.length > 0) {
                GlassButton({ label: '加载更多', onTap: async () => {
                  const more = await Api.search(this.query, this.source, this.language, this.sort, this.results.length);
                  const known: string[] = this.results.map((r: Repo): string => r.name ?? '');
                  const added: Repo[] = more.filter((r: Repo): boolean => known.indexOf(r.name ?? '') < 0);
                  this.results = this.results.concat(added);
                } })
              }
              Blank().height(20)
            }
          }
          .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 12 })
          }
          .width('100%').height('100%')
        }
      }
      .width('100%').height('100%')
      this.filterSheet()
    }
    .width('100%').height('100%')
  }
}
