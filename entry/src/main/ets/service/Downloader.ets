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

  static build(original: string, mirrorId: string): string {
    const mirror = Mirrors.find(mirrorId);
    const template = mirror.template;
    if (template === '{url}') {
      return original;
    }
    return template.replace('{url}', original);
  }

  static probeUrl(): string {
    return 'https://raw.githubusercontent.com/octocat/Hello-World/master/README';
  }
}

/** 多镜像下载：优先用户选择，失败自动回退直连与其他镜像 */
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

  static async download(url: string, name: string, repoName: string, tag: string,
    onProgress: (progress: number, status: string) => void): Promise<string> {
    const id = `${Date.now()}`;
    const task: DownloadTask = { id: id, name: name, url: url, repoName: repoName, tag: tag,
      progress: 0, status: 'downloading' };
    const tasks = Downloader.tasks();
    tasks.unshift(task);
    Downloader.saveTasks(tasks);

    const preferred = Store.get(Keys.MIRROR, 'direct');
    const candidates: string[] = [Mirrors.build(url, preferred)];
    if (preferred !== 'direct') {
      candidates.push(url);
      candidates.push(Mirrors.build(url, 'ghproxy'));
    }
    let lastError: string = '';
    for (let i = 0; i < candidates.length; i++) {
      try {
        const path = await Downloader.fetchToFile(candidates[i], name, id, onProgress);
        Downloader.update(id, { progress: 100, status: 'done', path: path });
        onProgress(100, 'done');
        return path;
      } catch (err) {
        lastError = JSON.stringify(err);
        console.warn(`download attempt ${i} failed: ${lastError}`);
      }
    }
    Downloader.update(id, { status: 'failed' });
    onProgress(0, 'failed');
    throw new Error(lastError.length > 0 ? lastError : '下载失败');
  }

  private static async fetchToFile(url: string, name: string, id: string,
    onProgress: (progress: number, status: string) => void): Promise<string> {
    const request = http.createHttp();
    Downloader.requests.set(id, request);
    try {
      const response = await request.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 15000,
        readTimeout: 60000,
        header: { 'User-Agent': 'KomiStore-Harmony/1.0' }
      });
      if (response.responseCode !== 200) {
        throw new Error(`HTTP ${response.responseCode}`);
      }
      onProgress(50, 'downloading');
      const ctx = Downloader.context;
      if (ctx === undefined) {
        throw new Error('no context');
      }
      const dir = `${ctx.cacheDir}/downloads`;
      try {
        fileIo.mkdirSync(dir, true);
      } catch (e) {
        // 目录已存在
      }
      const safeName = name.replace(/[^\w.\-]/g, '_');
      const path = `${dir}/${id}_${safeName}`;
      const file = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        if (response.result instanceof ArrayBuffer) {
          fileIo.writeSync(file.fd, response.result);
        } else {
          throw new Error('unexpected response');
        }
      } finally {
        fileIo.closeSync(file);
      }
      onProgress(100, 'downloading');
      return path;
    } finally {
      Downloader.requests.delete(id);
      request.destroy();
    }
  }

  static cancel(id: string): void {
    const request = Downloader.requests.get(id);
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
