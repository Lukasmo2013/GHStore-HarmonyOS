/** 与 Komi Store 数据模型对齐的 ArkTS 结构定义 */

export interface Repo {
  id?: number;
  name?: string;          // owner/repo
  owner?: string;
  description?: string;
  stars?: number;
  forks?: number;
  language?: string;
  html_url?: string;
  avatar_url?: string;
  source?: string;        // github | codeberg | forgejo | gitea
  updated_at?: string;
  license?: string;
  topics?: string[];
  rank?: number;
  downloads?: number;
  kind?: string;          // 鸿蒙生态分类：app | system | tool | doc
  fork?: boolean;         // 是否为 Fork 仓库
  isPrivate?: boolean;    // 是否为私有仓库（需 Token）
}

export interface Asset {
  id?: number;
  name?: string;
  size?: number;
  download_count?: number;
  browser_download_url?: string;
  content_type?: string;
}

export interface Release {
  id?: number;
  tag_name?: string;
  name?: string;
  body?: string;
  published_at?: string;
  prerelease?: boolean;
  html_url?: string;
  assets?: Asset[];
}

export interface User {
  login?: string;
  name?: string;
  avatar_url?: string;
  bio?: string;
  followers?: number;
  following?: number;
  public_repos?: number;
  html_url?: string;
  location?: string;
  blog?: string;
}

export interface Issue {
  number?: number;
  title?: string;
  state?: string;
  body?: string;
  user?: User;
  html_url?: string;
  comments?: number;
  created_at?: string;
  labels?: string[];
}

export interface Review {
  id?: string;
  author?: string;
  rating?: number;
  title?: string;
  body?: string;
  created_at?: string;
  status?: string;
}

export interface Announcement {
  id?: string;
  title?: string;
  body?: string;
  published_at?: string;
}

export interface Mirror {
  id?: string;
  name?: string;
  template?: string;
  description?: string;
}

export interface LibraryApp {
  packageName?: string;
  name?: string;
  version?: string;
  latestVersion?: string;
  repoName?: string;
  owner?: string;
  source?: string;
  updateAvailable?: boolean;
  addedAt?: number;
}

export interface DownloadTask {
  id?: string;
  name?: string;
  url?: string;
  repoName?: string;
  tag?: string;
  progress?: number;
  status?: string; // pending | downloading | done | paused | failed
  path?: string;
}

export interface ExploreTopic {
  title?: string;
  subtitle?: string;
  repositories?: Repo[];
}
