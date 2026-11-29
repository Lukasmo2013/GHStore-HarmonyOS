/**
 * 通用下拉刷新容器
 * 用法：PullRefresh({ onRefresh: () => this.load() }) { Scroll() { ... } }
 * 由 Refresh 内置手势驱动，业务侧只需返回一个 Promise，完成后自动收起指示器。
 */
@Component
export struct PullRefresh {
  @State refreshing: boolean = false;
  /** 业务刷新逻辑：结束时 resolve，失败也需 resolve/reject（内部统一收起） */
  onRefresh: () => Promise<void> = (): Promise<void> => Promise.resolve();
  private startedAt: number = 0;

  @BuilderParam content: () => void = this.emptyScroll;

  @Builder
  emptyScroll() {
    Scroll() {
      Column() {}
    }
  }

  build() {
    Refresh({ refreshing: $$this.refreshing }) {
      this.content()
    }
    .width('100%')
    .layoutWeight(1)
    .onRefreshing(() => {
      this.startedAt = Date.now();
      this.onRefresh()
        .then((): void => this.finish())
        .catch((): void => this.finish());
    })
  }

  /** 指示器至少展示 500ms，避免静态页刷新时一闪而过 */
  finish(): void {
    const rest: number = 500 - (Date.now() - this.startedAt);
    if (rest > 0) {
      setTimeout((): void => {
        this.refreshing = false;
      }, rest);
    } else {
      this.refreshing = false;
    }
  }
}
