import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';

/** 页面底层：光晕色球 + 雾面底，为所有玻璃卡片提供可透视背景 */
@Component
export struct GlassBackdrop {
  build() {
    Stack() {
      Column().width('100%').height('100%').backgroundColor(Palette.BG)
      Column()
        .width(320).height(320).borderRadius(160)
        .backgroundColor(Palette.TINT_BLUE).opacity(0.72).blur(90)
        .position({ x: -120, y: -90 })
      Column()
        .width(280).height(280).borderRadius(140)
        .backgroundColor(Palette.TINT_MINT).opacity(0.65).blur(85)
        .position({ x: '62%', y: 120 })
      Column()
        .width(300).height(300).borderRadius(150)
        .backgroundColor(Palette.TINT_LILAC).opacity(0.55).blur(95)
        .position({ x: -80, y: '58%' })
      Column()
        .width(240).height(240).borderRadius(120)
        .backgroundColor(Palette.TINT_PEACH).opacity(0.5).blur(90)
        .position({ x: '55%', y: '76%' })
    }
    .width('100%').height('100%')
  }
}

/** 液态玻璃卡片：半透明填充 + 背景模糊 + 高光描边 + 柔和投影 */
@Component
export struct GlassCard {
  @BuilderParam content: () => void = this.placeholder
  paddingValue: number = Space.CARD
  radiusValue: number = Glass.RADIUS_L
  effective: boolean = false
  widthValue: string = '100%'
  hitMode: HitTestMode = HitTestMode.Default
  outerPadLeft: number = 0
  outerPadRight: number = 0

  @Builder
  placeholder() {
    Column() {}
  }

  build() {
    Column() {
      this.content()
    }
    .padding({
      top: this.paddingValue, bottom: this.paddingValue,
      left: this.paddingValue + this.outerPadLeft,
      right: this.paddingValue + this.outerPadRight
    })
    .width(this.widthValue)
    .borderRadius(this.radiusValue)
    .backgroundColor(this.effective ? Glass.SURFACE_STRONG : Glass.SURFACE)
    .backgroundBlurStyle(Glass.BLUR)
    .border({ width: 1, color: Glass.STROKE })
    .shadow({ radius: 20, color: Glass.SHADOW, offsetY: 6 })
    .hitTestBehavior(this.hitMode)
  }
}

/** 玻璃质感按钮 */
@Component
export struct GlassButton {
  label: string = ''
  icon: string = ''
  primary: boolean = false
  small: boolean = false
  active: boolean = false
  onTap: () => void = () => {}

  build() {
    Button() {
      Row({ space: 6 }) {
        if (this.icon.length > 0) {
          Text(this.icon).fontSize(this.small ? 13 : 15)
        }
        Text(this.label)
          .fontSize(this.small ? 13 : 15)
          .fontWeight(FontWeight.Medium)
      }
    }
    .height(this.small ? 32 : 44)
    .padding({ left: this.small ? 12 : 18, right: this.small ? 12 : 18 })
    .borderRadius(this.small ? 16 : 22)
    .backgroundColor(this.primary ? Palette.PRIMARY : (this.active ? Palette.PRIMARY_SOFT : Glass.SURFACE_STRONG))
    .backgroundBlurStyle(BlurStyle.Thin)
    .border({ width: 1, color: this.primary ? Color.Transparent : Glass.STROKE })
    .fontColor(this.primary ? Color.White : (this.active ? Palette.PRIMARY_DARK : Palette.TEXT))
    .shadow({ radius: 10, color: Glass.SHADOW, offsetY: 3 })
    .onClick(() => this.onTap())
  }
}

/** 全局返回键：44×44 液态玻璃圆，所有页面共用同一套视觉与点击面积 */
@Component
export struct GlassBackButton {
  onTap: () => void = () => { Nav.back(); }

  build() {
    Stack() {
      Image($r('sys.media.ohos_ic_public_arrow_left'))
        .width(21).height(21)
        .fillColor(Palette.TEXT)
        .draggable(false)
        .hitTestBehavior(HitTestMode.None)
    }
    .width(44).height(44)
    .borderRadius(22)
    .backgroundColor(Glass.SURFACE_STRONG)
    .backgroundBlurStyle(Glass.BLUR)
    .border({ width: 1, color: Glass.STROKE })
    .shadow({ radius: 14, color: Glass.SHADOW, offsetY: 4 })
    .onClick(() => this.onTap())
  }
}

