# ADR-002：核心媒体键目标需要 HID 系统扩展

- 状态：Proposed / Blocked by prerequisites
- 日期：2026-07-14

## 产品要求

用户不修改 macOS 功能键设置。KeyPilot 开启时，实体 F1 执行用户动作并阻止亮度变化；KeyPilot 关闭时，同一个实体键立即恢复调节亮度。

## 已排除方案

1. `CGEventTap` Session 层能观察媒体 F1（keyCode 160），但返回 nil 后亮度仍变化。
2. `CGEventTap` HID 层看不到该媒体事件，亮度仍变化。
3. `hidutil` / `IOHIDEventSystemClient UserKeyMapping` 将 Keyboard F1 usage 映射到 F13 后，实体媒体 F1 仍降低亮度，也不产生 F13 事件。

因此，内置键盘媒体模式的顶排键处理发生在上述普通应用可控路径之外。

## 决策

停止将“开启标准功能键”包装成满足核心需求的产品方案。保留现有应用层引擎用于普通快捷键，但媒体键接管必须单独采用 HID DriverKit/System Extension 或经过验证的虚拟 HID 驱动架构。

对于仅在本机使用的当前版本，采用 Karabiner-Elements 提供的已签名 VirtualHIDDevice 和键盘抓取服务作为后端。KeyPilot 负责可视化配置和启停变量，不自行分发 DriverKit 扩展，因此不要求项目拥有付费 Apple Developer Team。首次安装 Karabiner 时仍必须完成 macOS 系统批准。

## 前置条件

- 安装完整 Xcode 和 DriverKit SDK。
- Apple Developer Program Team 与明确 Bundle ID。
- 向 Apple 申请所需 DriverKit/HID/System Extension entitlements。
- Host App 与扩展使用同一 Team ID 签名，完成公证和分发验证。
- 用户首次安装时批准系统扩展；产品无法绕过 macOS 的安全确认。

## 下一技术探针

1. 创建最小 Host App + HID DriverKit/System Extension target。
2. 验证能否匹配或在内置键盘事件之前接管顶排媒体键。
3. 验证开启时产生虚拟 F1/目标快捷键，关闭时原始亮度行为恢复。
4. 若 Apple 不允许第三方扩展匹配 Apple 内置键盘，则评估独立虚拟 HID 架构或终止该产品承诺。

## 风险

DriverKit 通常面向硬件设备驱动，是否允许产品匹配 Apple 内置键盘、是否能获得 entitlement，尚未验证。获得虚拟 HID 能力也不自动等于能够阻止原始亮度事件。因此本 ADR 仍为 Proposed，不能把驱动路线表述为已经可行。
