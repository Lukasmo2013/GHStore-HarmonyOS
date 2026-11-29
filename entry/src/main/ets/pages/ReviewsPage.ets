import { promptAction } from '@kit.ArkUI';
import { Review } from '../model/Models';
import { Glass, Palette, Space } from '../common/Theme';
import { Nav } from '../common/Router';
import * as Api from '../service/Api';
import { Store } from '../service/Store';
import { GlassBackdrop, GlassCard, GlassButton, GlassTopBar, EmptyState } from '../components/GlassUI';
import { PullRefresh } from '../components/PullRefresh';

/** 评价：列表、撰写、举报与审核入口 */
@Component
export struct ReviewsPage {
  @State param: string = '';
  @State reviews: Review[] = [];
  @State showWrite: boolean = false;
  @State rating: number = 5;
  @State title: string = '';
  @State body: string = '';
  @State moderation: boolean = false;

  aboutToAppear(): void {
    this.param = Nav.current().param;
    this.load();
  }

  async load(): Promise<void> {
    this.reviews = await Api.repoReviews(this.param.split('/')[0], this.param.split('/')[1] ?? '');
    const local: string = Store.get(`reviews_${this.param}`, '[]');
    try {
      const extra = JSON.parse(local) as Review[];
      this.reviews = extra.concat(this.reviews);
    } catch (err) {
      // 忽略本地缓存解析错误
    }
  }

  submit(): void {
    if (this.body.trim().length === 0) {
      promptAction.showToast({ message: '请先填写评价内容', duration: 1500 });
      return;
    }
    const review: Review = {
      id: `${Date.now()}`, author: '我', rating: this.rating, title: this.title,
      body: this.body, created_at: new Date().toISOString(), status: 'published'
    };
    const key = `reviews_${this.param}`;
    let list: Review[] = [];
    try {
      list = JSON.parse(Store.get(key, '[]')) as Review[];
    } catch (err) {
      list = [];
    }
    list.unshift(review);
    Store.set(key, JSON.stringify(list));
    this.reviews = list.concat(this.reviews);
    this.showWrite = false;
    this.body = '';
    this.title = '';
    promptAction.showToast({ message: '评价已提交', duration: 1500 });
  }

  build() {
    Stack() {
      GlassBackdrop()
      Column() {
        GlassTopBar({ title: '用户评价', subtitle: this.param, rightIcon: '✎', onRight: () => {
          this.showWrite = true;
        } })
        PullRefresh({ onRefresh: (): Promise<void> => this.load() }) {
          Scroll() {
          Column({ space: 12 }) {
            if (this.reviews.length === 0) {
              EmptyState({ message: '还没有评价，来做第一个吧', onRetry: () => this.load() })
            } else {
              ForEach(this.reviews, (review: Review) => {
                GlassCard({ paddingValue: 14 }) {
                  Column({ space: 6 }) {
                    Row() {
                      Text(review.author ?? '匿名').fontSize(13).fontWeight(FontWeight.Medium)
                        .fontColor(Palette.TEXT).layoutWeight(1)
                      Text(`${'★'.repeat(review.rating ?? 5)}${'☆'.repeat(5 - (review.rating ?? 5))}`)
                        .fontSize(12).fontColor(Palette.AMBER)
                    }.width('100%')
                    Text(review.title ?? '').fontSize(14).fontColor(Palette.TEXT)
                    Text(review.body ?? '').fontSize(12).fontColor(Palette.TEXT_SUB).lineHeight(18)
                    Row() {
                      Text((review.created_at ?? '').slice(0, 10)).fontSize(11).fontColor(Palette.TEXT_HINT)
                      Blank()
                      Text('举报').fontSize(11).fontColor(Palette.ROSE)
                        .onClick(() => promptAction.showToast({ message: '已提交举报', duration: 1200 }))
                      Text('审核').fontSize(11).fontColor(Palette.PRIMARY)
                        .onClick(() => { this.moderation = !this.moderation; })
                    }.width('100%')
                    if (this.moderation) {
                      Row({ space: 8 }) {
                        GlassButton({ label: '通过', small: true, onTap: () => {
                          promptAction.showToast({ message: '已通过', duration: 1200 });
                          this.moderation = false;
                        } })
                        GlassButton({ label: '隐藏', small: true, onTap: () => {
                          promptAction.showToast({ message: '已隐藏', duration: 1200 });
                          this.moderation = false;
                        } })
                      }
                    }
                  }
                }
              }, (review: Review): string => review.id ?? '')
            }
            Blank().height(20)
          }.width('100%').padding({ left: Space.PAGE, right: Space.PAGE, top: 6 })
          }.width('100%').height('100%')
        }

        if (this.showWrite) {
          Stack() {
            Column().width('100%').height('100%').backgroundColor('#550E1626')
              .hitTestBehavior(HitTestMode.Block).onClick(() => { this.showWrite = false; })
            GlassCard({ paddingValue: 18, widthValue: '88%', hitMode: HitTestMode.Block }) {
              Column({ space: 10 }) {
                Text('撰写评价').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Palette.TEXT)
                Row({ space: 6 }) {
                  ForEach([1, 2, 3, 4, 5], (n: number) => {
                    Text(n <= this.rating ? '★' : '☆').fontSize(24)
                      .fontColor(n <= this.rating ? Palette.AMBER : Palette.TEXT_HINT)
                      .onClick(() => { this.rating = n; })
                  }, (n: number): string => `${n}`)
                }
                TextInput({ placeholder: '一句话总结', text: this.title })
                  .height(40).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
                  .borderRadius(12).border({ width: 1, color: Glass.STROKE })
                  .onChange((v: string) => { this.title = v; })
                TextArea({ placeholder: '说说你的使用体验…', text: this.body })
                  .height(100).fontSize(13).backgroundColor(Glass.SURFACE_STRONG)
                  .borderRadius(12).border({ width: 1, color: Glass.STROKE })
                  .onChange((v: string) => { this.body = v; })
                Row({ space: 10 }) {
                  GlassButton({ label: '取消', onTap: () => { this.showWrite = false; } })
                  GlassButton({ label: '发布', primary: true, onTap: () => this.submit() })
                }
              }.width('100%')
            }
          }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
        }
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
