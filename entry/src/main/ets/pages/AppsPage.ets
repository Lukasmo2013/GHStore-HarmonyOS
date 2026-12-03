import { promptAction } from '@kit.ArkUI';
import { LibraryApp, DownloadTask, Asset } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { Downloader } from '../service/Downloader';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar, Pill, SectionTitle } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 应用库：本地管理的应用、更新、下载队列与导入向导 */
@Component
export struct AppsPage {
  @State apps: LibraryApp[] = [];
  @State tasks: DownloadTask[] = [];
  @State query: string = '';
  @State sort: string = 'name';
  @State showAdd: boolean = false;
  @State addUrl: string = '';
  @State tab: number = 0;

  aboutToAppear(): void {
    this.refresh();
  }

  refresh(): void {
    try {
      this.apps = JSON.parse(Store.get(Keys.LIBRARY, '[]')) as LibraryApp[];
    } catch (err) {
      this.apps = [];
    }
    this.tasks = Downloader.tasks();
  }

  /** 下拉刷新：重读本地应用库与下载队列，并检查 GitHub 最新版本 */
  async pullRefresh(): Promise<void> {
    this.refresh();
    if (this.apps.length > 0) {
      await this.checkUpdates();
    }
  }

  /** 从本地库条目解析 owner / repo，兼容只有 repoName 的历史数据 */
  repoParts(app: LibraryApp): string[] {
    const full: string = app.repoName ?? app.packageName ?? '';
    const parts: string[] = full.split('/');
    const owner: string = app.owner ?? (parts.length > 0 ? parts[0] : '');
    const repo: string = app.name ?? (parts.length > 1 ? parts[1] : '');
    return [owner, repo];
  }

  /** 应用库一键下载：优先 HAP，其次 APK，最后取第一个可用资源 */
  async downloadApp(app: LibraryApp): Promise<void> {
    const parts: string[] = this.repoParts(app);
    const owner: string = parts[0];
    const repo: string = parts[1];
    if (owner.length === 0 || repo.length === 0) {
      promptAction.showToast({ message: '仓库信息不完整，请重新关联', duration: 1800 });
      return;
    }
    this.tab = 1;
    this.refresh();
    promptAction.showToast({ message: '正在查找可下载资源…', duration: 1200 });
    let list = await Api.releases(owner, repo);
    if (list.length === 0) {
      list = Api.fallbackReleases(owner, repo);
    }
    const assets: Asset[] = list.length > 0 ? (list[0].assets ?? []) : [];
    let asset: Asset | undefined = assets.find((a: Asset): boolean =>
      (a.name ?? '').toLowerCase().endsWith('.hap'));
    if (asset === undefined) {
      asset = assets.find((a: Asset): boolean => (a.name ?? '').toLowerCase().endsWith('.apk'));
    }
    if (asset === undefined && assets.length > 0) {
      asset = assets[0];
    }
    if (asset === undefined || (asset.browser_download_url ?? '').length === 0) {
      promptAction.showToast({ message: '该版本暂无可下载资源', duration: 1800 });
      return;
    }
    try {
      await Downloader.download(asset.browser_download_url ?? '', asset.name ?? `${repo}.bin`,
        `${owner}/${repo}`, list[0].tag_name ?? '', (progress: number, status: string): void => {
          if (status === 'done' || status === 'failed') {
            this.tasks = Downloader.tasks();
          }
        });
      promptAction.showToast({ message: '下载完成，已保存到应用缓存', duration: 2000 });
    } catch (err) {
      promptAction.showToast({ message: `下载失败：${Downloader.errorText(err as Object)}`, duration: 2500 });
    }
    this.refresh();
  }

