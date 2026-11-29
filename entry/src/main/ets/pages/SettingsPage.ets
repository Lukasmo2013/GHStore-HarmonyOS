import { promptAction } from '@kit.ArkUI';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store, Keys } from '../service/Store';
import { Mirrors, MirrorDef } from '../service/Downloader';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 设置：外观、连接、安装、存储、翻译、隐私、来源与诊断 */
@Component
export struct SettingsPage {
  @Prop mode: string = '';
  @State theme: string = 'system';
  @State language: string = 'zh-CN';
  @State mirror: string = 'direct';
  @State hosts: string[] = [];
  @State newHost: string = '';
  @State hidden: string[] = [];
  @State skipped: string[] = [];
  @State autoUpdate: boolean = false;
  @State preRelease: boolean = false;
  @State hideSeen: boolean = false;
  @State translation: string = 'Google';
  @State installer: string = 'default';

  aboutToAppear(): void {
    this.reload();
  }

  /** 从本地存储重新读取全部设置项（下拉刷新调用） */
  reload(): void {
    this.theme = Store.get(Keys.THEME, 'system');
    this.language = Store.get(Keys.LANGUAGE, 'zh-CN');
    this.mirror = Store.get(Keys.MIRROR, 'direct');
    this.hosts = Store.getList(Keys.HOSTS);
    this.hidden = Store.getList(Keys.HIDDEN);
    this.skipped = Store.getList(Keys.SKIPPED);
    this.autoUpdate = Store.getBool(Keys.AUTO_UPDATE, false);
    this.preRelease = Store.getBool(Keys.INCLUDE_PRE, false);
    this.hideSeen = Store.getBool(Keys.HIDE_SEEN, false);
    this.translation = Store.get('translation_provider', 'Google');
    this.installer = Store.get('installer_type', 'default');
  }

