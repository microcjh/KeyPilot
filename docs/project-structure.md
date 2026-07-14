# 项目结构与开发约定

## 目录结构

```text
KeyPilot/
├── Package.swift
├── README.md
├── Sources/
│   ├── KeyPilotCore/          # 平台无关模型和纯业务逻辑
│   ├── KeyPilotApplication/   # 用例、状态与平台协议
│   ├── KeyPilotMacOS/         # macOS 系统能力适配
│   ├── KeyPilotProbe/         # M0 技术探针入口
│   └── KeyPilotApp/           # 菜单栏应用与生命周期组合根
├── tests/
│   └── KeyPilotCoreTests/
├── app/                       # M2 Xcode App 工程预留
├── docs/
│   ├── adr/                   # 架构决策记录
│   ├── architecture.md
│   └── KeyPilot-V1-技术方案.md
```

## 代码放置规则

- 能在不导入任何平台框架的情况下测试的逻辑放入 `KeyPilotCore`。
- 业务流程依赖系统能力时，在 `KeyPilotApplication` 定义协议，在平台模块实现。
- `CoreGraphics`、`AppKit`、`ApplicationServices` 和 `ServiceManagement` 只出现在 `KeyPilotMacOS` 或 App target。
- M0 实验性代码放在 `KeyPilotProbe`；验证稳定后再下沉到平台模块。
- 每个确定的架构取舍在 `docs/adr` 新增一份 ADR，不在聊天或代码注释中充当长期决策记录。

## 最低质量门槛

提交前至少运行：

```bash
swift build
swift test
```

事件引擎变更还必须完成真机检查：权限拒绝时放行、暂停后放行、合成事件不递归、长按不导致修饰键卡住、休眠唤醒后恢复。

## 命名约定

- Domain 类型使用业务含义，如 `Shortcut`、`KeyMapping`，不使用 `CGKeyCode` 等平台名称。
- 平台实现以平台前缀区分，如 `MacOSEventSource`。
- 协议描述能力，如 `MappingRepository`、`ActionExecuting`。
- 用户配置中的枚举值一经发布视为公开 schema，改名必须提供迁移。
