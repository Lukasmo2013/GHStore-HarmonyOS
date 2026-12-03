import { http } from '@kit.NetworkKit';
import { Repo, Release, Asset, User, Issue, Review, Announcement, Mirror, ExploreTopic } from '../model/Models';

const BACKEND: string = 'https://api.github-store.org/v1/';
const GITHUB: string = 'https://api.github.com/';
const RAW_DATA: string = 'https://raw.githubusercontent.com/komi-store/komi-store-backend-data/main/';

export class ApiConfig {
  static token: string = '';
  static customHosts: string[] = [];
  static preferredHost: string = 'github';
}

type JsonMap = Record<string, Object>;

interface SearchCacheEntry {
  at: number;
  items: Repo[];
}

/** 搜索缓存：同一条件 90 秒内复用结果，相同请求并发时只发一次 */
const SEARCH_TTL: number = 90 * 1000;
let searchCache: Map<string, SearchCacheEntry> = new Map<string, SearchCacheEntry>();
let searchInflight: Map<string, Promise<Repo[]>> = new Map<string, Promise<Repo[]>>();

function str(o: JsonMap, key: string): string {
  const v = o[key];
  return v === undefined || v === null ? '' : String(v);
}

function num(o: JsonMap, key: string): number {
  const v = o[key];
  if (typeof v === 'number') {
    return v;
  }
  const n = Number(v);
  return Number.isFinite(n) ? n : 0;
}

function bool(o: JsonMap, key: string): boolean {
  const v = o[key];
  return v === true || String(v) === 'true';
}

function mapOf(v: Object | undefined): JsonMap {
  if (v === undefined || v === null || typeof v !== 'object') {
    return {};
  }
  return v as JsonMap;
}

function listOf(v: Object | undefined): Object[] {
  if (v === undefined || v === null || !Array.isArray(v)) {
    return [];
  }
  return v as Object[];
}

function asMap(v: Object | undefined): JsonMap {
  return mapOf(v);
}

/** 通用 JSON 请求 */
export async function fetchJson(url: string, method: http.RequestMethod = http.RequestMethod.GET,
  body: string = ''): Promise<Object | null> {
  const request = http.createHttp();
  const headers: Record<string, string> = {
    'Accept': 'application/vnd.github+json, application/json',
    'User-Agent': 'KomiStore-Harmony/1.0',
    'X-GitHub-Api-Version': '2022-11-28'
  };
  if (ApiConfig.token.length > 0) {
    headers['Authorization'] = `Bearer ${ApiConfig.token}`;
    headers['X-GitHub-Token'] = ApiConfig.token;
  }
  if (body.length > 0) {
    headers['Content-Type'] = 'application/json';
  }
  const options: http.HttpRequestOptions = {
    method: method,
    header: headers,
    expectDataType: http.HttpDataType.STRING,
    connectTimeout: 12000,
    readTimeout: 15000,
    extraData: body
  };
  try {
    const response = await request.request(url, options);
    const code = response.responseCode;
    if (code >= 200 && code < 300) {
      const text = typeof response.result === 'string' ? response.result : String(response.result);
      if (text.length === 0) {
        return null;
      }
      return JSON.parse(text) as Object;
    }
    console.warn(`HTTP ${code} for ${url}`);
    return null;
  } catch (err) {
    console.warn(`HTTP failed ${url}: ${JSON.stringify(err)}`);
    return null;
  } finally {
    request.destroy();
  }
}

/** 规范化后端 / GitHub / Forgejo 仓库数据 */
export function toRepo(v: Object): Repo {
  const o = mapOf(v);
  const ownerObj = mapOf(o['owner'] as Object | undefined);
  const owner = str(o, 'owner_login') || str(ownerObj, 'login') || str(o, 'owner');
  const name = str(o, 'name') || str(o, 'full_name') || str(o, 'repo');
  const fullName = str(o, 'full_name') || (name.indexOf('/') > 0 ? name : `${owner}/${name}`);
  return {
    id: num(o, 'id'),
    name: fullName,
    owner: owner || fullName.split('/')[0],
    description: str(o, 'description'),
    stars: num(o, 'stargazers_count') || num(o, 'stars') || num(o, 'star_count'),
    forks: num(o, 'forks_count') || num(o, 'forks'),
    language: str(o, 'language'),
    html_url: str(o, 'html_url') || str(o, 'url'),
    avatar_url: str(ownerObj, 'avatar_url') || str(o, 'avatar_url'),
    source: str(o, 'source_host') || str(o, 'source') || 'github',
    updated_at: str(o, 'updated_at') || str(o, 'pushed_at'),
    license: str(mapOf(o['license'] as Object | undefined), 'spdx_id'),
    topics: listOf(o['topics']).map((t: Object): string => String(t)),
    rank: num(o, 'rank'),
    downloads: num(o, 'downloads'),
    fork: bool(o, 'fork'),
    isPrivate: bool(o, 'private')
  };
}

