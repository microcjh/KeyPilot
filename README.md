# KeyPilot

KeyPilot 是一个 macOS 菜单栏快捷键管理工具。V1 聚焦于快捷键监听、按应用匹配、冲突提示和安全转发，并为后续 Windows 适配保留平台无关的规则模型。

## 当前阶段

项目目前处于 **M0：输入技术探针**。第一阶段先验证 `CGEventTap`、F1–F12、辅助功能权限、合成事件循环防护和睡眠唤醒恢复，再进入完整菜单栏产品开发。

## 快速开始

```bash
swift build
swift test
swift run KeyPilotProbe
swift run KeyPilotApp
```

构建可双击的 macOS 应用：

```bash
./scripts/build-app.sh
open dist/KeyPilot.app
```

`KeyPilotProbe` 当前只输出工程与权限状态，后续 M0 工作会在 `KeyPilotMacOS` 中加入事件探针。运行键盘监听前需要在“系统设置 → 隐私与安全性 → 辅助功能”中授权。

## 文档

- [V1 技术方案](docs/KeyPilot-V1-技术方案.md)
- [总体架构](docs/architecture.md)
- [项目结构与开发约定](docs/project-structure.md)
- [M0 输入探针操作手册](docs/m0-input-probe-runbook.md)
- [M0 可行性报告](docs/m0-feasibility-report.md)
- [M1 核心引擎实现说明](docs/m1-core-engine.md)
- [M2 菜单栏 MVP 实现说明](docs/m2-menubar-mvp.md)
- [M2 通用映射编辑器](docs/m2-mapping-editor.md)
- [ADR-001：macOS 原生技术路线](docs/adr/001-native-macos-first.md)
- [ADR-002：媒体键需要 HID 系统扩展](docs/adr/002-hid-system-extension-required.md)
- [Karabiner 本地后端](docs/karabiner-backend.md)
- [macOS 应用打包](docs/app-bundle.md)
- [V2 产品与跨平台交付路线](docs/KeyPilot-V2-产品与交付路线.md)

## 安全边界

- 不记录普通文本输入和完整按键历史。
- 配置仅保存在本地。
- 权限缺失或引擎异常时默认放行原始按键。
- 合成事件必须带 KeyPilot 标记，避免递归捕获。
