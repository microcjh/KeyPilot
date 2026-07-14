# M2 菜单栏 MVP 实现说明

> 状态：Runnable baseline  
> 日期：2026-07-14

## 1. 启动

```bash
swift build
swift run KeyPilotApp
```

应用以菜单栏图标运行，没有普通 Dock 主窗口。首次启动后需要为当前构建产物授予辅助功能权限；开发期重新构建可能导致系统重新识别授权身份。

## 2. 当前能力

- 展示辅助功能授权状态，并提供请求和重新检查入口。
- 从 Application Support 加载版本化 JSON 配置。
- 启动前台应用监视和正式 macOS Event Engine。
- 显示映射列表、启用/停用和删除规则。
- 一键暂停全部映射。
- 添加 `F1 → Control-Option-A` 的 Snipaste 示例。
- 录入、创建和编辑通用快捷键规则。
- 配置发送快捷键、打开应用、打开 URL 和保持默认动作。
- 配置全局或指定应用作用域，并实时显示冲突结果。
- 添加示例前运行确定性冲突检查。
- 设置页展示功能键平台限制、权限状态和本地隐私说明。
- 提供打开 macOS 键盘设置的入口。

## 3. 生命周期

```text
MenuBarExtra appears
        │
        ▼
AppModel.startIfNeeded()
        ├── load and validate config
        ├── replace engine mappings
        ├── start frontmost-app monitor
        ├── check accessibility permission
        └── start event tap when permitted
```

映射变更会先更新内存规则快照，再写入配置仓库。保存失败会显示错误，但不会在事件回调线程执行文件操作。

暂停映射时正式 Event Tap 会被直接禁用，而不只是在回调中选择放行。这保证暂停状态下 KeyPilot 完全不参与键盘事件链；恢复映射时再重新启用 Tap。

## 4. 当前边界

- 目前是 Swift Package 可执行程序，尚未生成签名 `.app`、图标、Info.plist 和发布配置。
- 录键和基础编辑器已具备，应用选择器、测试动作和高级确认流程仍待完善。
- 暂停状态以当前运行会话为主。
- 权限引导尚未检测系统设置返回事件，用户需要点击“重新检查并启动”。
- 测试 target 需要完整 Xcode 提供 XCTest。

## 5. 下一迭代

1. 建立正式 Xcode App 工程、Bundle ID、签名和权限身份。
2. 实现录键控件和添加/编辑规则表单。
3. 在表单中展示 blocking/warning/informational 冲突。
4. 增加导入导出和诊断状态。
5. 进行签名 App 的权限、睡眠唤醒和登录启动回归。