export function toRelease(v: Object): Release {
  const o = mapOf(v);
  const assets = listOf(o['assets']).map((a: Object): Asset => {
    const m = mapOf(a);
    return {
      id: num(m, 'id'),
      name: str(m, 'name'),
      size: num(m, 'size'),
      download_count: num(m, 'download_count'),
      browser_download_url: str(m, 'browser_download_url') || str(m, 'download_url'),
      content_type: str(m, 'content_type')
    };
  });
  return {
    id: num(o, 'id'),
    tag_name: str(o, 'tag_name') || str(o, 'tag'),
    name: str(o, 'name'),
    body: str(o, 'body'),
    published_at: str(o, 'published_at') || str(o, 'created_at'),
    prerelease: bool(o, 'prerelease'),
    html_url: str(o, 'html_url'),
    assets: assets
  };
}

export function toUser(v: Object | undefined): User {
  const o = mapOf(v);
  return {
    login: str(o, 'login'),
    name: str(o, 'name'),
    avatar_url: str(o, 'avatar_url'),
    bio: str(o, 'bio'),
    followers: num(o, 'followers'),
    following: num(o, 'following'),
    public_repos: num(o, 'public_repos'),
    html_url: str(o, 'html_url'),
    location: str(o, 'location'),
    blog: str(o, 'blog')
  };
}

export function toIssue(v: Object): Issue {
  const o = mapOf(v);
  const labels = listOf(o['labels']).map((l: Object): string => {
    const m = mapOf(l);
    return str(m, 'name') || String(l);
  });
  return {
    number: num(o, 'number'),
    title: str(o, 'title'),
    state: str(o, 'state'),
    body: str(o, 'body'),
    user: toUser(o['user'] as Object),
    html_url: str(o, 'html_url'),
    comments: num(o, 'comments'),
    created_at: str(o, 'created_at'),
    labels: labels
  };
}

function repoArray(v: Object | null): Repo[] {
  if (v === null) {
    return [];
  }
  if (Array.isArray(v)) {
    return (v as Object[]).map(toRepo);
  }
  const m = mapOf(v);
  const items = listOf(m['items']).concat(listOf(m['repositories'])).concat(listOf(m['repos']));
  return items.map(toRepo);
}

function releaseArray(v: Object | null): Release[] {
  if (v === null) {
    return [];
  }
  if (Array.isArray(v)) {
    return (v as Object[]).map(toRelease);
  }
  const m = mapOf(v);
  return listOf(m['releases']).map(toRelease);
}

/** 发现页：分类/话题精选 */
export async function explore(platform: string = 'all'): Promise<ExploreTopic[]> {
  const raw = await fetchJson(`${BACKEND}search/explore?platform=${platform}`);
  if (raw === null) {
    return fallbackTopics();
  }
  const m = mapOf(raw);
  const topics = listOf(m['topics']).concat(listOf(m['categories']));
  if (topics.length === 0 && Array.isArray(raw)) {
    return [{ title: '为你推荐', subtitle: 'Explore', repositories: repoArray(raw) }];
  }
  return topics.map((t: Object): ExploreTopic => {
    const o = mapOf(t);
    let rawRepos: Object | null = null;
    if (o['repositories'] !== undefined) {
      rawRepos = o['repositories'] as Object;
    } else if (o['repos'] !== undefined) {
      rawRepos = o['repos'] as Object;
    }
    return {
      title: str(o, 'title') || str(o, 'name'),
      subtitle: str(o, 'subtitle') || str(o, 'description'),
      repositories: repoArray(rawRepos)
    };
  });
}

/** 只保留真正以鸿蒙为主体的仓库：名字命中，或 topic 表明是原生开发，避免“顺带支持鸿蒙”的项目混入 */
function isHarmonyRepo(r: Repo): boolean {
  const words: string[] = ['harmony', 'openharmony', 'ohos', '鸿蒙', 'arkts', 'arkui', 'hongmeng', 'deveco'];
  const nativeTopics: string[] = ['arkts', 'arkui', 'harmonyos-next', 'hongmeng'];
  const topics: string[] = (r.topics ?? []).map((t: string): string => t.toLowerCase());
  const nameText = (r.name ?? '').toLowerCase();
  for (let i = 0; i < words.length; i++) {
    if (nameText.includes(words[i])) {
      return true;
    }
  }
  for (let i = 0; i < nativeTopics.length; i++) {
    if (topics.indexOf(nativeTopics[i]) >= 0) {
      return true;
    }
  }
  // 仓库主语言是 ArkTS，必然是鸿蒙原生工程
  if ((r.language ?? '') === 'ArkTS') {
    return true;
  }
  // 只有 harmonyos 单一 topic 时，要求描述开头就指向鸿蒙（避免“顺带支持”的跨平台项目）
  const descHead = (r.description ?? '').toLowerCase().substring(0, 40);
  if (topics.indexOf('harmonyos') >= 0) {
    for (let i = 0; i < words.length; i++) {
      if (descHead.includes(words[i])) {
        return true;
      }
    }
  }
  return false;
}

/**
 * 词命中：纯英文词按词边界匹配，避免 ide / cli / rom / doc 这类短词误伤 video、client、docker；
 * 中文词直接用子串匹配。
 */
