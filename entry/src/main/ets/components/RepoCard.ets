import { Repo } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Store, Keys } from '../service/Store';
import { Pill } from './GlassUI';

function compactNumber(value: number): string {
  if (value >= 1000000) {
    return `${(value / 1000000).toFixed(1)}M`;
  }
  if (value >= 1000) {
    return `${(value / 1000).toFixed(1)}k`;
  }
  return `${value}`;
}

/** 仓库卡片：排名、平台、星标、语言、收藏状态与长按菜单入口 */
@Component
export struct RepoCard {
  repo: Repo = {};
  index: number = 0;
  showRank: boolean = false;
  onOpen: (repo: Repo) => void = () => {};
  onLongPress: (repo: Repo) => void = () => {};
  onFavourite: (repo: Repo) => void = () => {};

  @State favourite: boolean = false;

  aboutToAppear(): void {
    this.favourite = Store.has(Keys.FAVOURITES, this.repo.name ?? '');
  }

  /** 鸿蒙项目显示生态分类，其他来源显示平台名 */
  badgeText(): string {
    if (this.repo.source !== 'harmony') {
      return this.repo.source ?? '';
    }
    const kind = this.repo.kind ?? 'app';
    if (kind === 'system') {
      return '系统';
    }
    if (kind === 'tool') {
      return '工具';
    }
    if (kind === 'doc') {
      return '文档';
    }
    return '应用';
  }

  build() {
    Row({ space: 12 }) {
      if (this.showRank) {
        Text(`${this.index + 1}`)
          .fontSize(15).fontWeight(FontWeight.Bold)
          .fontColor(this.index < 3 ? Palette.AMBER : Palette.TEXT_HINT)
          .width(24).textAlign(TextAlign.Center)
      }
      if ((this.repo.avatar_url ?? '').length > 0) {
        Image(this.repo.avatar_url)
          .width(46).height(46).borderRadius(15)
          .backgroundColor(Palette.PRIMARY_SOFT)
          .alt(' ')
      } else {
        Column() {
          Text((this.repo.owner ?? '?').substring(0, 1).toUpperCase())
            .fontSize(18).fontWeight(FontWeight.Bold).fontColor(Palette.PRIMARY)
        }
        .width(46).height(46).borderRadius(15).backgroundColor(Palette.PRIMARY_SOFT)
        .justifyContent(FlexAlign.Center)
      }

      Column({ space: 5 }) {
        Row({ space: 6 }) {
          Text(this.repo.name ?? '')
            .fontSize(15).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (this.repo.source !== 'github' && (this.repo.source ?? '').length > 0) {
            Pill({ text: this.badgeText(), tone: 2 })
          }
        }
        .width('100%')

        Text(this.repo.description ?? '')
          .fontSize(12).fontColor(Palette.TEXT_SUB)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Row({ space: 8 }) {
          Text(`★ ${compactNumber(this.repo.stars ?? 0)}`).fontSize(11).fontColor(Palette.TEXT_SUB)
          if ((this.repo.language ?? '').length > 0) {
            Text(`● ${this.repo.language}`).fontSize(11).fontColor(Palette.TEAL)
          }
          if ((this.repo.license ?? '').length > 0) {
            Text(this.repo.license ?? '').fontSize(11).fontColor(Palette.TEXT_HINT)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Column({ space: 6 }) {
        Text(this.favourite ? '♥' : '♡')
          .fontSize(19).fontColor(this.favourite ? Palette.ROSE : Palette.TEXT_HINT)
          .onClick(() => {
            this.favourite = Store.toggle(Keys.FAVOURITES, this.repo.name ?? '');
            this.onFavourite(this.repo);
          })
        Text('›').fontSize(20).fontColor(Palette.TEXT_HINT)
      }
    }
    .width('100%')
    .padding(Space.CARD)
    .borderRadius(Glass.RADIUS_L)
    .backgroundColor(Glass.SURFACE)
    .backgroundBlurStyle(BlurStyle.Thin)
    .border({ width: 1, color: Glass.STROKE })
    .shadow({ radius: 14, color: Glass.SHADOW, offsetY: 4 })
    .onClick(() => this.onOpen(this.repo))
    .gesture(LongPressGesture().onAction(() => { this.onLongPress(this.repo); }))
  }
}
