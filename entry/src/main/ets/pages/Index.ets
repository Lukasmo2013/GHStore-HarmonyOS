import { Route, Nav } from '../common/Router';
import { Glass, Palette } from '../common/Theme';
import { Store } from '../service/Store';
import { Downloader } from '../service/Downloader';
import { AppContext } from '../common/AppContext';
import { BottomBar } from '../components/BottomBar';
import { ExplorePage } from './ExplorePage';
import { FeedPage } from './FeedPage';
import { SearchPage } from './SearchPage';
import { DetailsPage } from './DetailsPage';
import { AppsPage } from './AppsPage';
import { ProfilePage } from './ProfilePage';
import { MyReposPage } from './MyReposPage';
import { SettingsPage } from './SettingsPage';
import { CollectionPage } from './CollectionPage';
import { RepoPagesPage } from './RepoPagesPage';
import { DevProfilePage } from './DevProfilePage';
import { ReviewsPage } from './ReviewsPage';
import { AuthPage } from './AuthPage';
import { MarkdownPage } from './MarkdownPage';
import { AnnouncementsPage } from './AnnouncementsPage';
import { AboutPage } from './AboutPage';

/** 应用根组件：底部导航 + 全屏详情页路由 */
@Entry
@Component
struct Index {
  @StorageLink('nav_route') route: Route = new Route('tabs');
  @State tab: number = 0;
  /** 左边缘右滑返回：手势位移与触发标记 */
  @State swipeDx: number = 0;
  private swipeStartX: number = 999;
  private swipeFired: boolean = false;

  aboutToAppear(): void {
    AppStorage.setOrCreate<Route>('nav_route', new Route('tabs'));
    const ctx = AppContext.get();
    if (ctx !== undefined) {
      Store.init(ctx).then(() => {
        Downloader.init(ctx);
      });
      Downloader.init(ctx);
    }
  }

  onBackPress(): boolean {
    if (Nav.depth() > 1) {
      Nav.back();
      return true;
    }
    return false;
  }

  /** 底栏一级页面不参与右滑返回；搜索页作为二级页打开时参与 */
  isTabRoute(): boolean {
    return this.route.name === 'tabs';
  }

  @Builder
  tabContent() {
    Column() {
      Swiper() {
        ExplorePage()
        FeedPage()
        SearchPage()
        AppsPage()
        ProfilePage()
      }
      .index(this.tab)
      .loop(false)
      .indicator(false)
      .duration(300)
      .layoutWeight(1)
      .width('100%')
      .onChange((index: number) => {
        this.tab = index;
      })

      BottomBar({ selected: $tab })
    }
    .width('100%').height('100%')
  }

  build() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor(Palette.BG)

      if (this.route.name === 'tabs') {
        this.tabContent()
      } else if (this.route.name === 'tabs_search' || this.route.name === 'search') {
        // 搜索作为二级页：全屏 + 全局返回键，不再挂底栏
        SearchPage()
      } else if (this.route.name === 'profile') {
        ProfilePage()
      } else if (this.route.name === 'my_repos') {
        MyReposPage()
      } else if (this.route.name === 'details') {
        DetailsPage()
      } else if (this.route.name === 'settings') {
        SettingsPage()
      } else if (this.route.name === 'collection') {
        CollectionPage()
      } else if (this.route.name === 'repo_issues' || this.route.name === 'repo_pulls' ||
        this.route.name === 'repo_security') {
        RepoPagesPage()
      } else if (this.route.name === 'developer') {
        DevProfilePage()
      } else if (this.route.name === 'reviews') {
        ReviewsPage()
      } else if (this.route.name === 'auth') {
        AuthPage()
      } else if (this.route.name === 'markdown') {
        MarkdownPage()
      } else if (this.route.name === 'announcements') {
        AnnouncementsPage()
      } else if (this.route.name === 'about') {
        AboutPage()
      } else if (this.route.name.indexOf('option_') === 0) {
        SettingsPage({ mode: this.route.name })
      } else {
        DetailsPage()
      }

      // 左边缘右滑返回：跟手玻璃指示器
      if (!this.isTabRoute() && this.swipeDx > 0) {
        Stack({ alignContent: Alignment.Start }) {
          Stack() {
            Image($r('sys.media.ohos_ic_public_arrow_left'))
              .width(18).height(18)
              .fillColor(Palette.PRIMARY)
              .draggable(false)
          }
          .width(38).height(38)
          .borderRadius(19)
          .backgroundColor(Glass.SURFACE_STRONG)
          .backgroundBlurStyle(Glass.BLUR)
          .border({ width: 1, color: Glass.STROKE })
          .shadow({ radius: 12, color: Glass.SHADOW, offsetY: 3 })
          .opacity(Math.min(1, this.swipeDx / 90))
          .offset({ x: this.swipeDx - 46 })
        }
        .width('100%').height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
      }
    }
    .width('100%').height('100%')
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 10 })
        .onActionStart((event: GestureEvent) => {
          this.swipeStartX = event.fingerList.length > 0 ? event.fingerList[0].globalX : 999;
          this.swipeFired = false;
        })
        .onActionUpdate((event: GestureEvent) => {
          if (this.isTabRoute() || this.swipeFired) {
            return;
          }
          // 仅响应从左边缘起手、向右滑动的手势
          if (this.swipeStartX > 40 || event.offsetX <= 0) {
            return;
          }
          this.swipeDx = Math.min(96, event.offsetX);
          if (event.offsetX > 78) {
            this.swipeFired = true;
            this.swipeDx = 0;
            Nav.back();
          }
        })
        .onActionEnd(() => {
          this.swipeDx = 0;
        })
        .onActionCancel(() => {
          this.swipeDx = 0;
        })
    )
  }
}