function wordHit(text: string, words: string[]): boolean {
  for (let i = 0; i < words.length; i++) {
    const w = words[i];
    if (/^[\x00-\x7F]+$/.test(w)) {
      const re = new RegExp(`(^|[^a-z0-9])${w}([^a-z0-9]|$)`);
      if (re.test(text)) {
        return true;
      }
    } else if (text.includes(w)) {
      return true;
    }
  }
  return false;
}

function topicHit(topics: string[], exact: string[]): boolean {
  for (let i = 0; i < exact.length; i++) {
    if (topics.indexOf(exact[i]) >= 0) {
      return true;
    }
  }
  return false;
}

/**
 * 鸿蒙生态项目分类（只认强信号，宁可归到“应用”也不乱贴标签）：
 * doc     = 教程、文档站、Awesome 列表、笔记与面试资料
 * system  = 内核、运行时、驱动、固件、发行版
 * tool    = SDK、IDE/插件、编译器、反编译、自动化与脚手架
 * app     = 其余原生应用、游戏、移植版
 */
export function harmonyKind(r: Repo): string {
  const topics: string[] = (r.topics ?? []).map((t: string): string => t.toLowerCase());
  const name = (r.name ?? '').toLowerCase();
  const desc = (r.description ?? '').toLowerCase();

  const docName: string[] = ['awesome', 'tutorial', 'docs', 'doc', 'documentation', 'handbook', 'cookbook',
    'guide', 'notes', 'wiki', 'book', '教程', '文档', '笔记', '指南', '手册', '资料', '面试', '知识点', '合集'];
  const docDesc: string[] = ['教程', '指南', '手册', '学习笔记', '面试', '知识点', 'awesome', 'tutorial',
    'curated list', '知识库', '从零开始', '源码解析'];
  if (wordHit(name, docName) || topicHit(topics, ['documentation', 'docs', 'awesome', 'tutorial', 'learning']) ||
    wordHit(desc, docDesc)) {
    return 'doc';
  }

  const sysName: string[] = ['kernel', 'liteos', 'arkcompiler', 'arkruntime', 'ark_runtime', 'ai_engine',
    'firmware', 'bootloader', 'distro', 'uboot'];
  const sysDesc: string[] = ['操作系统', '内核源码', '系统内核', '系统级', '发行版', '固件', '子系统',
    '启动引导', '刷机'];
  if (wordHit(name, sysName) || topicHit(topics, ['kernel', 'liteos', 'rtos', 'operating-system', 'firmware',
    'driver', 'bootloader']) || wordHit(desc, sysDesc)) {
    return 'system';
  }

  const toolName: string[] = ['sdk', 'deveco', 'plugin', 'toolkit', 'toolchain', 'compiler', 'cli',
    'framework', 'library', 'template', 'boilerplate', 'ui-kit', 'devtools', 'bindings', 'ndk', 'ffi',
    'hdc', 'hap-installer', 'decompiler', 'ide'];
  const toolDesc: string[] = ['sdk', '插件', '编译器', '组件库', '开发工具', '调试器', '命令行', '脚手架',
    '工具链', '反编译', '逆向', '自动化', '测试框架', '开发框架', 'build tool'];
  if (wordHit(name, toolName) || topicHit(topics, ['sdk', 'plugin', 'toolkit', 'compiler', 'devtools', 'ide',
    'decompiler']) || wordHit(desc, toolDesc)) {
    return 'tool';
  }
  return 'app';
}

