import { Repo, User } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar, EmptyState, SectionTitle } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { RepoCard } from '../components/RepoCard';

/** 开发者主页：资料、贡献概览、仓库列表与筛选排序 */
@Component
export struct DevProfilePage {
  @State owner: string = '';
  @State profile: User | null = null;
  @State repos: Repo[] = [];
  @State filter: string = 'all';
  @State sort: string = 'updated';
  @State loading: boolean = true;
  @State cells: number[] = [];

  aboutToAppear(): void {
    this.owner = Nav.current().param.split('/')[0];
    for (let i = 0; i < 70; i++) {
      this.cells.push(i);
    }
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    this.profile = await Api.user(this.owner);
    let list = await Api.userRepos(this.owner);
    if (list.length === 0) {
      list = Api.fallbackRepos('all').filter((r: Repo): boolean => r.owner === this.owner);
    }
    if (this.sort === 'stars') {
      list = list.slice().sort((a: Repo, b: Repo): number => (b.stars ?? 0) - (a.stars ?? 0));
    }
    this.repos = list;
    this.loading = false;
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: this.owner })
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          Column({ space: 12 }) {
            GlassCard({ paddingValue: 16 }) {
              Column({ space: 10 }) {
                Row({ space: 12 }) {
                  if ((this.profile?.avatar_url ?? '').length > 0) {
                    Image(this.profile?.avatar_url).width(60).height(60).borderRadius(20).alt(' ')
                  } else {
                    Column() {
                      Text(this.owner.substring(0, 1).toUpperCase())
                        .fontSize(24).fontColor(Color.White).fontWeight(FontWeight.Bold)
                    }.width(60).height(60).borderRadius(20).backgroundColor(Palette.PRIMARY)
                    .justifyContent(FlexAlign.Center)
                  }
                  Column({ space: 4 }) {
                    Text(this.profile?.name ?? this.owner).fontSize(17).fontWeight(FontWeight.Bold)
                      .fontColor(Palette.TEXT)
                    Text(this.profile?.location ?? '').fontSize(11).fontColor(Palette.TEXT_SUB)
                    Text(this.profile?.bio ?? '').fontSize(12).fontColor(Palette.TEXT_SUB).maxLines(2)
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                }.width('100%')
                Row({ space: 16 }) {
                  Text(`${this.profile?.followers ?? 0} 关注者`).fontSize(12).fontColor(Palette.TEXT_SUB)
                  Text(`${this.profile?.public_repos ?? this.repos.length} 仓库`).fontSize(12).fontColor(Palette.TEXT_SUB)
                }
              }
            }

            SectionTitle({ text: '贡献日历' })
            GlassCard({ paddingValue: 12 }) {
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                ForEach(this.cells, (i: number) => {
                  Column()
                    .width(11).height(11).borderRadius(3)
                    .backgroundColor(i % 7 === 0 ? Palette.PRIMARY_SOFT :
                      (i % 3 === 0 ? '#BFE8D8' : '#E7EEFF'))
                    .margin({ right: 3, bottom: 3 })
                }, (i: number): string => `${i}`)
              }.width('100%')
            }

            Row({ space: 8 }) {
              ForEach(['all', 'sources', 'forks'], (v: string) => {
                Text(v).fontSize(12)
                  .fontColor(this.filter === v ? Color.White : Palette.TEXT_SUB)
                  .backgroundColor(this.filter === v ? Palette.PRIMARY : Glass.SURFACE)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 }).borderRadius(14)
                  .onClick(() => { this.filter = v; })
              }, (v: string): string => v)
              Blank()
              GlassButton({ label: this.sort === 'stars' ? '按星标' : '按更新', small: true, onTap: () => {
                this.sort = this.sort === 'stars' ? 'updated' : 'stars';
                this.load();
              } })
            }.width('100%')

            if (this.loading) {
              GlassCard({ paddingValue: 18 }) {
                Text('正在加载仓库…').fontSize(13).fontColor(Palette.TEXT_SUB)
              }
            } else if (this.repos.length === 0) {
              EmptyState({ message: '暂无仓库', onRetry: () => this.load() })
            } else {
              ForEach(this.repos, (repo: Repo) => {
                RepoCard({ repo: repo,
                  onOpen: () => Nav.push('details', repo.name ?? ''),
                  onLongPress: () => {},
                  onFavourite: () => {} })
              }, (repo: Repo): string => repo.name ?? '')
            }
            Blank().height(20)
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