  addApp(): void {
    const raw = this.addUrl.trim();
    if (raw.length === 0) {
      return;
    }
    const parts = raw.replace(/^https?:\/\/github\.com\//, '').replace(/\.git$/, '').split('/');
    const owner = parts.length > 0 ? parts[0] : '';
    const name = parts.length > 1 ? parts[1] : '';
    if (owner.length === 0 || name.length === 0) {
      promptAction.showToast({ message: '请输入 owner/repo 或 GitHub 链接', duration: 1800 });
      return;
    }
    const app: LibraryApp = {
      packageName: `${owner}/${name}`, name: name, owner: owner, repoName: `${owner}/${name}`,
      source: 'github', version: '—', latestVersion: '—', updateAvailable: false, addedAt: Date.now()
    };
    const list = this.apps.filter((a: LibraryApp): boolean => a.packageName !== app.packageName);
    list.unshift(app);
    this.apps = list;
    Store.set(Keys.LIBRARY, JSON.stringify(list));
    this.addUrl = '';
    this.showAdd = false;
    promptAction.showToast({ message: '已加入应用库', duration: 1500 });
  }

  async checkUpdates(): Promise<void> {
    promptAction.showToast({ message: '正在检查更新…', duration: 1200 });
    for (let i = 0; i < this.apps.length; i++) {
      const app = this.apps[i];
      const parts: string[] = this.repoParts(app);
      const list = await Api.releases(parts[0], parts[1]);
      const latest = list.length > 0 ? list[0].tag_name ?? '—' : '—';
      app.latestVersion = latest;
      app.updateAvailable = latest !== app.version && latest !== '—';
      app.version = app.version === '—' ? latest : app.version;
    }
    this.apps = this.apps.slice();
    Store.set(Keys.LIBRARY, JSON.stringify(this.apps));
  }

  removeApp(packageName: string): void {
    this.apps = this.apps.filter((a: LibraryApp): boolean => a.packageName !== packageName);
    Store.set(Keys.LIBRARY, JSON.stringify(this.apps));
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: '应用库', subtitle: 'Apps & Downloads', rightIcon: '+', onRight: () => {
          this.showAdd = true;
        } })