  @Builder
  switchRow(label: string, key: string, checked: boolean, onToggle: (value: boolean) => void) {
    Row() {
      Text(label).fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: checked })
        .onChange((v: boolean) => {
          Store.setBool(key, v);
          onToggle(v);
        })
    }.width('100%').padding({ top: 10, bottom: 10 })
  }

  @Builder
  navRow(label: string, value: string, route: string) {
    Row() {
      Text(label).fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
      Text(value).fontSize(12).fontColor(Palette.TEXT_SUB)
      Text('›').fontSize(17).fontColor(Palette.TEXT_HINT)
    }.width('100%').padding({ top: 11, bottom: 11 })
    .onClick(() => Nav.push(route, label))
  }

  @Builder
  appearance() {
    Column({ space: 6 }) {
      Text('外观').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
      GlassCard({ paddingValue: 6 }) {
        Column() {
          this.navRow('主题', this.theme, 'option_theme')
          this.navRow('语言', this.language, 'option_language')
          this.navRow('强调色', Store.get('app_accent', 'cobalt'), 'option_accent')
          this.switchRow('隐藏已读仓库', Keys.HIDE_SEEN, this.hideSeen, (v: boolean) => { this.hideSeen = v; })
        }
      }
    }
  }

  @Builder
  connection() {
    Column({ space: 6 }) {
      Text('连接与下载').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
      GlassCard({ paddingValue: 6 }) {
        Column() {
          this.navRow('下载镜像', Mirrors.find(this.mirror).name, 'option_mirror')
          this.navRow('自定义 Forgejo 主机', `${this.hosts.length}`, 'option_hosts')
          this.navRow('代理地址', Store.get('proxy_url', '未设置'), 'option_proxy')
        }
      }
    }
  }

  @Builder
  installation() {
    Column({ space: 6 }) {
      Text('安装与更新').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
      GlassCard({ paddingValue: 6 }) {
        Column() {
          this.navRow('安装方式', this.installer, 'option_installer')
          this.switchRow('自动检查更新', Keys.AUTO_UPDATE, this.autoUpdate, (v: boolean) => { this.autoUpdate = v; })
          this.switchRow('包含预发布版本', Keys.INCLUDE_PRE, this.preRelease, (v: boolean) => { this.preRelease = v; })
          this.navRow('跳过的更新', `${this.skipped.length}`, 'option_skipped')
          this.navRow('隐藏的仓库', `${this.hidden.length}`, 'option_hidden')
        }
      }
    }
  }

  @Builder
  more() {
    Column({ space: 6 }) {
      Text('翻译、隐私与诊断').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
      GlassCard({ paddingValue: 6 }) {
        Column() {
          this.navRow('翻译服务', this.translation, 'option_translation')
          this.navRow('主机令牌', Store.get(Keys.TOKEN, '').length > 0 ? '已设置' : '未设置', 'option_tokens')
          this.navRow('存储与缓存', '清理下载缓存', 'option_storage')
          this.navRow('诊断信息', '查看', 'option_diagnostics')
          this.navRow('开源许可', '查看', 'option_licenses')
          this.navRow('反馈与社区', '查看', 'option_feedback')
        }
      }
    }
  }

  @Builder
  optionPage() {
    Column({ space: 12 }) {
      if (this.mode === 'option_theme') {
        ForEach(['system', 'light', 'dark'], (v: string) => {
          GlassButton({ label: v, active: this.theme === v, onTap: () => {
            this.theme = v; Store.set(Keys.THEME, v);
          } })
        }, (v: string): string => v)
      } else if (this.mode === 'option_language') {
        ForEach(['zh-CN', 'en', 'ja', 'ko', 'fr', 'ar'], (v: string) => {
          GlassButton({ label: v, active: this.language === v, onTap: () => {
            this.language = v; Store.set(Keys.LANGUAGE, v);
          } })
        }, (v: string): string => v)
      } else if (this.mode === 'option_accent') {
        ForEach(['cobalt', 'crimson', 'sun', 'frost', 'mono'], (v: string) => {
          GlassButton({ label: v, active: Store.get('app_accent', 'cobalt') === v, onTap: () => {
            Store.set('app_accent', v);
          } })
        }, (v: string): string => v)
      } else if (this.mode === 'option_mirror') {
        ForEach(Mirrors.ALL, (m: MirrorDef) => {
          GlassButton({ label: m.name, active: this.mirror === m.id, onTap: () => {
            this.mirror = m.id; Store.set(Keys.MIRROR, m.id);
          } })
        }, (m: MirrorDef): string => m.id)
      } else if (this.mode === 'option_translation') {
        ForEach(['Google', 'LibreTranslate', 'DeepL', 'Microsoft', '有道'], (v: string) => {
          GlassButton({ label: v, active: this.translation === v, onTap: () => {
            this.translation = v; Store.set('translation_provider', v);
          } })
        }, (v: string): string => v)
      } else if (this.mode === 'option_installer') {
        ForEach(['default', 'shizuku', 'dhizuku', 'root'], (v: string) => {
          GlassButton({ label: v, active: this.installer === v, onTap: () => {
            this.installer = v; Store.set('installer_type', v);
          } })
        }, (v: string): string => v)
      } else if (this.mode === 'option_hosts') {
        ForEach(this.hosts, (h: string) => {
          Row() {
            Text(h).fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
            Text('×').fontSize(17).fontColor(Palette.ROSE).onClick(() => {
              this.hosts = this.hosts.filter((v: string): boolean => v !== h);
              Store.setList(Keys.HOSTS, this.hosts);
            })
          }.width('100%').padding(10)
        }, (h: string): string => h)
        Row({ space: 8 }) {
          TextInput({ placeholder: 'forgejo.example.com', text: this.newHost })
            .height(38).layoutWeight(1).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
            .borderRadius(12).border({ width: 1, color: Glass.STROKE })
            .onChange((v: string) => { this.newHost = v; })
          GlassButton({ label: '添加', small: true, onTap: () => {
            if (this.newHost.length > 0) {
              this.hosts.push(this.newHost);
              Store.setList(Keys.HOSTS, this.hosts);
              Api.ApiConfig.customHosts = this.hosts;
              this.newHost = '';
            }
          } })
        }.width('100%')
      } else if (this.mode === 'option_hidden' || this.mode === 'option_skipped') {
        ForEach(this.mode === 'option_hidden' ? this.hidden : this.skipped, (v: string) => {
          Row() {
            Text(v).fontSize(13).fontColor(Palette.TEXT).layoutWeight(1)
              .onClick(() => Nav.push('details', v))
            Text('×').fontSize(17).fontColor(Palette.ROSE).onClick(() => {
              Store.toggle(this.mode === 'option_hidden' ? Keys.HIDDEN : Keys.SKIPPED, v);
              this.hidden = Store.getList(Keys.HIDDEN);
              this.skipped = Store.getList(Keys.SKIPPED);
            })
          }.width('100%').padding(10)
        }, (v: string): string => v)
      } else if (this.mode === 'option_tokens') {
        GlassCard({ paddingValue: 14 }) {
          Column({ space: 8 }) {
            Text('GitHub Personal Access Token').fontSize(13).fontColor(Palette.TEXT)
            TextInput({ placeholder: 'ghp_...', text: Store.get(Keys.TOKEN) })
              .height(40).fontSize(12).backgroundColor(Glass.SURFACE_STRONG)
              .borderRadius(12).border({ width: 1, color: Glass.STROKE })
              .onChange((v: string) => { Store.set(Keys.TOKEN, v); Api.ApiConfig.token = v; })
            Text('仅保存在本机，用于访问 GitHub API。').fontSize(11).fontColor(Palette.TEXT_SUB)
          }
        }
      } else if (this.mode === 'option_storage') {
        GlassButton({ label: '清理下载缓存', primary: true, onTap: () => {
          DownloaderClear();
          promptAction.showToast({ message: '已清理下载记录', duration: 1500 });
        } })
      } else if (this.mode === 'option_diagnostics') {
        GlassCard({ paddingValue: 14 }) {
          Column({ space: 6 }) {
            Text('平台：HarmonyOS API 26').fontSize(12).fontColor(Palette.TEXT_SUB)
            Text('Bundle：com.komistore.harmony').fontSize(12).fontColor(Palette.TEXT_SUB)
            Text(`镜像：${Mirrors.find(this.mirror).name}`).fontSize(12).fontColor(Palette.TEXT_SUB)
            Text(`收藏：${Store.getList(Keys.FAVOURITES).length}`).fontSize(12).fontColor(Palette.TEXT_SUB)
          }
        }
      } else if (this.mode === 'option_licenses' || this.mode === 'option_feedback') {
        GlassCard({ paddingValue: 14 }) {
          Text(this.mode === 'option_licenses'
            ? 'GHStore 基于 Komi Store 项目二次开发，遵循 Apache-2.0 / MIT 开源许可证；原始项目版权归 Komi Store 贡献者所有，本版本版权归莫洁安所有。'
            : '问题反馈：https://github.com/komi-store/komi-store/issues\n社区：https://discord.komistore.app')
            .fontSize(12).fontColor(Palette.TEXT_SUB)
        }
      } else if (this.mode === 'option_proxy') {
        TextInput({ placeholder: 'http://127.0.0.1:7890', text: Store.get('proxy_url') })
          .height(42).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
          .borderRadius(12).border({ width: 1, color: Glass.STROKE })
          .onChange((v: string) => { Store.set('proxy_url', v); })
      }
      Blank().height(20)
    }
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: this.mode.length > 0 ? this.mode.replace('option_', '') : '设置' })
        PullRefresh({ onRefresh: (): Promise<void> => { this.reload(); return Promise.resolve(); } }) {
          Scroll() {
          Column({ space: 14 }) {
            if (this.mode.length === 0) {
              this.appearance()
              this.connection()
              this.installation()
              this.more()
            } else {
              this.optionPage()
            }
            Blank().height(20)
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}

function DownloaderClear(): void {
  Store.set(Keys.DOWNLOADS, '[]');
}
