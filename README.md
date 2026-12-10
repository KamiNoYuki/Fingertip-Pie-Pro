<div align="center">

<h1>指尖派Pro（FingertipPie Pro）</h1>

<p>跨平台 Flutter 校园活动与周课表客户端工程</p>

<p>
  <a href="LICENSE"><img alt="License: Apache-2.0" src="https://img.shields.io/badge/License-Apache--2.0-blue.svg"></a>
  <img alt="Flutter >= 3.50.1" src="https://img.shields.io/badge/Flutter-%3E%3D3.50.1-02569B?logo=flutter&logoColor=white">
  <img alt="Platform: Android | iOS | Windows" src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Windows-C97A16">
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/hero-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/hero-light.png">
  <img alt="指尖派Pro 实机运行界面总览" src="docs/assets/showcase/hero-light.png" width="100%">
</picture>

</div>

**指尖派Pro** 是一个基于 **Flutter + Riverpod + Dio + GoRouter** 构建的跨平台客户端工程，覆盖活动浏览、实时名额/团队校验报名、扫码与定位签到/签退、评价作品提交、重庆移通学院周课表与个人日程管理、成绩与体测概览等完整功能链路。

> [!IMPORTANT]
> 本公开仓库遵循 **代码开源、配置与凭据完全外置** 原则，不包含任何真实后端域名、接口路径文档、加密密钥、私有测试账号或更新签名密钥。仓库内置符合 RFC 2606 规范的占位默认值（`*.example.invalid` 与示例路径 `/api/v1/...`），可直接运行静态分析、单元测试与组件测试；如需连接真实服务，请通过 `--dart-define` 或本地忽略配置文件自行注入。

---

## 界面预览

> 图示均采集自 Android 真机实机界面，展示数据为脱敏演示样本；页面配色会随当前 GitHub 浅色 / 深色主题自动切换。

### 浅色 / 深色双主题对比

<p align="center">
  <img alt="浅色模式与深色模式界面对比" src="docs/assets/showcase/theme-comparison.png" width="100%">
</p>

### 活动发现、详情与预报名

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/feature-activity-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/feature-activity-light.png">
    <img alt="活动广场、活动详情、预报名队列与统一登录实机截图" src="docs/assets/showcase/feature-activity-light.png" width="100%">
  </picture>
</p>

### 周课表、个人中心与积分体测

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/feature-campus-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/feature-campus-light.png">
    <img alt="周课表与日程、个人中心、完满积分与体测成绩实机截图" src="docs/assets/showcase/feature-campus-light.png" width="100%">
  </picture>
</p>

### 扫码定位签到、偏好设置与关于

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/feature-tools-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/feature-tools-light.png">
    <img alt="扫码签到签退、定位签到、偏好与隐私及关于应用实机截图" src="docs/assets/showcase/feature-tools-light.png" width="100%">
  </picture>
</p>

<details>
<summary>展开查看另一套主题的完整 12 页实机截图</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/feature-activity-light.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/feature-activity-dark.png">
    <img alt="另一主题：活动广场、活动详情、预报名队列与统一登录" src="docs/assets/showcase/feature-activity-dark.png" width="100%">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/feature-campus-light.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/feature-campus-dark.png">
    <img alt="另一主题：周课表与日程、个人中心、完满积分与体测成绩" src="docs/assets/showcase/feature-campus-dark.png" width="100%">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/showcase/feature-tools-light.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/showcase/feature-tools-dark.png">
    <img alt="另一主题：扫码签到签退、定位签到、偏好与隐私及关于应用" src="docs/assets/showcase/feature-tools-dark.png" width="100%">
  </picture>
</p>

</details>

---

## 技术栈与架构

