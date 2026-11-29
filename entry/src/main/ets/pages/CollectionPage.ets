import { Repo, Release } from '../model/Models';
import { Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassTopBar, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';
import { RepoCard } from '../components/RepoCard';

/** 通用集合页：星标、收藏、最近浏览、更新日志与许可 */
@Component
export struct CollectionPage {
  @State mode: string = '';
  @State repos: Repo[] = [];
  @State loading: boolean = true;
  @State releaseNotes: Release[] = [];

  aboutToAppear(): void {
    this.mode = Nav.current().param;
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    if (this.mode.indexOf('星标') >= 0) {
      const login = Store.get('login_name');
      let list: Repo[] = [];
      if (login.length > 0) {
        list = await Api.starred(login);
      }
      if (list.length === 0) {
        const names = Store.getList(Keys.STARRED);
        const all = Api.fallbackRepos('all');
        list = names.map((n: string): Repo => all.find((r: Repo): boolean => r.name === n) ?? { name: n });
      }
      this.repos = list;
    } else if (this.mode.indexOf('最近') >= 0) {
      const names = Store.getList(Keys.SEEN);
      const all = Api.fallbackRepos('all');
      this.repos = names.map((n: string): Repo => all.find((r: Repo): boolean => r.name === n) ?? { name: n }).reverse();
    } else if (this.mode.indexOf('更新') >= 0) {
      this.releaseNotes = Api.fallbackReleases('komi-store', 'komi-store');
    } else if (this.mode.indexOf('许可') >= 0) {
      this.releaseNotes = [];
    } else {
      const names = Store.getList(Keys.FAVOURITES);
      const all = Api.fallbackRepos('all');
      this.repos = names.map((n: string): Repo => all.find((r: Repo): boolean => r.name === n) ?? { name: n });
    }
    this.loading = false;
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: this.mode.length > 0 ? this.mode : '收藏' })
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.loading) {
              GlassCard({ paddingValue: 18 }) {
                Text('正在加载…').fontSize(13).fontColor(Palette.TEXT_SUB)
              }
            } else if (this.mode.indexOf('更新') >= 0) {
              ForEach(this.releaseNotes, (r: Release) => {
                GlassCard({ paddingValue: 14 }) {
                  Column({ space: 6 }) {
                    Text(r.tag_name ?? '').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                    Text(r.published_at ?? '').fontSize(11).fontColor(Palette.TEXT_HINT)
                    Text((r.body ?? '').replace(/#+\s?/g, '')).fontSize(12).fontColor(Palette.TEXT_SUB)
                  }
                }
              }, (r: Release): string => `${r.tag_name}`)
            } else if (this.mode.indexOf('许可') >= 0) {
              GlassCard({ paddingValue: 16 }) {
                Text('GHStore 基于 Komi Store 项目二次开发，原项目采用 Apache-2.0 许可证。\n\n本鸿蒙版本遵循原项目许可要求，所有第三方库版权归各自作者所有。\n\n版权所有 © 2026 莫洁安\n源代码：https://github.com/komi-store/komi-store')
                  .fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(20)
              }
            } else if (this.repos.length === 0) {
              EmptyState({ message: '这里还是空的', onRetry: () => this.load() })
            } else {
              ForEach(this.repos, (repo: Repo) => {
                RepoCard({ repo: repo,
                  onOpen: () => {
                    if ((repo.name ?? '').indexOf('/') > 0) {
                      Nav.push('details', repo.name ?? '');
                    }
                  },
                  onLongPress: () => {},
                  onFavourite: () => {}
                })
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
