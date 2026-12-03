import { promptAction } from '@kit.ArkUI';
import { Repo, Release, Asset, Review } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { Downloader, Mirrors, MirrorDef } from '../service/Downloader';
import { AppContext } from '../common/AppContext';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar, Pill, SectionTitle } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 仓库详情：版本/资源选择、下载安装、收藏、README、评价与关联页面 */
@Component
export struct DetailsPage {
  @State param: string = '';
  @State owner: string = '';
  @State name: string = '';
  @State repo: Repo | null = null;
  @State releases: Release[] = [];
  @State selectedRelease: number = 0;
  @State selectedAsset: number = 0;
  @State readme: string = '';
  @State reviews: Review[] = [];
  @State showVersion: boolean = false;
  @State showAssets: boolean = false;
  @State showMirror: boolean = false;
  @State showTranslate: boolean = false;
  @State favourite: boolean = false;
  @State starred: boolean = false;
  @State progress: number = 0;
  @State status: string = '';
  @State includePre: boolean = false;

  aboutToAppear(): void {
    this.param = Nav.current().param;
    const parts = this.param.split('/');
    this.owner = parts.length > 0 ? parts[0] : '';
    this.name = parts.length > 1 ? parts[1] : '';
    this.includePre = Store.getBool(Keys.INCLUDE_PRE, false);
    this.load();
  }

  async load(): Promise<void> {
    this.repo = await Api.repository(this.owner, this.name);
    let list = await Api.releases(this.owner, this.name);
    if (list.length === 0) {
      list = Api.fallbackReleases(this.owner, this.name);
    }
    if (!this.includePre) {
      const stable = list.filter((r: Release): boolean => !r.prerelease);
      this.releases = stable.length > 0 ? stable : list;
    } else {
      this.releases = list;
    }
    this.readme = await Api.readme(this.owner, this.name);
    this.reviews = await Api.repoReviews(this.owner, this.name);
    this.favourite = Store.has(Keys.FAVOURITES, this.param);
    this.starred = Store.has(Keys.STARRED, this.param);
    Store.toggle(Keys.SEEN, this.param);
  }

  currentRelease(): Release | null {
    return this.releases.length > this.selectedRelease ? this.releases[this.selectedRelease] : null;
  }

  currentAsset(): Asset | null {
    const release = this.currentRelease();
    if (release === null || release.assets === undefined) {
      return null;
    }
    return release.assets.length > this.selectedAsset ? release.assets[this.selectedAsset] : null;
  }

  async install(): Promise<void> {
    const asset = this.currentAsset();
    if (asset === null || (asset.browser_download_url ?? '').length === 0) {
      promptAction.showToast({ message: '请选择可用的安装包资源', duration: 1800 });
      return;
    }
    try {
      await Downloader.download(asset.browser_download_url ?? '', asset.name ?? 'release.bin',
        this.param, this.currentRelease()?.tag_name ?? '', (progress: number, status: string) => {
          this.progress = progress;
          this.status = status;
        });
      promptAction.showToast({ message: '下载完成，已保存到应用缓存', duration: 2500 });
    } catch (err) {
      promptAction.showToast({ message: '下载失败：' + Downloader.errorText(err as Object), duration: 2500 });
    }
  }

