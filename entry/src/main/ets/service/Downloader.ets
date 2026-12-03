import { http } from '@kit.NetworkKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { Store, Keys } from './Store';
import { AppContext } from '../common/AppContext';
import { DownloadTask } from '../model/Models';

export interface MirrorDef {
  id: string;
  name: string;
  template: string;
}

/** 内置下载镜像，与原项目 BundledMirrors 保持一致 */
export class Mirrors {
  static readonly ALL: MirrorDef[] = [
    { id: 'direct', name: 'GitHub 直连', template: '{url}' },
    { id: 'jsdelivr', name: 'jsDelivr', template: 'https://fastly.jsdelivr.net/gh/{owner}/{repo}@{tag}/{path}' },
    { id: 'ghfast', name: 'GhFast', template: 'https://ghfast.top/{url}' },
    { id: 'ghproxy', name: 'GhProxy', template: 'https://gh-proxy.com/{url}' },
    { id: 'moeyy', name: 'Moeyy', template: 'https://github.moeyy.xyz/{url}' },
    { id: 'ghps', name: 'GhPs', template: 'https://ghps.cc/{url}' },
    { id: '99988866', name: '99988866', template: 'https://gh.api.99988866.xyz/{url}' }
  ];

  static find(id: string): MirrorDef {
    const found = Mirrors.ALL.find((m: MirrorDef): boolean => m.id === id);
    return found ?? Mirrors.ALL[0];
  }

  /** 解析 GitHub Release 资源链接，供 jsDelivr 等按路径拼接的镜像使用 */
  static build(original: string, mirrorId: string): string {
    const template: string = Mirrors.find(mirrorId).template;
    if (template === '{url}') {
      return original;
    }
    let result: string = template;
    if (result.indexOf('{url}') >= 0) {
      result = result.replace('{url}', original);
    }
    if (result.indexOf('{owner}') >= 0 || result.indexOf('{path}') >= 0) {
      const matched: RegExpExecArray | null =
        /^https?:\/\/github\.com\/([^/]+)\/([^/]+)\/releases\/download\/([^/]+)\/(.+)$/.exec(original);
      if (matched === null) {
        return original;
      }
      result = result.replace('{owner}', matched[1])
        .replace('{repo}', matched[2])
        .replace('{tag}', matched[3])
        .replace('{path}', matched[4]);
    }
    // 占位符未全部替换时绝不发出非法 URL，直接回退直连
    if (/\{(url|owner|repo|tag|path)\}/.test(result)) {
      return original;
    }
    return result;
  }

  static probeUrl(): string {
    return 'https://raw.githubusercontent.com/octocat/Hello-World/master/README';
  }
}

/** 流式多镜像下载：避免大文件一次性进内存，失败自动切换下一个镜像 */
export class Downloader {
  private static requests: Map<string, http.HttpRequest> = new Map<string, http.HttpRequest>();
  private static context: common.UIAbilityContext | undefined = undefined;

  static init(context: common.UIAbilityContext): void {
    Downloader.context = context;
  }

  static tasks(): DownloadTask[] {
    try {
      const parsed = JSON.parse(Store.get(Keys.DOWNLOADS, '[]')) as DownloadTask[];
      return Array.isArray(parsed) ? parsed : [];
    } catch (err) {
      return [];
    }
  }

  static saveTasks(tasks: DownloadTask[]): void {
    Store.set(Keys.DOWNLOADS, JSON.stringify(tasks));
  }

  static update(id: string, patch: DownloadTask): void {
    const tasks = Downloader.tasks();
    for (let i = 0; i < tasks.length; i++) {
      if (tasks[i].id === id) {
        const old = tasks[i];
        tasks[i] = {
          id: patch.id ?? old.id, name: patch.name ?? old.name, url: patch.url ?? old.url,
          repoName: patch.repoName ?? old.repoName, tag: patch.tag ?? old.tag,
          progress: patch.progress ?? old.progress, status: patch.status ?? old.status,
          path: patch.path ?? old.path
        };
        break;
      }
    }
    Downloader.saveTasks(tasks);
  }

  static errorText(err: Object): string {
    if (err instanceof Error) {
      return err.message.length > 0 ? err.message : String(err);
    }
    try {
      return JSON.stringify(err);
    } catch (e) {
      return String(err);
    }
  }

  static async download(url: string, name: string, repoName: string, tag: string,
    onProgress: (progress: number, status: string) => void): Promise<string> {
    const id: string = `${Date.now()}_${Math.floor(Math.random() * 1000)}`;
    const task: DownloadTask = {
      id: id, name: name, url: url, repoName: repoName, tag: tag,
      progress: 0, status: 'downloading'
    };
    const tasks = Downloader.tasks();
    tasks.unshift(task);
    Downloader.saveTasks(tasks);

    // 用户选择的镜像优先，随后直连，再依次尝试常用加速镜像
    const preferred: string = Store.get(Keys.MIRROR, 'direct');
    const candidates: string[] = [];
    const add = (value: string): void => {
      if (value.length > 0 && candidates.indexOf(value) < 0) {
        candidates.push(value);
      }
    };
    if (preferred !== 'direct') {
      add(Mirrors.build(url, preferred));
    }
    add(url);
    const fallbacks: string[] = ['ghproxy', 'ghfast', 'moeyy', 'ghps', '99988866'];
    for (let i = 0; i < fallbacks.length; i++) {
      add(Mirrors.build(url, fallbacks[i]));
    }

    let lastError: string = '';
    for (let i = 0; i < candidates.length; i++) {
      try {
        const path: string = await Downloader.fetchToFile(candidates[i], name, id, onProgress);
        Downloader.update(id, { progress: 100, status: 'done', path: path });
        onProgress(100, 'done');
        return path;
      } catch (err) {
        lastError = Downloader.errorText(err as Object);
        console.warn(`download attempt ${i} failed: ${lastError}`);
        onProgress(0, 'downloading');
      }
    }
    Downloader.update(id, { progress: 0, status: 'failed' });
    onProgress(0, 'failed');
    throw new Error(lastError.length > 0 ? lastError : '下载失败，请检查网络或切换镜像');
  }