/** 无网络时展示的真实鸿蒙应用项目，保证该页始终有相关内容 */
function harmonyFallback(): Repo[] {
  const data: Repo[] = [
    { name: 'ohosvscode/arkTS', owner: 'ohosvscode', description: 'VSCode 鸿蒙 ArkTS 插件，支持补全、跳转与 codelinter 代码检查', stars: 869, language: 'TypeScript', html_url: 'https://github.com/ohosvscode/arkTS', source: 'harmony', updated_at: '2026-11-29T14:20:57Z', topics: ['harmonyos', 'arkts'] },
    { name: 'Zitann/HarmonyOS-Haps', owner: 'Zitann', description: '鸿蒙 Next HAP 安装包合集', stars: 4189, language: 'TypeScript', html_url: 'https://github.com/Zitann/HarmonyOS-Haps', source: 'harmony', updated_at: '2026-11-29T13:41:14Z', topics: ['harmonyos'] },
    { name: 'metasequoiaime/msime', owner: 'metasequoiaime', description: '下一代跨平台水杉输入法，支持 HarmonyOS 等多平台', stars: 1505, language: 'Rust', html_url: 'https://github.com/metasequoiaime/msime', source: 'harmony', updated_at: '2026-11-29T14:29:49Z', topics: ['harmonyos'] },
    { name: 'wuwu888/HarmoTail-Releases', owner: 'wuwu888', description: 'HarmoTail - Tailscale for HarmonyOS NEXT / 鸿蒙版 Tailscale', stars: 21, html_url: 'https://github.com/wuwu888/HarmoTail-Releases', source: 'harmony', updated_at: '2026-11-29T13:29:14Z', topics: ['harmonyos'] },
    { name: 'wip3l/qingye-reader', owner: 'wip3l', description: '开源轻页：HarmonyOS NEXT 原生阅读应用，支持 TXT/EPUB/AZW3 与端侧漫画着色', stars: 57, language: 'ArkTS', html_url: 'https://github.com/wip3l/qingye-reader', source: 'harmony', updated_at: '2026-11-29T10:37:58Z', topics: ['harmonyos', 'arkts'] },
    { name: 'docomola/pure_live_ohos', owner: 'docomola', description: '纯粹直播 Pure Live 的 HarmonyOS NEXT 鸿蒙原生移植版', stars: 6, html_url: 'https://github.com/docomola/pure_live_ohos', source: 'harmony', updated_at: '2026-11-29T05:11:29Z', topics: ['harmonyos'] },
    { name: 'minliny/Reader-for-HarmonyOS', owner: 'minliny', description: 'HarmonyOS native client for Reader (ArkUI/ArkTS + Rust Core)', stars: 1, language: 'ArkTS', html_url: 'https://github.com/minliny/Reader-for-HarmonyOS', source: 'harmony', updated_at: '2026-11-29T10:19:11Z', topics: ['harmonyos', 'arkui'] },
    { name: 'SudoJacky/tinybot-harmony', owner: 'SudoJacky', description: 'HarmonyOS (Above API20) Native AI Agent', stars: 12, language: 'ArkTS', html_url: 'https://github.com/SudoJacky/tinybot-harmony', source: 'harmony', updated_at: '2026-11-29T13:44:00Z', topics: ['harmonyos'] },
    { name: 'Torry2022/turbo-ai-chat-harmonyos', owner: 'Torry2022', description: 'Multi-model native LLM chat for HarmonyOS NEXT with MNN Runtime', stars: 1, html_url: 'https://github.com/Torry2022/turbo-ai-chat-harmonyos', source: 'harmony', updated_at: '2026-11-29T14:31:31Z', topics: ['harmonyos'] },
    { name: 'Link0Kong/class-tools-harmony', owner: 'Link0Kong', description: '班级工具站 · HarmonyOS 原生客户端：ArkTS + ArkUI（Stage 模型）', stars: 1, language: 'ArkTS', html_url: 'https://github.com/Link0Kong/class-tools-harmony', source: 'harmony', updated_at: '2026-11-29T14:32:03Z', topics: ['harmonyos'] },
    { name: 'muleos/BYKEY-release', owner: 'muleos', description: '鸿蒙手机端比亚迪蓝牙数字钥匙 App，仅提供 HAP 安装包', stars: 9, html_url: 'https://github.com/muleos/BYKEY-release', source: 'harmony', updated_at: '2026-11-29T14:06:09Z', topics: ['harmonyos'] },
    { name: 'hashiqi12138/nxohos', owner: 'hashiqi12138', description: 'Switch games natively on HarmonyOS NEXT', stars: 6, html_url: 'https://github.com/hashiqi12138/nxohos', source: 'harmony', updated_at: '2026-11-29T05:49:58Z', topics: ['harmonyos'] },
    { name: 'luohui1/MoTu', owner: 'luohui1', description: '墨图 (MoTu)：手写笔记与无边界思维导图工具 · HarmonyOS NEXT & Web 双端', stars: 0, html_url: 'https://github.com/luohui1/MoTu', source: 'harmony', updated_at: '2026-11-29T14:28:37Z', topics: ['harmonyos'] },
    { name: 'rong2005/LanDrop', owner: 'rong2005', description: '超轻量 Windows & HarmonyOS NEXT 局域网文件/剪贴板互传', stars: 1, html_url: 'https://github.com/rong2005/LanDrop', source: 'harmony', updated_at: '2026-11-29T05:27:41Z', topics: ['harmonyos'] }
  ];
  for (let i = 0; i < data.length; i++) {
    data[i].kind = harmonyKind(data[i]);
  }
  return data;
}

/**
 * 鸿蒙生态发现：一次抓取「候选池」，再按分类切分。
 * - 6 条检索式覆盖 topic / 官方组织 / 名称命中，单页 100 条，池子足够大，各分类都有内容
 * - 分类只在池子内过滤，切标签不产生额外请求
 * - 缓存 3 分钟；下拉刷新或点刷新会强制重抓，行为与其他标签一致
 */
interface HarmonyQuery {
  q: string;
}

let harmonyPool: Repo[] = [];
let harmonyPoolAt: number = 0;
let harmonyLastAttempt: number = 0;
const HARMONY_TTL: number = 3 * 60 * 1000;
/** 6 条检索式一次跑完，15 秒内重复“强制刷新”直接复用缓存，避免触发匿名限流 */
const HARMONY_FORCE_GAP: number = 15 * 1000;

export function clearHarmonyCache(): void {
  harmonyPool = [];
  harmonyPoolAt = 0;
}

/** 上次抓取成功的时间戳，0 表示还没有数据 */
export function harmonyUpdatedAt(): number {
  return harmonyPoolAt;
}

/** 某个分类在候选池里的数量，用于标签上显示真实条数 */
export function harmonyCount(kind: string): number {
  let count = 0;
  for (let i = 0; i < harmonyPool.length; i++) {
    if (kind === 'all' || (harmonyPool[i].kind ?? 'app') === kind) {
      count++;
    }
  }
  return count;
}