  @Builder
  header() {
    GlassCard({ paddingValue: 18 }) {
      Column({ space: 12 }) {
        Row({ space: 12 }) {
          if ((this.repo?.avatar_url ?? '').length > 0) {
            Image(this.repo?.avatar_url).width(54).height(54).borderRadius(18).alt(' ')
          } else {
            Column() {
              Text(this.name.substring(0, 1).toUpperCase()).fontSize(22).fontWeight(FontWeight.Bold)
                .fontColor(Palette.PRIMARY)
            }.width(54).height(54).borderRadius(18).backgroundColor(Palette.PRIMARY_SOFT)
            .justifyContent(FlexAlign.Center)
          }
          Column({ space: 4 }) {
            Text(this.name).fontSize(19).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
            Text(this.owner).fontSize(12).fontColor(Palette.TEXT_SUB)
            Row({ space: 6 }) {
              Pill({ text: this.repo?.source ?? 'github' })
              if ((this.repo?.language ?? '').length > 0) {
                Pill({ text: this.repo?.language ?? '', tone: 1 })
              }
            }
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')

        Text(this.repo?.description ?? '正在获取仓库信息…').fontSize(13).fontColor(Palette.TEXT_SUB)
          .width('100%').maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })

        Row({ space: 16 }) {
          Text(`★ ${this.repo?.stars ?? 0}`).fontSize(12).fontColor(Palette.TEXT_SUB)
          Text(`⑂ ${this.repo?.forks ?? 0}`).fontSize(12).fontColor(Palette.TEXT_SUB)
          Text(`◇ ${this.repo?.license ?? '—'}`).fontSize(12).fontColor(Palette.TEXT_SUB)
        }
        Divider().color(Palette.DIVIDER)

        Row({ space: 8 }) {
          GlassButton({ label: this.status === 'downloading' ? `下载中 ${this.progress}%` : '下载安装',
            primary: true, onTap: () => this.install() })
          GlassButton({ label: this.favourite ? '已收藏' : '收藏', small: true, onTap: () => {
            this.favourite = Store.toggle(Keys.FAVOURITES, this.param);
          } })
          GlassButton({ label: this.starred ? '★' : '☆', small: true, onTap: () => {
            this.starred = Store.toggle(Keys.STARRED, this.param);
          } })
          GlassButton({ label: '↗', small: true, onTap: () => {
            AppContext.openUrl(this.repo?.html_url ?? `https://github.com/${this.param}`);
          } })
        }.width('100%')
        if (this.status.length > 0) {
          Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
            .width('100%').height(6).color(Palette.PRIMARY)
        }
      }
    }
  }

