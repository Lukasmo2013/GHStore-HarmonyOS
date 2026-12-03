# GHStore · HarmonyOS

> 一个原生 HarmonyOS NEXT 开源应用商店客户端，采用鸿蒙 7 液态玻璃（Liquid Glass）设计语言。
> 基于开源项目 [Komi Store](https://github.com/komi-store/komi-store) 二次开发，功能对齐并针对鸿蒙做了重写。

<img src="docs/screenshots/app-icon.png" width="96" alt="GHStore 图标">

![HarmonyOS](https://img.shields.io/badge/HarmonyOS-NEXT-3B6FED)
![API](https://img.shields.io/badge/API-26-3B6FED)
![ArkTS](https://img.shields.io/badge/ArkTS-ArkUI-3B6FED)
![License](https://img.shields.io/badge/License-Apache--2.0-6A737D)

---

## 下载

> **未签名安装包**：[GHStore-2.4.1-unsigned.hap](https://github.com/Lukasmo2013/GHStore-HarmonyOS/releases/download/v2.4.1/GHStore-2.4.1-unsigned.hap) （1.9 MB，versionCode 2040101）
> HarmonyOS 要求签名后才能安装，本仓库不提供任何签名文件，请按「安装说明」自行签名。

---

## 截图

| 鸿蒙 · 全部（分类带条数） | 鸿蒙 · 系统（只剩内核与运行时） |
| --- | --- |
| <img src="docs/screenshots/explore-harmony.png" width="300"> | <img src="docs/screenshots/harmony-system.png" width="300"> |

| 搜索（二级页：左上角全局返回键） | 仓库详情 |
| --- | --- |
| <img src="docs/screenshots/search-secondary.png" width="300"> | <img src="docs/screenshots/details.png" width="300"> |

### 2.4.x 新增：个人仓库与搜索优化

<img src="docs/screenshots/myrepos-search.png" width="620" alt="个人仓库与搜索优化">

---

## 功能

- **发现 / 排行**：GitHub、Codeberg、Forgejo / Gitea 多源聚合，趋势、最新发布、最受欢迎三类榜单
- **鸿蒙生态发现**：专为 HarmonyOS 生态准备的发现频道，一次抓取候选池后按类型切分应用 / 系统与内核 / 框架工具 / 教程文档，标签上显示真实条数，卡片徽标与分类一致
- **最近发布**：按时间流浏览新版本，支持平台过滤、关键词筛选、已读隐藏
- **搜索**：输入即搜（400ms 防抖）、90 秒结果缓存、相同请求并发去重；GitHub 直连优先，`best-match` 按名称 / 描述 / topic 相关性排序；来源 / 语言 / 排序过滤，支持直接粘贴 GitHub 仓库链接跳转
- **仓库详情**：Release 与安装包资源选择、下载、收藏与星标、README 摘要、用户评价、开发者主页、Issues / PR / 安全公告入口
- **应用库**：本地应用清单、版本检查与更新提示、一键下载（优先 HAP，其次 APK）、下载队列管理
- **我的**：登录状态、个人仓库（Token 可含私有，原创 / Fork 过滤与搜索）、星标仓库、收藏、浏览历史、设置与关于
- **下载镜像**：流式下载大文件，支持直连 / 镜像源自动回退；下载任务可取消、可在浏览器中打开
- **本地持久化**：收藏、星标、历史、设置全部保存在设备本地

## 设计

- 鸿蒙 7 液态玻璃：半透明磨砂表面 + 背景模糊 + 1px 高光描边 + 柔和投影 + 环境光晕
- 悬浮胶囊底栏：圆角长条玻璃，选中项为淡蓝药丸，随切换柔和过渡
- 全屏沉浸式布局：统一的状态栏安全区适配，顶部导航自动避让
- 统一的页面头部：一级页大标题 + 图标动作，二级页 44×44 玻璃圆返回键，所有页面共用同一套组件
- 手势：底部页面左右滑动切换；二级页面支持左边缘右滑返回；所有列表页支持下拉刷新

## 技术栈

| 项目 | 说明 |
| --- | --- |
| 语言 | ArkTS（严格模式） |
| UI | ArkUI 声明式语法 |
| 目标平台 | HarmonyOS NEXT，API 26 |
| 构建 | hvigor / DevEco Command Line Tools |
| 数据 | GitHub REST API、Codeberg（Forgejo）、Gitea，带本地缓存与离线兜底 |

## 构建

需要 HarmonyOS Command Line Tools（或 DevEco Studio）与 JDK 17。

```bash
# 编译 HAP（产物为未签名包）
hvigorw --no-daemon assembleHap

# 或使用脚本：默认补丁号 +1，--set 指定版本
./tools/build.sh --set 2.4.1
```

产物路径：`entry/build/default/outputs/default/entry-default-unsigned.hap`

### 安装说明

本仓库**不包含任何签名文件**，`release/` 中提供的也是未签名 HAP。安装到真机前需要自行签名：

1. 用 DevEco Studio 打开工程，在 **File → Project Structure → Signing Configs** 中开启自动签名；
2. 或用 `hap-sign-tool` 手动生成证书、profile 并对 HAP 签名。

未签名的 HAP 无法直接安装，这是 HarmonyOS 的安全机制，与工程代码无关。

## 目录结构

```
.
├── AppScope/                # 应用级配置与图标
├── entry/
│   └── src/main/ets/
│       ├── common/          # 主题、路由、安全区等基础设施
│       ├── components/      # 液态玻璃组件：卡片、按钮、顶栏、底栏、下拉刷新
│       ├── model/           # 数据模型
│       ├── service/         # API、持久化、下载
│       ├── entryability/    # 应用入口
│       └── pages/           # 页面：探索、排行、搜索、应用库、我的、详情等
├── docs/screenshots/        # 截图
├── release/                 # 未签名安装包
└── tools/                   # 构建脚本、版本号与图标生成脚本
```

## 版本

当前版本 **2.4.1**，变更记录见 [CHANGELOG.md](CHANGELOG.md)。

## 致谢

- [Komi Store](https://github.com/komi-store/komi-store)：本项目的功能参考与二次开发基础，遵循 Apache-2.0
- 所有被收录与展示的开源项目及其贡献者

## 许可证

本项目遵循 [Apache License 2.0](LICENSE)。原始项目 Komi Store 的版权归其贡献者所有，详见 [NOTICE](NOTICE)。

## 免责声明

GHStore 是第三方开源客户端，与 GitHub、Codeberg、华为及 HarmonyOS 官方无关联；所有应用信息与安装包均来自公开的代码托管平台，本项目的下载功能仅做链接转发，不对第三方内容负责。

---

版权所有 © 2026 莫洁安。保留所有权利。