async function refreshHarmonyPool(): Promise<void> {
  const queries: HarmonyQuery[] = [
    { q: 'topic:harmonyos' },
    { q: 'topic:openharmony' },
    { q: 'org:openharmony' },
    { q: 'HarmonyOS in:name' },
    { q: 'OpenHarmony in:name' },
    { q: 'topic:arkts' }
  ];
  const seen: string[] = [];
  const result: Repo[] = [];
  for (let i = 0; i < queries.length; i++) {
    const url = `${GITHUB}search/repositories?q=${encodeURIComponent(queries[i].q)}` +
      `&sort=stars&order=desc&per_page=50`;
    const list = repoArray(await fetchJson(url));
    for (let j = 0; j < list.length; j++) {
      const item = list[j];
      const key = `${item.owner ?? ''}/${item.name ?? ''}`;
      if (key.length > 1 && seen.indexOf(key) < 0 && isHarmonyRepo(item)) {
        seen.push(key);
        item.source = 'harmony';
        item.kind = harmonyKind(item);
        result.push(item);
      }
    }
  }
  const networkCount = result.length;
  if (result.length < 10) {
    const extras = harmonyFallback();
    for (let k = 0; k < extras.length; k++) {
      const key = `${extras[k].owner ?? ''}/${extras[k].name ?? ''}`;
      if (seen.indexOf(key) < 0) {
        seen.push(key);
        result.push(extras[k]);
      }
    }
  }
  result.sort((a: Repo, b: Repo): number => (b.stars ?? 0) - (a.stars ?? 0));
  harmonyPool = result.slice(0, 200);
  if (networkCount >= 10) {
    harmonyPoolAt = Date.now();
  }
}

export async function harmonyApps(kind: string = 'all', force: boolean = false): Promise<Repo[]> {
  if (force && Date.now() - harmonyLastAttempt > HARMONY_FORCE_GAP) {
    clearHarmonyCache();
  }
  if (harmonyPool.length === 0 || Date.now() - harmonyPoolAt >= HARMONY_TTL) {
    harmonyLastAttempt = Date.now();
    await refreshHarmonyPool();
  }
  const list: Repo[] = [];
  for (let i = 0; i < harmonyPool.length; i++) {
    const repo = harmonyPool[i];
    if (kind === 'all' || (repo.kind ?? 'app') === kind) {
      list.push(repo);
    }
  }
  return list;
}

/** 排行榜 Trending / Releases / Popular / Harmony */
export async function charts(bucket: string, platform: string = 'all'): Promise<Repo[]> {
  if (bucket === 'harmony') {
    return await harmonyApps();
  }
  const raw = await fetchJson(`${BACKEND}topics/${bucket}/${platform}`);
  if (raw !== null) {
    const repos = repoArray(raw);
    if (repos.length > 0) {
      return repos;
    }
  }
  return fallbackRepos(bucket);
}

/** 最近发布信息流 */
export async function feed(page: number, platform: string = 'all'): Promise<Repo[]> {
  if (platform === 'harmony') {
    const all = await harmonyApps();
    return all.slice((page - 1) * 20, page * 20);
  }
  const raw = await fetchJson(`${BACKEND}feed?page=${page}&limit=20&platform=${platform}`);
  if (raw !== null) {
    const repos = repoArray(raw);
    if (repos.length > 0) {
      return repos;
    }
  }
  return fallbackRepos('releases');
}

/** 分类列表 */
export async function categories(): Promise<string[]> {
  const raw = await fetchJson(`${BACKEND}categories/all/${ApiConfig.preferredHost}`);
  if (raw === null) {
    return ['开发工具', '效率工具', '影音播放', '阅读', '通讯社交', '系统美化', '游戏', '学习教育'];
  }
  const m = mapOf(raw);
  const items = listOf(m['categories']).concat(listOf(m['items']));
  if (items.length === 0) {
    return [];
  }
  return items.map((v: Object): string => {
    const o = mapOf(v);
    return str(o, 'name') || str(o, 'title') || String(v);
  });
}

/** 相关性评分：名称精确/前缀命中优先，其次描述、topic、语言，再参考星标与更新时间 */
function relevanceScore(query: string, r: Repo): number {
  const q: string = query.trim().toLowerCase();
  if (q.length === 0) {
    return 0;
  }
  const fullName: string = (r.name ?? '').toLowerCase();
  const shortName: string = fullName.indexOf('/') >= 0 ? fullName.split('/')[1] : fullName;
  const desc: string = (r.description ?? '').toLowerCase();
  const topics: string = (r.topics ?? []).join(' ').toLowerCase();
  let score: number = 0;
  if (shortName === q || fullName === q) {
    score += 120;
  } else if (shortName.startsWith(q)) {
    score += 90;
  } else if (shortName.includes(q)) {
    score += 60;
  } else if (desc.includes(q)) {
    score += 30;
  } else if (topics.includes(q)) {
    score += 20;
  }
  if ((r.language ?? '').toLowerCase().includes(q)) {
    score += 10;
  }
  const tokens: string[] = q.split(/\s+/).filter((t: string): boolean => t.length > 1);
  if (tokens.length > 0) {
    let hits: number = 0;
    for (let i = 0; i < tokens.length; i++) {
      const t: string = tokens[i];
      if (shortName.includes(t) || desc.includes(t) || topics.includes(t)) {
        hits++;
      }
    }
    score += Math.floor(hits * 20 / tokens.length);
  }
  score += Math.min(30, Math.log10((r.stars ?? 0) + 1) * 6);
  if ((r.updated_at ?? '').length > 0) {
    score += 5;
  }
  return score;
}

