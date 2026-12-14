# 棕色尘埃2 Wiki iOS 客户端（BD2Wiki）

基于 [GameKee 棕色尘埃2 Wiki 官网](https://www.gamekee.com/zsca2/) 构建的轻量级 SwiftUI iOS 客户端（iOS 16.0+），采用 **原生导航 + 实时同步目录 + 增强型 WKWebView** 架构，零第三方依赖，并内置 GitHub Actions 云端自动打包无签名 `.ipa` 流水线（无需 Mac）。

## 主要功能

- **首页（Wiki 官网）**：内嵌 GameKee 棕色尘埃2 Wiki 移动端，支持原生的前进/后退/下拉刷新/加载进度条、iOS 侧滑返回、`target="_blank"` 页内打开及外部链接唤起。
- **图鉴（实时同步）**：直连 GameKee 公开目录接口（`game-alias: zsca2`），原生网格展示 5★/4★/3★ 角色立绘及专用/制作/魔兽装备，支持全分类实时搜索，点击直达词条详情页。
- **攻略与榜单**：内置「近期更新」与「全部分类（热门攻略、服装测评、萌新攻略、进阶/恶魔城、主线/活动卡带全收集等）」双视图，支持关键词检索。
- **收藏与设置**：
  - 本地书签收藏与浏览历史记录
  - 深浅色外观切换（自动同步 GameKee 网页内置的 `wikiTheme` 暗黑/浅色主题）
  - 网页净化模式（隐藏下载 App 横幅与部分悬浮干扰元素，可随时开关）
  - 网页字体缩放（90% ~ 120%）与一键清缓存

---

## 如何在 Windows 上免费云端打包 `.ipa`（无需 Mac）

项目已配置好 `.github/workflows/build-ipa.yml`，只需上传到 GitHub 即可由云端 `macos-latest` 自动编译生成无签名 `.ipa`：

### 第 1 步：上传项目到 GitHub

1. 登录 [GitHub](https://github.com/)，点击右上角 **New repository** 创建一个新仓库（例如 `BD2Wiki-iOS`，公开或私有均可）。
2. 在本项目根目录打开 PowerShell，执行：

```powershell
git init
git add .
git commit -m "Initial commit: BD2Wiki iOS app"
git branch -M main
git remote add origin https://github.com/<你的用户名>/BD2Wiki-iOS.git
git push -u origin main
```

### 第 2 步：下载云端编译生成的 `.ipa`

1. 推送完成后，打开你的 GitHub 仓库页面，点击顶部的 **Actions** 标签页。
2. 等待 **Build Unsigned iOS IPA** 工作流运行完成（通常约 2~3 分钟）。
3. 点进该次运行记录，在底部的 **Artifacts** 区域点击下载 **`BD2Wiki-unsigned-ipa`**，解压后即可得到 `BD2Wiki-unsigned.ipa`。

> **提示**：你也可以在 GitHub Actions 页面随时点击 **Run workflow** 手动触发编译；如果推送 `v1.0.0` 这样的 Git 标签，工作流还会自动创建 GitHub Release 并附带 `.ipa` 文件。

### 第 3 步：安装 `.ipa` 到 iPhone

生成的 `.ipa` 为**无签名安装包**，可通过以下任意常见方式安装到 iPhone：

- **TrollStore（巨魔商店）**：直接导入 `BD2Wiki-unsigned.ipa` 永久安装（需支持的 iOS 版本）。
- **AltStore / SideStore / Sideloadly（个人免费 Apple ID 自签）**：在 Windows 上使用 Sideloadly 或 AltServer 导入 `BD2Wiki-unsigned.ipa` 安装到 iPhone（免费个人账号每 7 天需续签一次）。
- **个人/企业证书签名工具**：使用 ESign / 全能签 / 轻松签等工具签名安装。

---

## 如果你有 Mac（本地 Xcode 编译）

```bash
brew install xcodegen
xcodegen generate
open BD2Wiki.xcodeproj
```

在 Xcode 中选择自己的 Signing Team 后即可直接真机运行或 Archive 导出 `.ipa`。

---

## 免责声明

本应用仅为第三方开源阅读壳工具，不托管任何游戏素材或攻略正文，所有页面与目录数据均实时来源于 [GameKee 棕色尘埃2 Wiki](https://www.gamekee.com/zsca2/)，相关内容版权归原作者及 GameKee 平台所有。
