/** 轻量路由：单 Entry 页面 + 路由栈，所有业务页面均为全屏组件 */
export class Route {
  name: string;
  param: string;

  constructor(name: string, param: string = '') {
    this.name = name;
    this.param = param;
  }
}

export class Nav {
  private static stack: Route[] = [new Route('tabs')];

  static current(): Route {
    return Nav.stack[Nav.stack.length - 1];
  }

  static push(name: string, param: string = ''): void {
    Nav.stack.push(new Route(name, param));
    AppStorage.setOrCreate<Route>('nav_route', Nav.current());
  }

  static replace(name: string, param: string = ''): void {
    Nav.stack.pop();
    Nav.push(name, param);
  }

  static back(): boolean {
    if (Nav.stack.length <= 1) {
      return false;
    }
    Nav.stack.pop();
    AppStorage.setOrCreate<Route>('nav_route', Nav.current());
    return true;
  }

  static home(): void {
    Nav.stack = [new Route('tabs')];
    AppStorage.setOrCreate<Route>('nav_route', Nav.current());
  }

  static depth(): number {
    return Nav.stack.length;
  }
}