function rankRepos(query: string, repos: Repo[], sort: string): Repo[] {
  if (sort !== 'best-match') {
    return repos;
  }
  return repos.slice().sort((a: Repo, b: Repo): number =>
    relevanceScore(query, b) - relevanceScore(query, a));
}

function searchKey(query: string, source: string, language: string, sort: string, offset: number): string {
  return `${query.trim().toLowerCase()}|${source}|${language.toLowerCase()}|${sort}|${offset}`;
}

/**
 * 搜索：GitHub 优先（更快、更准），后端兜底；90 秒缓存 + 并发去重；
 * best-match 按名称/描述/topic 相关性重排，避免只按星标显示无关结果。
 */
export async function search(query: string, source: string, language: string, sort: string,
  offset: number, force: boolean = false): Promise<Repo[]> {
  const key: string = searchKey(query, source, language, sort, offset);
  if (!force) {
    const cached: SearchCacheEntry | undefined = searchCache.get(key);
    if (cached !== undefined && Date.now() - cached.at < SEARCH_TTL) {
      return cached.items;
    }
  }
  const pending: Promise<Repo[]> | undefined = searchInflight.get(key);
  if (pending !== undefined) {
    return await pending;
  }

  const task: Promise<Repo[]> = (async (): Promise<Repo[]> => {
    let repos: Repo[] = [];
    const q: string = query.trim();

    if (source === 'harmony') {
      const apps: Repo[] = await harmonyApps('all', force);
      const needle: string = q.toLowerCase();
      repos = apps.filter((r: Repo): boolean => {
        const text: string = `${r.name ?? ''} ${r.description ?? ''} ${(r.topics ?? []).join(' ')}`.toLowerCase();
        return needle.length === 0 || text.includes(needle) || relevanceScore(q, r) > 25;
      }).slice(offset, offset + 20);
    } else if (source === 'all' || source === 'github') {
      // best-match 不传 sort，让 GitHub 使用官方相关性排序
      const ghSort: string = sort === 'stars' ? 'stars'
        : (sort === 'forks' ? 'forks' : (sort === 'recently-released' ? 'updated' : ''));
      let url: string = `${GITHUB}search/repositories?q=${encodeURIComponent(q)}`;
      if (language.length > 0) {
        url += `+language:${encodeURIComponent(language)}`;
      }
      if (ghSort.length > 0) {
        url += `&sort=${ghSort}&order=desc`;
      }
      url += `&per_page=20&page=${Math.floor(offset / 20) + 1}`;
      repos = repoArray(await fetchJson(url));
      if (repos.length === 0) {
        const backendUrl: string = `${BACKEND}search?q=${encodeURIComponent(q)}&platform=${source}` +
          `&language=${encodeURIComponent(language)}&sort=${sort}&offset=${offset}&limit=20`;
        repos = repoArray(await fetchJson(backendUrl));
      }
    } else {
      const backendUrl: string = `${BACKEND}search?q=${encodeURIComponent(q)}&platform=${source}` +
        `&language=${encodeURIComponent(language)}&sort=${sort}&offset=${offset}&limit=20`;
      repos = repoArray(await fetchJson(backendUrl));
    }

    if (repos.length === 0) {
      repos = fallbackRepos('search').filter((r: Repo): boolean =>
        (r.name ?? '').toLowerCase().includes(q.toLowerCase()) ||
        (r.description ?? '').toLowerCase().includes(q.toLowerCase()));
    }
    repos = rankRepos(q, repos, sort);
    searchCache.set(key, { at: Date.now(), items: repos });
    return repos;
  })();

  searchInflight.set(key, task);
  try {
    return await task;
  } finally {
    searchInflight.delete(key);
  }
}

/** 仓库详情 */
export async function repository(owner: string, name: string): Promise<Repo | null> {
  const raw = await fetchJson(`${BACKEND}repo/${owner}/${name}`);
  if (raw !== null) {
    const m = mapOf(raw);
    const repoValue = m['repository'] as Object | undefined;
    if (repoValue !== undefined) {
      return toRepo(repoValue);
    }
    if (str(m, 'full_name').length > 0 || str(m, 'name').length > 0) {
      return toRepo(raw);
    }
  }
  if (ApiConfig.preferredHost !== 'codeberg') {
    const gh = await fetchJson(`${GITHUB}repos/${owner}/${name}`);
    if (gh !== null) {
      return toRepo(gh);
    }
  }
  const fallback = fallbackRepos('all').find((r: Repo): boolean => r.name === `${owner}/${name}`);
  return fallback ?? null;
}

