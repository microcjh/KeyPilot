# M0 输入技术探针操作手册

> 状态：Ready for device validation  
> 日期：2026-07-14

## 1. 目标

本探针用于确认目标 Mac 上的键盘输入链路，不是正式产品。它只输出事件类型、macOS 虚拟键码、修饰键、重复状态和合成事件标记，不读取或输出用户输入的字符。

## 2. 准备

推荐安装与当前 macOS 匹配的完整 Xcode，并将 Command Line Tools 指向该 Xcode。然后执行：

```bash
swift build
swift run KeyPilotProbe --request-permission
```

在“系统设置 → 隐私与安全性 → 辅助功能”中允许探针使用辅助功能。命令行可执行文件重新构建后，系统可能要求重新授权。

## 3. 基础监听

```bash
swift run KeyPilotProbe --listen
```

依次测试：字母键、带修饰键的组合、F1–F12、长按、内置键盘和外接键盘。使用 `Control-C` 结束。

记录 F1 的 `keyCode`，并分别在以下状态测试：

1. 系统设置开启“将 F1、F2 等键用作标准功能键”。
2. 关闭该设置，让顶排键承担亮度和媒体功能。
3. 如键盘支持，再分别测试按住 Fn/Globe 的情况。

## 4. 合成事件与循环防护

以下命令会在启动两秒后合成 macOS 虚拟键码 `0`（通常是物理 A 键位置）：

```bash
swift run KeyPilotProbe --listen --synthesize-keycode 0
```

预期输出中合成事件包含 `synthetic=true`，且不会触发再次合成。探针使用固定 `eventSourceUserData` 标记识别自己的事件。

## 5. 拦截实验

先从基础监听中确认目标键码，再运行：

```bash
swift run KeyPilotProbe --intercept-keycode <code>
```

该模式会同时拦截目标键的 `keyDown` 和 `keyUp`。不要从未确认的修饰键开始测试。发生异常时立即使用 `Control-C` 退出；探针进程退出后 Event Tap 会随进程释放。

## 6. 恢复验证

- 长时间保持探针运行，观察是否出现 `tapDisabledByTimeout`。
- 睡眠再唤醒，确认后续按键仍有输出。
- 锁屏再解锁，确认监听恢复。
- 撤销辅助功能权限，确认探针无法继续拦截，不影响系统原始输入。

探针收到 Tap 禁用通知后会尝试立即重新启用，并输出对应事件类型。

## 7. 通过标准

- 普通按键和标准功能键模式下的 F1–F12 可稳定收到 `keyDown/keyUp`。
- 选择性拦截不会造成按键或修饰键卡住。
- 合成事件带标记且没有递归。
- 睡眠唤醒后监听继续工作，或能可靠自动恢复。
- 任一错误路径都不会永久改变键盘行为。

测试结果填写到 [M0 可行性报告](m0-feasibility-report.md)。