/** 全局图标动作键：与返回键同尺寸，左右对称 */
@Component
export struct GlassIconButton {
  icon: string = ''
  onTap: () => void = () => {}

  build() {
    Stack() {
      Text(this.icon).fontSize(18).fontColor(Palette.PRIMARY)
        .hitTestBehavior(HitTestMode.None)
    }
    .width(44).height(44)
    .borderRadius(22)
    .backgroundColor(Glass.SURFACE_STRONG)
    .backgroundBlurStyle(Glass.BLUR)
    .border({ width: 1, color: Glass.STROKE })
    .shadow({ radius: 14, color: Glass.SHADOW, offsetY: 4 })
    .onClick(() => this.onTap())
  }
}

/**
 * 二级页顶部导航：全局玻璃返回键 + 标题 + 图标动作
 * 自动避让状态栏（safe_top_vp）。showBack=false 时留出等宽占位，保证标题不抖动。
 */
@Component
export struct GlassTopBar {
  title: string = ''
  subtitle: string = ''
  rightIcon: string = ''
  showBack: boolean = true
  onRight: () => void = () => {}
  onBack: () => void = () => { Nav.back(); }
  @StorageProp('safe_top_vp') safeTop: number = 38;

  build() {
    Row({ space: 12 }) {
      if (this.showBack) {
        GlassBackButton({ onTap: () => this.onBack() })
      }

      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(19).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.subtitle.length > 0) {
          Text(this.subtitle).fontSize(11).fontColor(Palette.TEXT_SUB)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.rightIcon.length > 0) {
        GlassIconButton({ icon: this.rightIcon, onTap: () => this.onRight() })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: this.safeTop + 8, bottom: 12 })
  }
}

/** 一级页（底栏 Tab）页头：大标题 + 副标题 + 可选图标动作，与二级页共用安全区规则 */
@Component
export struct TabHeader {
  title: string = ''
  subtitle: string = ''
  rightIcon: string = ''
  onRight: () => void = () => {}
  rightIcon2: string = ''
  onRight2: () => void = () => {}
  @StorageProp('safe_top_vp') safeTop: number = 38;

  build() {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text(this.title).fontSize(26).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
        if (this.subtitle.length > 0) {
          Text(this.subtitle).fontSize(11).fontColor(Palette.TEXT_SUB)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.rightIcon.length > 0) {
        GlassIconButton({ icon: this.rightIcon, onTap: () => this.onRight() })
      }
      if (this.rightIcon2.length > 0) {
        GlassIconButton({ icon: this.rightIcon2, onTap: () => this.onRight2() })
      }
    }
    .width('100%')
    .padding({ left: Space.PAGE, right: Space.PAGE, top: this.safeTop + 8, bottom: 12 })
  }
}

/** 分区标题 */
@Component
export struct SectionTitle {
  text: string = ''
  action: string = ''
  onAction: () => void = () => {}

  build() {
    Row() {
      Text(this.text).fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
      Blank()
      if (this.action.length > 0) {
        Text(this.action).fontSize(13).fontColor(Palette.PRIMARY).onClick(() => this.onAction())
      }
    }
    .width('100%')
    .margin({ top: 12, bottom: 10 })
  }
}

/** 小胶囊标签 */
@Component
export struct Pill {
  text: string = ''
  tone: number = 0

  build() {
    Text(this.text)
      .fontSize(11)
      .fontColor(this.tone === 1 ? Palette.TEAL : (this.tone === 2 ? Palette.AMBER : Palette.PRIMARY))
      .backgroundColor(this.tone === 1 ? '#E4F7F0' : (this.tone === 2 ? '#FFF1DF' : Palette.PRIMARY_SOFT))
      .padding({ left: 9, right: 9, top: 4, bottom: 4 })
      .borderRadius(10)
  }
}

/** 空状态占位 */
@Component
export struct EmptyState {
  message: string = '暂无内容'
  onRetry: () => void = () => {}

  build() {
    Column({ space: 12 }) {
      Text('◇').fontSize(36).fontColor(Palette.TEXT_HINT)
      Text(this.message).fontSize(13).fontColor(Palette.TEXT_SUB)
      GlassButton({ label: '重试', small: true, onTap: () => this.onRetry() })
    }
    .width('100%').padding(36).alignItems(HorizontalAlign.Center)
  }
}