        Row({ space: 8 }) {
          this.tabButton(0, '我的应用')
          this.tabButton(1, `下载队列 (${this.tasks.length})`)
        }
        .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 8 })

        if (this.tab === 0) {
          Row({ space: 8 }) {
            TextInput({ placeholder: '搜索应用库…', text: this.query })
              .height(38).layoutWeight(1).fontSize(13)
              .backgroundColor(Glass.SURFACE_STRONG).borderRadius(19)
              .border({ width: 1, color: Glass.STROKE })
              .onChange((v: string) => { this.query = v; })
            Text('⇅').fontSize(18).fontColor(Palette.PRIMARY).padding(6)
              .onClick(() => { this.sort = this.sort === 'name' ? 'updated' : 'name'; })
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, bottom: 8 })

          PullRefresh({ onRefresh: (): Promise<void> => this.pullRefresh() }) {
          Scroll() {
            Column({ space: 12 }) {
              if (this.apps.length > 0) {
                GlassCard({ paddingValue: 14 }) {
                  Row() {
                    Column({ space: 3 }) {
                      Text(`${this.apps.filter((a: LibraryApp): boolean => a.updateAvailable === true).length} 个应用可更新`)
                        .fontSize(14).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                      Text('检查 GitHub Releases 上的最新版本').fontSize(11).fontColor(Palette.TEXT_SUB)
                    }.layoutWeight(1)
                    GlassButton({ label: '全部更新', small: true, primary: true, onTap: () => this.checkUpdates() })
                  }.width('100%')
                }
              }
              ForEach(this.apps.filter((a: LibraryApp): boolean =>
                this.query.length === 0 || (a.name ?? '').toLowerCase().includes(this.query.toLowerCase())),
              (app: LibraryApp) => {
                GlassCard({ paddingValue: 14 }) {
                  Column({ space: 8 }) {
                    Row({ space: 10 }) {
                      Column() {
                        Text((app.name ?? '?').substring(0, 1).toUpperCase()).fontSize(16)
                          .fontWeight(FontWeight.Bold).fontColor(Palette.PRIMARY)
                      }.width(40).height(40).borderRadius(13).backgroundColor(Palette.PRIMARY_SOFT)
                      .justifyContent(FlexAlign.Center)
                      Column({ space: 3 }) {
                        Text(app.name ?? '').fontSize(14).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                        Text(app.repoName ?? '').fontSize(11).fontColor(Palette.TEXT_SUB)
                      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                      if (app.updateAvailable === true) { Pill({ text: '可更新', tone: 2 }) }
                    }.width('100%')
                    Row({ space: 8 }) {
                      Text(`已安装 ${app.version ?? '—'}  /  最新 ${app.latestVersion ?? '—'}`)
                        .fontSize(11).fontColor(Palette.TEXT_SUB).layoutWeight(1)
                      Text('下载').fontSize(12).fontColor(Palette.TEAL)
                        .onClick(() => this.downloadApp(app))
                      Text('详情 ›').fontSize(12).fontColor(Palette.PRIMARY)
                        .onClick(() => Nav.push('details', app.repoName ?? ''))
                      Text('移除').fontSize(12).fontColor(Palette.ROSE)
                        .onClick(() => this.removeApp(app.packageName ?? ''))
                    }.width('100%')
                  }
                }
              }, (app: LibraryApp): string => app.packageName ?? '')
              if (this.apps.length === 0) {
                GlassCard({ paddingValue: 20 }) {
                  Column({ space: 10 }) {
                    Text('应用库还是空的').fontSize(14).fontColor(Palette.TEXT)
                    Text('点击右上角 + 通过链接关联仓库，或从星标中导入。')
                      .fontSize(12).fontColor(Palette.TEXT_SUB)
                    GlassButton({ label: '从星标导入', small: true, onTap: () => Nav.push('collection', 'starred') })
                  }
                }
              }
              Blank().height(20)
            }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
          }
        } else {
          PullRefresh({ onRefresh: (): Promise<void> => this.pullRefresh() }) {
          Scroll() {
            Column({ space: 12 }) {
              if (this.tasks.length === 0) {
                GlassCard({ paddingValue: 20 }) {
                  Text('暂无下载任务').fontSize(13).fontColor(Palette.TEXT_SUB)
                }
              }
              ForEach(this.tasks, (task: DownloadTask) => {
                GlassCard({ paddingValue: 14 }) {
                  Column({ space: 8 }) {
                    Row() {
                      Text(task.name ?? '').fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
                        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(task.status ?? '').fontSize(11).fontColor(Palette.TEXT_SUB)
                    }.width('100%')
                    Progress({ value: task.progress ?? 0, total: 100, type: ProgressType.Linear })
                      .width('100%').height(6).color(Palette.PRIMARY)
                    Row({ space: 8 }) {
                      Text(task.repoName ?? '').fontSize(11).fontColor(Palette.TEXT_HINT).layoutWeight(1)
                      Text('取消').fontSize(11).fontColor(Palette.ROSE)
                        .onClick(() => { Downloader.cancel(task.id ?? ''); this.tasks = Downloader.tasks(); })
                      Text('打开').fontSize(11).fontColor(Palette.PRIMARY)
                        .onClick(() => Downloader.openInBrowser(task.url ?? ''))
                    }.width('100%')
                  }
                }
              }, (task: DownloadTask): string => task.id ?? '')
              if (this.tasks.length > 0) {
                GlassButton({ label: '清除已完成', onTap: () => {
                  Downloader.clearCompleted(); this.tasks = Downloader.tasks();
                } })
              }
              Blank().height(20)
            }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
          }
        }

        if (this.showAdd) {
          Stack() {
            Column().width('100%').height('100%').backgroundColor('#550E1626')
              .hitTestBehavior(HitTestMode.Block).onClick(() => { this.showAdd = false; })
            GlassCard({ paddingValue: 18, widthValue: '86%', hitMode: HitTestMode.Block }) {
              Column({ space: 12 }) {
                Text('关联仓库到应用库').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                TextInput({ placeholder: 'owner/repo 或 GitHub 链接', text: this.addUrl })
                  .height(40).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
                  .border({ width: 1, color: Glass.STROKE }).borderRadius(12)
                  .onChange((v: string) => { this.addUrl = v; })
                Text('导入后即可跟踪该仓库的版本更新，并快速下载发布资源。')
                  .fontSize(11).fontColor(Palette.TEXT_SUB)
                Row({ space: 10 }) {
                  GlassButton({ label: '取消', onTap: () => { this.showAdd = false; } })
                  GlassButton({ label: '添加', primary: true, onTap: () => this.addApp() })
                }
              }.width('100%')
            }
          }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }

  @Builder
  tabButton(index: number, label: string) {
    Text(label).fontSize(12)
      .fontColor(this.tab === index ? Palette.PRIMARY : Palette.TEXT_SUB)
      .backgroundColor(this.tab === index ? Palette.PRIMARY_SOFT : Glass.SURFACE)
      .backgroundBlurStyle(BlurStyle.Thin)
      .padding({ left: 14, right: 14, top: 7, bottom: 7 }).borderRadius(16)
      .onClick(() => { this.tab = index; this.refresh(); })
  }
}
