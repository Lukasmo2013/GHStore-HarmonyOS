import { promptAction } from '@kit.ArkUI';
import { Repo } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { RepoCard } from '../components/RepoCard';

/** 我的仓库：登录后读取当前账号仓库（含私有），支持原创 / Fork 过滤与搜索 */
@Component
export struct MyReposPage {
  @State allRepos: Repo[] = [];
  @State repos: Repo[] = [];
  @State query: string = '';
  @State filter: number = 0;
  @State loading: boolean = true;
  @State login: string = '';
  @State message: string = '';

  aboutToAppear(): void {
    this.login = Store.get('login_name');
    Api.ApiConfig.token = Store.get(Keys.TOKEN);
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    const token = Store.get(Keys.TOKEN);
    Api.ApiConfig.token = token;
    this.login = Store.get('login_name');
    if (token.length === 0) {
      this.allRepos = [];
      this.repos = [];
      this.message = '请先登录 GitHub，再查看个人仓库。';
      this.loading = false;
      return;
    }
    let list = await Api.myRepos();
    if (list.length === 0 && this.login.length > 0) {
      list = await Api.userRepos(this.login);
    }
    list.sort((a: Repo, b: Repo): number => {
      const left: string = a.updated_at ?? '';
      const right: string = b.updated_at ?? '';
      return left < right ? 1 : (left > right ? -1 : 0);
    });
    this.allRepos = list;
    this.message = list.length === 0 ? '未能获取仓库，请检查 Token 权限（repo）或网络后重试。' : '';
    this.applyFilter();
    this.loading = false;
  }

  applyFilter(): void {
    let list: Repo[] = this.allRepos.slice();
    if (this.filter === 1) {
      list = list.filter((r: Repo): boolean => r.fork !== true);
    } else if (this.filter === 2) {
      list = list.filter((r: Repo): boolean => r.fork === true);
    }
    const q: string = this.query.trim().toLowerCase();
    if (q.length > 0) {
      list = list.filter((r: Repo): boolean =>
        (r.name ?? '').toLowerCase().includes(q) ||
        (r.description ?? '').toLowerCase().includes(q) ||
        (r.language ?? '').toLowerCase().includes(q));
    }
    this.repos = list;
  }

  @Builder
  chip(index: number, label: string) {
    Text(label).fontSize(12)
      .fontColor(this.filter === index ? Palette.PRIMARY : Palette.TEXT_SUB)
      .backgroundColor(this.filter === index ? Palette.PRIMARY_SOFT : Glass.SURFACE)
      .backgroundBlurStyle(BlurStyle.Thin)
      .padding({ left: 13, right: 13, top: 7, bottom: 7 }).borderRadius(16)
      .onClick(() => {
        this.filter = index;
        this.applyFilter();
      })
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({
          title: '个人仓库',
          subtitle: this.login.length > 0 ? `@${this.login}` : 'GitHub Account',
          rightIcon: '↻',
          onRight: () => {
            this.load();
          }
        })

        Row({ space: 8 }) {
          this.chip(0, '全部')
          this.chip(1, '原创')
          this.chip(2, 'Fork')
        }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 8 })

        Row({ space: 8 }) {
          TextInput({ placeholder: '搜索我的仓库…', text: this.query })
            .height(38).layoutWeight(1).fontSize(13)
            .backgroundColor(Glass.SURFACE_STRONG).borderRadius(19)
            .border({ width: 1, color: Glass.STROKE })
            .onChange((v: string) => {
              this.query = v;
              this.applyFilter();
            })
        }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 8 })

        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
            Column({ space: 12 }) {
              if (this.loading) {
                GlassCard({ paddingValue: 18 }) {
                  Text('正在加载个人仓库…').fontSize(13).fontColor(Palette.TEXT_SUB)
                }
              } else if (this.message.length > 0) {
                GlassCard({ paddingValue: 18 }) {
                  Column({ space: 12 }) {
                    Text(this.message).fontSize(13).fontColor(Palette.TEXT_SUB).lineHeight(20)
                    if (Store.get(Keys.TOKEN).length === 0) {
                      GlassButton({ label: '去登录', primary: true, small: true,
                        onTap: () => Nav.push('auth') })
                    } else {
                      GlassButton({ label: '重试', primary: true, small: true,
                        onTap: () => this.load() })
                    }
                  }.width('100%').alignItems(HorizontalAlign.Start)
                }
              } else if (this.repos.length === 0) {
                EmptyState({ message: '没有匹配的仓库', onRetry: () => this.load() })
              } else {
                ForEach(this.repos, (repo: Repo) => {
                  RepoCard({
                    repo: repo,
                    onOpen: (item: Repo): void => { Nav.push('details', item.name ?? ''); },
                    onLongPress: (item: Repo): void => {
                      promptAction.showToast({ message: item.name ?? '', duration: 1200 });
                    },
                    onFavourite: (): void => {}
                  })
                }, (repo: Repo): string => `${repo.id ?? repo.name ?? ''}`)
              }
              Blank().height(20)
            }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