- **框架与语言**：Flutter `>=3.50.1` · Dart `^3.14.0`
- **架构分层**：`Feature First + MVVM + Repository`（`presentation -> provider -> repository -> core network/storage`）
- **状态管理**：Flutter Riverpod（`Notifier` / `AsyncNotifier`）
- **网络与安全**：Dio + 统一拦截器（动态 `User-Agent`、时间偏移同步、AES-256-ECB 签名头、HMAC-MD5 课表签名、HMAC-SHA256 更新检查签名）
- **路由与模型**：GoRouter · Freezed · JsonSerializable
- **本地存储**：`flutter_secure_storage`（会话令牌与本地凭据） + `shared_preferences`（应用设置与隐私授权）
- **多端适配**：Android · iOS · Windows Desktop（支持窗口连续缩放响应式布局与安全区适配）

---

## 快速开始

### 1. 获取依赖

```bash
flutter pub get
```

### 2. 配置编译期环境变量（可选，运行真实服务时必填）

仓库已提供脱敏配置模板 [`config/dart_defines.example.json`](config/dart_defines.example.json)：

1. 复制模板为本地私有配置：

   ```bash
   cp config/dart_defines.example.json config/dart_defines.local.json
   ```

2. 按需填写以下 `--dart-define` 变量：
   - **活动服务**：`ACTIVITY_API_BASE_URL`、`ACTIVITY_ALLOWED_HOSTS`、`ACTIVITY_QR_BASE_URL`、`ACTIVITY_QR_ALLOWED_PATHS`、`ACTIVITY_USER_SIGN_KEY`（16/24/32 UTF-8 字节）、`ACTIVITY_QR_CIPHER_KEY`（16/24/32 UTF-8 字节）
   - **课表服务**：`COURSE_API_BASE_URL`、`COURSE_APP_ID`、`COURSE_SIGN_KEY`
   - **辅助配置**：`OPENID_GUIDE_URL`、`UPDATE_CHECK_ENDPOINT`、`CLIENT_SIGN_KEY`（更新服务未配置时应用内检测更新会直接提示「更新服务尚未配置」）、`CONTACT_EMAIL`（留空则隐藏个人邮箱并引导至仓库 Issue）
   - **端点路径覆盖**：`API_PATH_*`（未显式传入时自动回退到 `/api/v1/...` 占位路径）

3. 使用配置文件启动或构建：

   ```bash
   flutter run --dart-define-from-file=config/dart_defines.local.json
   flutter build windows --dart-define-from-file=config/dart_defines.local.json
   flutter build apk --release --dart-define-from-file=config/dart_defines.local.json
   ```

   > 若在 Android 上配置自定义应用签名与本地 Gradle 变量（如 `CLIENT_SIGN_KEY`），请在本地未追踪的 `android/key.properties` 与 `android/local.properties` 中填写。

---

## 质量检查与测试

仓库测试默认运行在内置占位配置下，无需真实网络或外部账号即可全部通过：

```bash
flutter analyze --no-pub
flutter test --no-pub
```

说明：[`dart_test.yaml`](dart_test.yaml) 将金色图测试（`golden` tag）配置为仅在 Linux 环境自动运行，Windows / macOS 下执行 `flutter test` 会自动跳过金色图断言以避免字体光栅化差异。

---

## 开源许可与版权说明

- **源代码**：采用 **Apache License 2.0** 开源（详见 [`LICENSE`](LICENSE)）。
- **字体资产**：内嵌字体 `Noto Sans SC` 遵循 SIL Open Font License 1.1（详见 [`assets/fonts/OFL-NotoSansSC.txt`](assets/fonts/OFL-NotoSansSC.txt)）。
- **品牌名称与图标版权保留**：项目名称（`指尖派Pro` / `FingertipPie Pro`）、包名标识及「朝阳金」吉祥物全套视觉图标（`assets/brand/`、`assets/images/app_logo.png` 及各平台应用图标衍生资源）保留全部版权（All Rights Reserved），未随代码授出商标或二次分发使用许可；基于本项目源码构建并公开分发衍生版本时，请替换为自有品牌名称与图标资产，详见 [`NOTICE`](NOTICE)。
- **免责与合规**：请阅读 [`docs/legal/README.md`](docs/legal/README.md)。
