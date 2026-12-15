# 爽歪了AI键·精简（AIKey Plus LSP / NoBack）

基于 [jumaoli/aikey-plus-lsp](https://github.com/jumaoli/aikey-plus-lsp) v8.6.6 的 LSPosed 分支，**本分支只适配小米 18**。保留 AI 键手势与动作分发，移除全部背屏功能，并在系统「设置 → AI 键」页面加入一个进入本模块设置页的入口。

| 项目 | 值 |
| --- | --- |
| 包名 | `io.github.jumaoli.aikey` |
| 版本 | `8.6.8-noback.1`（versionCode 95） |
| 应用名 | 爽歪了AI键·精简 |
| 最低系统 | Android 11（minSdk 30） |
| 目标系统 | Android 14（targetSdk 34） |
| 运行方式 | LSPosed 钩子，作用域：系统框架；系统设置入口还需要 `com.miui.securitycore` |
| 适配机型 | **仅小米 18**（HyperOS 4 / Android 17） |
| 许可 | MIT（见 [LICENSE](LICENSE)） |

> **适配范围：本分支只适配小米 18。** 其他机型的 AI 键键码、系统框架实现和设置页结构可能不同，未做适配。

## 本分支改了什么

1. **移除全部背屏功能**
   - 删除「背屏」标签页和背屏页面；
   - 删除背屏截图、背屏显示应用、背屏小部件、回到背屏桌面等动作；
   - 删除支付宝付款码/乘车码的背屏参数版本；
   - 删除背屏 display id、自动探测、小部件选择等设置；
   - 删除 `SubScreenHook`、`WidgetActivity`、`WidgetBoard`、相关资源与 shell 动作。
2. **锁屏屏蔽 AI 键**
   - 新增开关「**锁屏屏蔽 AI 键**」，默认关闭；
   - 打开后，在锁屏界面或息屏状态下按下 AI 键会被直接吞掉，不执行手势动作，也不触发系统 AI 键；
   - 钩子里同时检查 `KeyguardManager` 与 `PowerManager.isInteractive()`，覆盖锁屏界面和息屏两种状态。
3. **系统设置入口**
   - 在 `com.miui.securitycore` 的「AI 键」设置页顶部加入「**AI 键多功能设置**」入口；
   - 点击后直接打开本模块设置页；
   - 模块内新增开关「**系统设置里加入口**」，默认开启；
   - 入口通过 `androidx.preference.Preference` 注入，并兼容 `miuix.preference.Preference` / 框架 Preference 回退。
4. **版本与文档**
   - 版本号更新为 `8.6.8-noback.1`；
   - 重写本 README，补充上游来源与实现思路；
   - 保持原包名，方便在卸载上游原版后替换安装。

## 功能

- 单击 / 双击 / 三击 / 长按，四个手势独立映射，阈值可调
- 保留上游的动作库：系统截图（原生/组合键）、录屏、手电筒、桌面、相机、小爱、支付码/乘车码/扫码、静音、勿扰、防窥等
- 「应用 / 自定义」：打开任意应用，或执行任意 root shell 命令
- AI 键键码可配置（默认框架层 keyCode `690`，内核层 `689`）
- 独占 AI 键、按键探测、震动反馈、常驻后台
- 锁屏屏蔽 AI 键（可选开关，默认关闭）
- 系统「设置 → AI 键」页面入口

## 安装与使用

1. 安装 APK。
2. LSPosed 里启用「爽歪了AI键·精简」。
3. 作用域勾选：
   - **系统框架**（`android`）：必需，用于拦截 AI 键和分发动作；
   - **`com.miui.securitycore`**：可选，用于在系统「AI 键」设置页显示模块入口。
4. 重启手机。
5. 打开模块，授予 root（BakaSU / KernelSU / Magisk）。
6. 设置手势，例如：
   - 单击 → 系统功能 → **截图（原生）**
   - 双击 → 系统功能 → 系统录屏
   - 长按 → 系统功能 → 手电筒
7. 点「立即应用」。
8. 需要锁屏时屏蔽 AI 键，打开「**锁屏屏蔽 AI 键**」开关即可。

在系统「设置 → AI 键」页面顶部会看到「AI 键多功能设置」，点击即可进入模块页面。

> 安装时如果提示签名不一致，先卸载之前的「爽歪了AI键」原版再安装。本分支的发布 APK 使用独立签名。

## 来源、许可与实现思路

### 上游来源

- 主项目：[jumaoli/aikey-plus-lsp](https://github.com/jumaoli/aikey-plus-lsp)，本仓库基于其 **v8.6.6** 源码修改。
- 适配范围：本分支只适配小米 18（HyperOS 4 / Android 17）；上游项目曾在小米 18 Pro / OS4.0.27 / Android 17 上实测。
- 原作者：小鞠（酷安 @3576884）；上游致谢：婉彬（酷安 @7789464）。
- AI 键按键逻辑与部分动作实现参考 KernelSU 模块 **aikey_plus v1.1.1**（作者 NekoWannn）。
- 上游背屏功能的启动方式曾参考 Cpek0（乐乐背屏）；本分支已移除背屏功能，但保留对上游作者的致谢。
- 运行环境：LSPosed、Shizuku / Stellar 相关库（见 `libs/`）。
- 许可证：MIT。原始版权声明与修改声明保留在 [LICENSE](LICENSE) 和 [NOTICE](NOTICE)。

### 工作原理

1. LSPosed 模块注册入口为 `io.github.jumaoli.aikey.hook.HookEntry`。
2. 在 `system_server` 中挂钩 `PhoneWindowManager` 和 `MiuiPhoneWindowManager`，拦截经过框架层的 AI 键事件。
3. AI 键在框架层为 keyCode `690`（内核层 `689`），由 `GestureEngine` 判定为单击、双击、三击或长按。
4. 动作分发：
   - `native:<function>`：通过系统 `ShortCutActionsUtils#triggerFunction` 调用 MIUI 原生动作；
   - `am start ...`：由 system_server 直接发 Intent，减少延迟；
   - 其余 shell 动作：回退给 App，用 root shell 执行。
5. 设置保存在 `Settings.System` 的 `aikey_*` 键中，重启 App 后仍可恢复。

### 系统设置入口的实现

- 入口代码在 `src/io/github/jumaoli/aikey/hook/AiKeySettingsInject.java`。
- 当 `com.miui.securitycore` 加载时，钩住系统「AI 键」页面 Fragment 的 `onCreatePreferences`。
- 用反射创建 Preference 并添加到 `PreferenceScreen`，标题「AI 键多功能设置」；
- 点击时通过 Intent 启动 `io.github.jumaoli.aikey/.MainActivity`；
- 受 `Settings.System` 的 `aikey_takeover_page` 控制，对应模块里的「系统设置里加入口」开关。

### 锁屏屏蔽的实现

- 配置项为 `Settings.System` 的 `aikey_block_lock`，对应模块里的「锁屏屏蔽 AI 键」开关；
- 按键进入 `KeyHook.handle()` 后，先用 `KeyguardManager#isKeyguardLocked()` / `isDeviceLocked()` 判断锁屏状态，再用 `PowerManager#isInteractive()` 兜底判断息屏；
- 条件成立时直接拦截 down/up 事件并返回吞掉结果，不把事件交给 `GestureEngine`，也不派发任何动作。

## 构建

需要 JDK 17+ 和 Android SDK（build-tools 与 `platforms/android-*`）。项目不使用 Gradle。

Windows：

```powershell
./build.ps1
./build.ps1 -SkipTests
```

Linux（可选）：

```bash
export ANDROID_HOME=/path/to/android-sdk
export ANDROID_JAR=/path/to/platforms/android-34/android.jar
export AAPT2=/path/to/build-tools/35.0.0/aapt2
export D8=/path/to/build-tools/35.0.0/d8
export ZIPALIGN=/path/to/build-tools/35.0.0/zipalign
export APKSIGNER=/path/to/build-tools/35.0.0/apksigner
./build-linux.sh
```

Linux 脚本也支持用 `JAVA_HOME` 指定 JDK，以及用 `KEYSTORE`、`KEYSTORE_PASS`、`KEY_PASS` 指定签名。

## 已知限制

- 本分支只适配小米 18，其他机型未适配、未验证。
- 基于 HyperOS 4 的系统页面结构进行注入；其他 HyperOS 版本如果 Preference 框架不同，入口可能不显示。
- 系统设置入口需要给 `com.miui.securitycore` 启用 LSPosed 作用域并重启。
- 原生动作是否可用取决于具体机型和 MIUI 裁剪情况。
- 本分支签名与上游原版独立，首次安装需要卸载原版。

## 致谢

- 小鞠、婉彬、NekoWannn、Cpek0 及上游项目的所有贡献者
- LSPosed、Shizuku、Stellar
- 所有在酷安和小米社区分享 HyperOS 输入与系统动作研究的开发者

## 许可证

[MIT](LICENSE)