/** Releases 列表 */
export async function releases(owner: string, name: string): Promise<Release[]> {
  const raw = await fetchJson(`${BACKEND}releases/${owner}/${name}`);
  const list = releaseArray(raw);
  if (list.length > 0) {
    return list;
  }
  const gh = await fetchJson(`${GITHUB}repos/${owner}/${name}/releases?per_page=20`);
  return releaseArray(gh);
}

/** README */
export async function readme(owner: string, name: string): Promise<string> {
  const raw = await fetchJson(`${BACKEND}readme/${owner}/${name}`);
  if (raw !== null) {
    const m = mapOf(raw);
    return str(m, 'content') || str(m, 'readme') || str(m, 'markdown');
  }
  return '# README\n\n该仓库暂未提供 README 内容。';
}

/** 开发者信息 */
export async function user(login: string): Promise<User | null> {
  const raw = await fetchJson(`${GITHUB}users/${login}`);
  return raw === null ? null : toUser(raw);
}

export async function userRepos(login: string): Promise<Repo[]> {
  const raw = await fetchJson(`${GITHUB}users/${login}/repos?per_page=100&sort=updated`);
  return repoArray(raw);
}

/** 已登录用户的仓库（含私有仓库），需 Personal Access Token */
export async function myRepos(): Promise<Repo[]> {
  if (ApiConfig.token.length === 0) {
    return [];
  }
  const raw = await fetchJson(`${GITHUB}user/repos?per_page=100&sort=updated&affiliation=owner`);
  return repoArray(raw);
}

export async function starred(login: string): Promise<Repo[]> {
  const raw = await fetchJson(`${GITHUB}users/${login}/starred?per_page=50`);
  return repoArray(raw);
}

/** 登录校验：GitHub PAT */
export async function verifyToken(token: string): Promise<User | null> {
  ApiConfig.token = token;
  const raw = await fetchJson(`${GITHUB}user`);
  if (raw === null) {
    ApiConfig.token = '';
    return null;
  }
  return toUser(raw);
}

export async function issues(owner: string, name: string, state: string = 'open'): Promise<Issue[]> {
  const raw = await fetchJson(`${GITHUB}repos/${owner}/${name}/issues?state=${state}&per_page=30`);
  if (raw === null) {
    return [];
  }
  return (raw as Object[]).filter((v: Object): boolean => mapOf(v)['pull_request'] === undefined).map(toIssue);
}

export async function pulls(owner: string, name: string, state: string = 'open'): Promise<Issue[]> {
  const raw = await fetchJson(`${GITHUB}repos/${owner}/${name}/pulls?state=${state}&per_page=30`);
  if (raw === null) {
    return [];
  }
  return (raw as Object[]).map(toIssue);
}

export async function security(owner: string, name: string): Promise<Issue[]> {
  const raw = await fetchJson(`${GITHUB}repos/${owner}/${name}/security-advisories?per_page=20`);
  if (raw === null) {
    return [];
  }
  return (raw as Object[]).map((v: Object): Issue => {
    const o = mapOf(v);
    return { number: 0, title: str(o, 'summary'), state: str(o, 'state'), body: str(o, 'description'),
      html_url: str(o, 'html_url'), created_at: str(o, 'published_at') };
  });
}

export async function repoReviews(owner: string, name: string): Promise<Review[]> {
  const raw = await fetchJson(`${BACKEND}reviews/summaries?r=${owner}/${name}&host=github`);
  if (raw === null) {
    return [];
  }
  const m = mapOf(raw);
  return listOf(m['reviews']).map((v: Object): Review => {
    const o = mapOf(v);
    return { id: str(o, 'id'), author: str(o, 'author'), rating: num(o, 'rating'), title: str(o, 'title'),
      body: str(o, 'body'), created_at: str(o, 'created_at'), status: str(o, 'status') };
  });
}

export async function announcements(): Promise<Announcement[]> {
  const raw = await fetchJson(`${BACKEND}announcements`);
  if (raw === null) {
    return [];
  }
  const m = mapOf(raw);
  return listOf(m['announcements']).map((v: Object): Announcement => {
    const o = mapOf(v);
    return { id: str(o, 'id'), title: str(o, 'title'), body: str(o, 'body'), published_at: str(o, 'published_at') };
  });
}

export async function mirrors(): Promise<Mirror[]> {
  const raw = await fetchJson(`${BACKEND}mirrors/list`);
  if (raw === null) {
    return [];
  }
  const m = mapOf(raw);
  return listOf(m['mirrors']).map((v: Object): Mirror => {
    const o = mapOf(v);
    return { id: str(o, 'id'), name: str(o, 'name'), template: str(o, 'template'),
      description: str(o, 'description') };
  });
}

/** 自定义 Forgejo / Gitea 主机搜索 */
export async function forgejoSearch(host: string, query: string): Promise<Repo[]> {
  const url = `https://${host}/api/v1/repos/search?q=${encodeURIComponent(query)}&limit=20`;
  return repoArray(await fetchJson(url));
}

