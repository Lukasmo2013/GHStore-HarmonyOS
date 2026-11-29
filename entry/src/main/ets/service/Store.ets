import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

/** 轻量本地持久化：偏好设置 + 收藏 / 星标 / 历史 / 下载队列 */
export class Store {
  private static pref: preferences.Preferences | undefined = undefined;
  private static cache: Map<string, string> = new Map<string, string>();

  static async init(context: common.UIAbilityContext): Promise<void> {
    try {
      Store.pref = await preferences.getPreferences(context, 'komi_store_harmony');
      const keys: string[] = [
        'favourites', 'starred_repos', 'seen_repos', 'hidden_repos', 'skipped_updates',
        'search_history', 'download_tasks', 'library_apps', 'app_theme', 'app_language',
        'mirror_preferred_id', 'include_pre_releases', 'auto_update_enabled', 'hide_seen_enabled',
        'token', 'custom_forge_hosts', 'announcements_dismissed', 'app_accent',
        'installer_type', 'translation_provider', 'proxy_url', 'translation_language',
        'login_name'
      ];
      for (let i = 0; i < keys.length; i++) {
        const value: string = await Store.pref.get(keys[i], '') as string;
        if (value.length > 0) {
          Store.cache.set(keys[i], value);
        }
      }
    } catch (err) {
      console.warn(`Store init failed: ${JSON.stringify(err)}`);
    }
  }

  static get(key: string, fallback: string = ''): string {
    return Store.cache.get(key) ?? fallback;
  }

  static set(key: string, value: string): void {
    Store.cache.set(key, value);
    if (Store.pref !== undefined) {
      Store.pref.put(key, value).then().catch(() => {});
      Store.pref.flush().then().catch(() => {});
    }
  }

  static getList(key: string): string[] {
    const raw = Store.get(key, '[]');
    try {
      const parsed = JSON.parse(raw) as string[];
      return Array.isArray(parsed) ? parsed : [];
    } catch (err) {
      return [];
    }
  }

  static setList(key: string, values: string[]): void {
    Store.set(key, JSON.stringify(values));
  }

  static has(key: string, value: string): boolean {
    return Store.getList(key).indexOf(value) >= 0;
  }

  static toggle(key: string, value: string): boolean {
    const list = Store.getList(key);
    const index = list.indexOf(value);
    if (index >= 0) {
      list.splice(index, 1);
      Store.setList(key, list);
      return false;
    }
    list.push(value);
    Store.setList(key, list);
    return true;
  }

  static getBool(key: string, fallback: boolean): boolean {
    const raw = Store.get(key);
    return raw.length === 0 ? fallback : raw === 'true';
  }

  static setBool(key: string, value: boolean): void {
    Store.set(key, value ? 'true' : 'false');
  }

  static rememberSearch(query: string): void {
    if (query.trim().length === 0) {
      return;
    }
    const list = Store.getList('search_history').filter((v: string): boolean => v !== query);
    list.unshift(query);
    Store.setList('search_history', list.slice(0, 20));
  }
}

export class Keys {
  static readonly FAVOURITES: string = 'favourites';
  static readonly STARRED: string = 'starred_repos';
  static readonly SEEN: string = 'seen_repos';
  static readonly HIDDEN: string = 'hidden_repos';
  static readonly SKIPPED: string = 'skipped_updates';
  static readonly HISTORY: string = 'search_history';
  static readonly DOWNLOADS: string = 'download_tasks';
  static readonly LIBRARY: string = 'library_apps';
  static readonly THEME: string = 'app_theme';
  static readonly LANGUAGE: string = 'app_language';
  static readonly MIRROR: string = 'mirror_preferred_id';
  static readonly INCLUDE_PRE: string = 'include_pre_releases';
  static readonly AUTO_UPDATE: string = 'auto_update_enabled';
  static readonly HIDE_SEEN: string = 'hide_seen_enabled';
  static readonly TOKEN: string = 'token';
  static readonly HOSTS: string = 'custom_forge_hosts';
  static readonly DISMISSED: string = 'announcements_dismissed';
}