  private static async fetchToFile(url: string, name: string, id: string,
    onProgress: (progress: number, status: string) => void): Promise<string> {
    const ctx: common.UIAbilityContext | undefined = AppContext.get() ?? Downloader.context;
    if (ctx === undefined) {
      throw new Error('应用上下文未初始化，请重新打开应用');
    }
    const dir: string = `${ctx.cacheDir}/downloads`;
    try {
      fileIo.mkdirSync(dir, true);
    } catch (e) {
      // 目录已存在
    }
    const safeName: string = name.replace(/[^\w.\-]/g, '_').slice(0, 100);
    const path: string = `${dir}/${id}_${safeName}`;

    const request: http.HttpRequest = http.createHttp();
    Downloader.requests.set(id, request);
    let fd: number = -1;
    let received: number = 0;
    let total: number = 0;
    let lastPercent: number = 0;
    let streamError: string = '';

    const report = (percent: number): void => {
      if (percent <= lastPercent) {
        return;
      }
      lastPercent = percent;
      onProgress(percent, 'downloading');
      Downloader.update(id, { progress: percent, status: 'downloading' });
    };

    let resolveEnd: () => void = () => {};
    const ended: Promise<void> = new Promise<void>((resolve: () => void): void => {
      resolveEnd = resolve;
    });

    try {
      fd = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC).fd;

      request.on('headersReceive', (header: Object): void => {
        const map = header as Record<string, Object>;
        const value: Object | undefined = map['content-length'] ?? map['Content-Length'];
        if (typeof value === 'string' || typeof value === 'number') {
          const parsed: number = Number(value);
          if (Number.isFinite(parsed) && parsed > 0) {
            total = parsed;
          }
        }
      });

      request.on('dataReceive', (chunk: ArrayBuffer): void => {
        if (chunk.byteLength === 0) {
          return;
        }
        try {
          fileIo.writeSync(fd, chunk);
          received += chunk.byteLength;
        } catch (e) {
          streamError = Downloader.errorText(e as Object);
        }
        const percent: number = total > 0
          ? Math.min(99, Math.floor(received * 100 / total))
          : Math.min(90, Math.floor(received / (1024 * 1024) * 10));
        report(percent);
      });

      request.on('dataReceiveProgress', (info: http.DataReceiveProgressInfo): void => {
        if (info.totalSize > 0) {
          total = info.totalSize;
        }
        const percent: number = info.totalSize > 0
          ? Math.min(99, Math.floor(info.receiveSize * 100 / info.totalSize))
          : Math.min(90, Math.floor(info.receiveSize / (1024 * 1024) * 10));
        report(percent);
      });

      request.on('dataEnd', (): void => {
        resolveEnd();
      });

      const code: number = await request.requestInStream(url, {
        method: http.RequestMethod.GET,
        header: {
          'User-Agent': 'GHStore-Harmony/2.3',
          'Accept': 'application/octet-stream, */*',
          'Accept-Encoding': 'identity'
        },
        connectTimeout: 20000,
        readTimeout: 180000,
        usingCache: false
      });
      if (code !== 200 && code !== 206) {
        throw new Error(`HTTP ${code}`);
      }
      await ended;
      if (streamError.length > 0) {
        throw new Error(streamError);
      }
      if (received === 0) {
        throw new Error('服务器未返回任何数据');
      }
      fileIo.closeSync(fd);
      fd = -1;
      return path;
    } catch (err) {
      if (fd >= 0) {
        try {
          fileIo.closeSync(fd);
        } catch (e) {
          // 已关闭
        }
      }
      try {
        fileIo.unlinkSync(path);
      } catch (e) {
        // 文件不存在
      }
      throw new Error(Downloader.errorText(err as Object));
    } finally {
      Downloader.requests.delete(id);
      request.destroy();
    }
  }

  static cancel(id: string): void {
    const request: http.HttpRequest | undefined = Downloader.requests.get(id);
    if (request !== undefined) {
      request.destroy();
      Downloader.requests.delete(id);
    }
    Downloader.update(id, { status: 'paused' });
  }

  static clearCompleted(): void {
    const tasks = Downloader.tasks().filter((t: DownloadTask): boolean => t.status !== 'done');
    Downloader.saveTasks(tasks);
  }

  static openInBrowser(url: string): void {
    AppContext.openUrl(url);
  }
}