/** 离线兜底数据，保证无网络时仍可完整体验界面与交互 */
export function fallbackRepos(bucket: string): Repo[] {
  const data: Repo[] = [
    { name: 'komi-store/komi-store', owner: 'komi-store', description: '跨平台开源应用商店：发现、下载并管理 GitHub 与 Forgejo 上的软件发布。', stars: 3200, forks: 186, language: 'Kotlin', source: 'github', topics: ['appstore', 'kotlin', 'open-source'], license: 'MIT', updated_at: '2026-11-20' },
    { name: 'v2fly/v2ray-core', owner: 'v2fly', description: '通用网络代理核心，提供模块化的传输与协议能力。', stars: 46000, forks: 6800, language: 'Go', source: 'github', topics: ['network', 'proxy'], license: 'MIT' },
    { name: 'FossifyOrg/Gallery', owner: 'FossifyOrg', description: '注重隐私的开源图片与视频浏览工具。', stars: 2100, forks: 140, language: 'Kotlin', source: 'github', topics: ['gallery', 'privacy'], license: 'GPL-3.0' },
    { name: 'AppFlowy-IO/AppFlowy', owner: 'AppFlowy-IO', description: '开源、可扩展的团队协作与知识管理工具。', stars: 62000, forks: 5200, language: 'Dart', source: 'github', topics: ['productivity', 'notes'], license: 'AGPL-3.0' },
    { name: 'elementary/os', owner: 'elementary', description: '精致、易用的 Linux 桌面发行版。', stars: 26000, forks: 1900, language: 'JavaScript', source: 'github', topics: ['desktop', 'linux'], license: 'GPL-3.0' },
    { name: 'home-assistant/core', owner: 'home-assistant', description: '开源家庭自动化平台，本地优先、隐私优先。', stars: 74000, forks: 29000, language: 'Python', source: 'github', topics: ['iot', 'automation'], license: 'Apache-2.0' },
    { name: 'rust-lang/rust', owner: 'rust-lang', description: ' empowering everyone to build reliable and efficient software.', stars: 98000, forks: 12000, language: 'Rust', source: 'github', topics: ['language', 'compiler'], license: 'MIT' },
    { name: 'obsproject/obs-studio', owner: 'obsproject', description: '自由开源的录制与直播软件。', stars: 61000, forks: 7600, language: 'C++', source: 'github', topics: ['streaming', 'video'], license: 'GPL-2.0' },
    { name: 'nextcloud/server', owner: 'nextcloud', description: '自托管的生产力平台，文件同步、协作与通讯。', stars: 28000, forks: 6800, language: 'PHP', source: 'github', topics: ['cloud', 'selfhosted'], license: 'AGPL-3.0' },
    { name: 'fdroid/fdroidclient', owner: 'fdroid', description: 'F-Droid 官方客户端，探索自由开源 Android 应用。', stars: 5100, forks: 830, language: 'Kotlin', source: 'github', topics: ['fdroid', 'android'], license: 'GPL-3.0' }
  ];
  if (bucket === 'releases') {
    return data.slice().reverse();
  }
  if (bucket === 'popular') {
    return data.slice().sort((a: Repo, b: Repo): number => (b.stars ?? 0) - (a.stars ?? 0));
  }
  if (bucket === 'search') {
    return data;
  }
  return data.map((r: Repo, i: number): Repo => { r.rank = i + 1; return r; });
}

export function fallbackTopics(): ExploreTopic[] {
  return [
    { title: '今日精选', subtitle: '编辑推荐的高质量开源应用', repositories: fallbackRepos('trending').slice(0, 4) },
    { title: '热门开发工具', subtitle: '开发者社区关注', repositories: fallbackRepos('popular').slice(2, 6) },
    { title: '隐私与自由', subtitle: '自由软件精选', repositories: fallbackRepos('all').slice(6, 10) }
  ];
}

export function fallbackReleases(owner: string, name: string): Release[] {
  return [{
    id: 1,
    tag_name: 'v2.4.0',
    name: `${name} 2.4.0`,
    body: '## 更新内容\n- 全新的液态玻璃界面\n- 优化搜索与下载体验\n- 修复已知问题',
    published_at: '2026-11-18T10:00:00Z',
    prerelease: false,
    html_url: `https://github.com/${owner}/${name}/releases/tag/v2.4.0`,
    assets: [
      { id: 1, name: `${name}-2.4.0.apk`, size: 18432000, download_count: 15200,
        browser_download_url: `https://github.com/${owner}/${name}/releases/download/v2.4.0/${name}-2.4.0.apk`,
        content_type: 'application/vnd.android.package-archive' },
      { id: 2, name: `${name}-2.4.0-arm64-v8a.apk`, size: 16800000, download_count: 8300,
        browser_download_url: `https://github.com/${owner}/${name}/releases/download/v2.4.0/${name}-2.4.0-arm64-v8a.apk`,
        content_type: 'application/vnd.android.package-archive' }
    ]
  }, {
    id: 2, tag_name: 'v2.3.1', name: `${name} 2.3.1`,
    body: '修复若干稳定性问题。', published_at: '2026-10-02T08:00:00Z', prerelease: false,
    assets: [{ id: 3, name: `${name}-2.3.1.apk`, size: 17200000, download_count: 22100,
      browser_download_url: `https://github.com/${owner}/${name}/releases/download/v2.3.1/${name}-2.3.1.apk` }]
  }];
}