  @Builder
  releaseSection() {
    Column({ space: 10 }) {
      SectionTitle({ text: '版本与资源', action: '全部版本', onAction: () => { this.showVersion = true; } })
      if (this.currentRelease() !== null) {
        GlassCard({ paddingValue: 14 }) {
          Column({ space: 8 }) {
            Row() {
              Text(this.currentRelease()?.tag_name ?? '').fontSize(15).fontWeight(FontWeight.Bold)
                .fontColor(Palette.TEXT)
              Blank()
              if (this.currentRelease()?.prerelease === true) {
                Pill({ text: '预览版', tone: 2 })
              } else {
                Pill({ text: '稳定版', tone: 1 })
              }
            }.width('100%')
            Text(this.currentRelease()?.published_at ?? '').fontSize(11).fontColor(Palette.TEXT_HINT)
            Text((this.currentRelease()?.body ?? '').replace(/#+\s?/g, '').slice(0, 260))
              .fontSize(12).fontColor(Palette.TEXT_SUB).maxLines(6)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Divider().color(Palette.DIVIDER)
            Row({ space: 8 }) {
              Text(`资源：${this.currentAsset()?.name ?? '无'}`).fontSize(12)
                .fontColor(Palette.TEXT_SUB).layoutWeight(1)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text('切换 ›').fontSize(12).fontColor(Palette.PRIMARY)
                .onClick(() => { this.showAssets = true; })
            }.width('100%')
          }
        }
      }
      Row({ space: 8 }) {
        GlassButton({ label: '检查安装', small: true, onTap: () => {
          promptAction.showToast({ message: '鸿蒙不支持直接安装 APK；已提供下载与浏览器打开', duration: 2200 });
        } })
        GlassButton({ label: '镜像', small: true, onTap: () => { this.showMirror = true; } })
        GlassButton({ label: '翻译', small: true, onTap: () => { this.showTranslate = true; } })
      }
    }
  }

  @Builder
  linkRow(label: string, route: string) {
    Row() {
      Text(label).fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
      Text('›').fontSize(18).fontColor(Palette.TEXT_HINT)
    }
    .width('100%').padding({ top: 10, bottom: 10 })
    .onClick(() => { Nav.push(route, this.param); })
  }

  @Builder
  sheetContent() {
    if (this.showVersion || this.showAssets || this.showMirror || this.showTranslate) {
      Stack() {
        Column().width('100%').height('100%').backgroundColor('#550E1626')
          .hitTestBehavior(HitTestMode.Block).onClick(() => {
            this.showVersion = false; this.showAssets = false;
            this.showMirror = false; this.showTranslate = false;
          })
        GlassCard({ paddingValue: 18, widthValue: '88%', hitMode: HitTestMode.Block }) {
          Column({ space: 10 }) {
            Text(this.showVersion ? '选择版本' : (this.showAssets ? '选择资源' :
              (this.showMirror ? '下载镜像' : '翻译语言')))
              .fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
            Scroll() {
              Column({ space: 8 }) {
                if (this.showVersion) {
                  ForEach(this.releases, (r: Release, i: number) => {
                    Row({ space: 8 }) {
                      Text(r.tag_name ?? '').fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
                      if (i === this.selectedRelease) { Text('✓').fontSize(14).fontColor(Palette.PRIMARY) }
                    }.width('100%').padding(10).borderRadius(12)
                    .backgroundColor(i === this.selectedRelease ? Palette.PRIMARY_SOFT : Color.Transparent)
                    .onClick(() => { this.selectedRelease = i; this.selectedAsset = 0; this.showVersion = false; })
                  }, (r: Release): string => `${r.tag_name}`)
                } else if (this.showAssets) {
                  ForEach(this.currentRelease()?.assets ?? [], (a: Asset, i: number) => {
                    Row({ space: 8 }) {
                      Text(a.name ?? '').fontSize(12).fontColor(Palette.TEXT).layoutWeight(1)
                        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                      if (i === this.selectedAsset) { Text('✓').fontSize(14).fontColor(Palette.PRIMARY) }
                    }.width('100%').padding(10).borderRadius(12)
                    .backgroundColor(i === this.selectedAsset ? Palette.PRIMARY_SOFT : Color.Transparent)
                    .onClick(() => { this.selectedAsset = i; this.showAssets = false; })
                  }, (a: Asset): string => `${a.name}`)
                } else if (this.showMirror) {
                  ForEach(Mirrors.ALL, (m: MirrorDef) => {
                    Row({ space: 8 }) {
                      Text(m.name).fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
                      if (Store.get(Keys.MIRROR, 'direct') === m.id) {
                        Text('✓').fontSize(14).fontColor(Palette.PRIMARY)
                      }
                    }.width('100%').padding(10).borderRadius(12)
                    .onClick(() => { Store.set(Keys.MIRROR, m.id); this.showMirror = false; })
                  }, (m: MirrorDef): string => m.id)
                } else {
                  ForEach(['自动检测', '简体中文', 'English', '日本語', 'Français'], (lang: string) => {
                    Text(lang).fontSize(13).fontColor(Palette.TEXT).width('100%').padding(10)
                      .onClick(() => {
                        Store.set('translation_language', lang);
                        this.showTranslate = false;
                        promptAction.showToast({ message: `已选择：${lang}`, duration: 1500 });
                      })
                  }, (lang: string): string => lang)
                }
              }
            }.height(240)
            GlassButton({ label: '关闭', small: true, onTap: () => {
              this.showVersion = false; this.showAssets = false;
              this.showMirror = false; this.showTranslate = false;
            } })
          }
        }
      }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
    }
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: this.name, subtitle: this.owner, rightIcon: '↗', onRight: () => {
          AppContext.openUrl(this.repo?.html_url ?? `https://github.com/${this.param}`);
        } })
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          Column({ space: 12 }) {
            this.header()
            this.releaseSection()

            GlassCard({ paddingValue: 8 }) {
              Column() {
                this.linkRow('开发者主页', 'developer')
                this.linkRow('Issues 问题', 'repo_issues')
                this.linkRow('Pull Requests', 'repo_pulls')
                this.linkRow('安全公告', 'repo_security')
                this.linkRow('用户评价', 'reviews')
                this.linkRow('更新日志', 'markdown')
              }
            }

            GlassCard({ paddingValue: 14 }) {
              Column({ space: 8 }) {
                SectionTitle({ text: '关于' })
                Text(this.readme.replace(/```[\s\S]*?```/g, '').replace(/#+\s?/g, '')
                  .replace(/\[([^\]]+)\]\([^)]*\)/g, '$1').slice(0, 900))
                  .fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(19)
              }
            }

            if (this.reviews.length > 0) {
              GlassCard({ paddingValue: 14 }) {
                Column({ space: 8 }) {
                  SectionTitle({ text: '评价', action: '全部', onAction: () => Nav.push('reviews', this.param) })
                  ForEach(this.reviews.slice(0, 2), (r: Review) => {
                    Row({ space: 8 }) {
                      Text(`${r.rating ?? 5}★`).fontSize(12).fontColor(Palette.AMBER)
                      Text(r.title ?? r.body ?? '').fontSize(12).fontColor(Palette.TEXT_SUB)
                        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                    }
                  }, (r: Review): string => r.id ?? '')
                }
              }
            }
            Blank().height(24)
          }
          .width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%')
      this.sheetContent()
    }
    .width('100%').height('100%')
  }
}
