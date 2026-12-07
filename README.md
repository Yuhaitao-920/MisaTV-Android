# MisaTV 手机版（Flutter + Media3）

基于 [yagami-hue/MisaTV](https://github.com/yagami-hue/MisaTV) 的 TVBox / CatVod 站源协议，用 **Flutter** 重新实现的安卓**手机**客户端。播放器使用原生 **Media3 ExoPlayer 1.11.1**（当前最新稳定版），通过 PlatformView + MethodChannel 与 Flutter 通信。

本仓库不内置任何影视资源、解析接口或直播源，所有订阅由用户自行导入。

## 技术栈

| 项目 | 版本 |
| --- | --- |
| Flutter | 3.50.2（稳定版） |
| Dart | 3.x |
| Media3 ExoPlayer | 1.11.1 |
| 配置管理 | Provider |
| 本地存储 | SharedPreferences |

## 功能

- **订阅导入**：TVBox / CatVod JSON，支持 URL 与粘贴文本，兼容多仓数组、`sites` / `site` 字段。
- **站点管理**：启用 / 停用、删除、切换当前站点。
- **首页**：分类筛选、海报流、分页加载；兼容 CMS type 1 / 4（JSON）与 type 0（XML）。
- **聚合搜索**：多站点并发搜索、按名称 + 年份去重、搜索历史。
- **详情选集**：多线路（`$$$` 分隔）、选集列表、简介 / 演员 / 导演、收藏。
- **播放器**：Media3 ExoPlayer，HLS / MP4、播放 / 暂停、±10 秒、拖动进度、倍速、选集、全屏、双击快进快退、画中画、播放进度记忆、自动连播、历史记录。
- **本地数据**：收藏、历史、播放进度、设置、搜索历史保存在应用私有存储，支持备份导出 / 恢复。
- **手机适配**：Material 3 底部导航、竖屏优先、播放器横屏沉浸模式、浅色 / 深色 / 跟随系统主题。

## 构建

GitHub Actions 在推送到 `main` 时自动构建，上传 `MisaTV-Android-apk` 产物（含可直接安装的 `app-release.apk`）。

本地构建需要 Flutter 3.50.2 与 Android SDK：

```bash
flutter pub get
flutter build apk --release
```

## 说明

本项目为个人学习 / 研究性质的开源实现，与 TVBox、CatVod 及任何第三方站点无隶属关系。软件本身不提供、不存储、不推送任何影视内容；用户自行导入的第三方源及其合法性由用户自行负责。站源协议参考上游项目 [yagami-hue/MisaTV](https://github.com/yagami-hue/MisaTV)，特此致谢。
