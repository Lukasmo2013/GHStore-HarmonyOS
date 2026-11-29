import { Glass, Palette, Motion } from '../common/Theme';
import { Store, Keys } from '../service/Store';

/**
 * 底部导航 · 鸿蒙 7 液态玻璃胶囊
 * 悬浮圆角长条 + 背景模糊 + 高光描边 + 柔和投影，选中项为淡蓝药丸。
 */
@Component
export struct BottomBar {
  @Link selected: number;
  @State updates: number = 0;
  @State notices: number = 0;
  @StorageProp('safe_bottom_vp') safeBottom: number = 0;

  aboutToAppear(): void {
    this.refresh();
  }

  refresh(): void {
    const tasks = Store.getList(Keys.DOWNLOADS);
    this.updates = tasks.length;
    const dismissed = Store.getList(Keys.DISMISSED);
    this.notices = dismissed.length > 0 ? 0 : 1;
  }

  @Builder
  item(index: number, symbol: string, label: string) {
    Stack() {
      // 选中态：淡蓝胶囊，随切换柔和过渡
      Column()
        .width(50)
        .height(44)
        .borderRadius(22)
        .backgroundColor('#DBE7FF')
        .border({ width: 1, color: '#B3FFFFFF' })
        .opacity(this.selected === index ? 1 : 0)
        .animation({ duration: Motion.FAST, curve: Curve.EaseOut })

      Column({ space: 2 }) {
        Stack() {
          Text(symbol)
            .fontSize(20)
            .fontColor(this.selected === index ? Palette.PRIMARY : Palette.TEXT_HINT)
            .fontWeight(this.selected === index ? FontWeight.Bold : FontWeight.Normal)
          if ((index === 3 && this.updates > 0) || (index === 4 && this.notices > 0)) {
            Circle({ width: 6, height: 6 })
              .fill(Palette.ROSE)
              .margin({ left: 17, top: -7 })
          }
        }

        Text(label)
          .fontSize(10)
          .fontColor(this.selected === index ? Palette.PRIMARY : Palette.TEXT_HINT)
          .fontWeight(this.selected === index ? FontWeight.Medium : FontWeight.Normal)
      }
    }
    .layoutWeight(1)
    .height(54)
    .onClick(() => {
      this.selected = index;
      this.refresh();
    })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 胶囊后方的柔蓝光晕，让玻璃有可折射的底色
      Row()
        .width('54%')
        .height(40)
        .borderRadius(20)
        .backgroundColor(Glass.BAR_GLOW)
        .blur(30)
        .opacity(0.32)

      Row() {
        this.item(0, '◈', '探索')
        this.item(1, '▤', '排行')
        this.item(2, '⌕', '搜索')
        this.item(3, '▣', '应用')
        this.item(4, '◉', '我的')
      }
      .height(62)
      .width('100%')
      .padding({ left: 5, right: 5 })
      .borderRadius(31)
      .backgroundColor(Glass.BAR_FILL)
      .backgroundBlurStyle(BlurStyle.Thick)
      .border({ width: 1, color: Glass.BAR_STROKE })
      .shadow({ radius: 26, color: Glass.BAR_SHADOW, offsetY: 8 })

      // 顶部高光：液态玻璃的湿润反光
      Column()
        .width('80%')
        .height(1)
        .borderRadius(0.5)
        .linearGradient({
          angle: 90,
          colors: [['#00FFFFFF', 0.0], ['#CCFFFFFF', 0.5], ['#00FFFFFF', 1.0]]
        })
        .offset({ y: -29 })
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 6, bottom: 14 + this.safeBottom })
  }
}
