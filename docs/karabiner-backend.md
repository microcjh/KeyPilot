# KeyPilot Karabiner 本地后端

> 状态：Implementation ready, installation pending  
> 日期：2026-07-14

## 目标

满足以下本地产品行为：不修改 macOS 标准功能键设置；KeyPilot 开启时在亮度处理之前接管实体 F1 并发送目标快捷键；KeyPilot 关闭时不匹配规则，F1 恢复系统亮度行为。

## 架构

```text
KeyPilot SwiftUI
      │ synchronize managed rules
      ▼
~/.config/karabiner/karabiner.json
      │ watched and reloaded by Karabiner
      ▼
Karabiner keyboard grabber + VirtualHIDDevice
      │
      ├── keypilot_enabled = 1 ──► F1 → target shortcut
      └── keypilot_enabled = 0 ──► normal Karabiner/macOS media behavior
```

## 配置保护

- KeyPilot 只删除和重建 description 以 `[KeyPilot]` 开头的规则。
- 其他 profile、devices、simple modifications 和第三方 complex rules 原样保留。
- 只修改当前 selected profile。
- 每次写入前保留 `karabiner.keypilot-backup.json`。
- 新 JSON 在替换前重新解析校验。
- 总开关通过 `karabiner_cli --set-variables` 修改 `keypilot_enabled`，日常启停不重写配置文件。

## 当前支持

第一阶段将已启用的全局 `sendShortcut` 规则转换为 Karabiner complex modifications。支持 F1–F12、字母、数字、方向键和常见控制键及 Command/Option/Control/Shift/Fn 修饰键。

应用作用域、打开应用和打开 URL 暂不下沉到 Karabiner 后端；这些规则仍需后续设计，避免通过 shell command 引入不必要的安全风险。

## 安装要求

Karabiner-Elements 免费开源，不需要 KeyPilot 开发者加入 Apple 付费计划。首次安装仍需用户在 macOS 中批准：

- 后台项目/特权服务；
- Input Monitoring 或 Accessibility；
- Karabiner VirtualHIDDevice 系统扩展。

这些是 Karabiner 的一次性系统安装要求，不是要求用户修改 F1/F2 功能键设置。

## 验证步骤

1. 安装并首次打开 Karabiner-Elements，完成 Setup 页面所有必需授权。
2. 启动 KeyPilot，确认“Karabiner 后端：已就绪”。
3. 保持 macOS 标准功能键设置关闭。
4. KeyPilot 开启时按 F1：Karabiner 发送 `Fn+F1` 标准功能键，Snipaste 原有 F1 动作执行，亮度不变化。
5. KeyPilot 关闭时按 F1：目标动作不执行，亮度降低。
6. 检查用户原有 Karabiner 规则仍然存在。
