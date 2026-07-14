# ADR-001：macOS 原生优先

- 状态：Accepted
- 日期：2026-07-14

## 背景

KeyPilot V1 的主要不确定性来自 macOS 键盘事件、辅助功能权限、媒体键和应用生命周期，而不是界面跨平台复用。

## 决策

首版采用 Swift 6、SwiftUI/AppKit 和 CoreGraphics 实现 macOS 客户端。规则模型与配置 schema 保持平台无关；Windows 后续实现独立平台适配层，不在 V1 引入 Electron、Flutter 或共享 UI 框架。

## 结果

正面影响：减少跨语言桥接和签名打包复杂度，可直接使用 Apple 输入与权限 API。代价：Windows UI 与输入层需要单独实现；跨平台复用集中在规则语义、配置格式和测试用例，而不是二进制代码。

## 复审条件

当 macOS MVP 完成且 Windows 被正式排入路线图时，基于实际共享比例、团队能力和发布要求重新评估 UI 技术栈。

