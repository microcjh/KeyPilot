# KeyPilot 总体架构（初版）

> 状态：Architecture Baseline 0.1  
> 更新日期：2026-07-14  
> 依据：[KeyPilot V1 技术方案](KeyPilot-V1-技术方案.md)

## 1. 架构目标

架构优先解决四个问题：键盘事件处理必须安全且低延迟；业务规则不依赖 macOS 键码；权限或配置异常时必须退化为原键放行；Windows 后续可以复用规则 schema 和匹配语义。

## 2. 分层与依赖

```text
┌──────────────────────────────────────────┐
│ KeyPilotApp / KeyPilotProbe              │  组合根、菜单栏 UI、生命周期
├──────────────────────────────────────────┤
│ KeyPilotApplication                      │  用例、引擎状态、动作编排
├──────────────────────────────────────────┤
│ KeyPilotCore                             │  规则模型、匹配、冲突、schema
├─────────────────────┬────────────────────┤
│ KeyPilotMacOS       │ Future Windows     │  事件、权限、键码、系统动作
└─────────────────────┴────────────────────┘
```

依赖只允许从上向下：`Core` 不导入 AppKit/CoreGraphics，`Application` 通过协议使用平台能力，平台模块实现协议。UI 不直接读写配置文件或操作 `CGEventTap`。

## 3. 模块职责

| 模块 | 当前职责 | 下一阶段内容 |
|---|---|---|
| `KeyPilotCore` | 平台无关模型、规则匹配 | 冲突检测、schema 迁移、校验 |
| `KeyPilotApplication` | 映射状态、暂停状态、平台端口 | 动作编排、配置用例、诊断状态 |
| `KeyPilotMacOS` | 辅助功能权限、macOS 常量 | Event Tap、键码转换、动作执行 |
| `KeyPilotProbe` | M0 命令行探针入口 | 事件观测、合成与恢复实验 |
| `KeyPilotApp`（M2） | 菜单栏和设置 UI | 录键、规则编辑、权限引导 |

## 4. 运行时事件流

```text
macOS keyboard event
        │
        ▼
CGEventTap callback ── synthetic marker? ── yes ──► pass through
        │ no
        ▼
native keycode normalization
        │
        ▼
immutable compiled rule snapshot
        │
        ├── no match / paused / error ─────────────► pass through
        │
        ▼
matched action ──► suppress original ──► action executor
                                           │
                                           └── generated event + marker
```

Event Tap 回调只做事件标准化、读取规则快照和返回“放行/拦截”结果。文件 I/O、日志落盘、前台应用查询和 UI 更新不得在回调中执行。

## 5. 并发模型

- UI 与生命周期在 `MainActor`。
- 映射编辑和配置加载由 `MappingEngine` actor 串行管理。
- Event Tap 使用系统回调线程，并读取预编译的不可变规则快照。
- 配置变化先在后台编译，完成后原子替换快照。
- Action Executor 使用独立串行队列，确保修饰键与普通键的按下/释放有序。

当前骨架中的 actor 是业务状态原型。M0 实现 Event Tap 时，需要单独增加适合同步回调读取的原子快照，不能在回调中 `await` actor。

## 6. 数据与配置

稳定版配置路径：

```text
~/Library/Application Support/KeyPilot/
├── config.json
├── config.backup.json
└── diagnostics/
```

顶层配置包含 `schemaVersion`、`mappings` 和非敏感设置。所有按键使用 `KeyIdentifier` 语义值存储，macOS 虚拟键码仅存在于 `KeyPilotMacOS`。保存流程为编码 → 临时文件 → 校验 → 原子替换 → 更新备份。

## 7. 失败与安全策略

- 权限缺失、规则歧义、配置损坏、事件引擎未就绪：原事件放行。
- 合成事件携带固定 `eventSourceUserData`，监听器识别后直接放行。
- Event Tap 被系统禁用时尝试有限次数恢复，持续失败则暂停引擎并通知 UI。
- `keyDown` 已被拦截后，必须跟踪并正确处理对应 `keyUp`，避免按键卡住。
- 日志不记录可还原用户文本的字符序列。

## 8. M0 技术探针边界

M0 只验证输入链路，不承诺产品体验。交付物包括：权限状态、F1 与媒体模式事件样本、拦截结果、合成事件循环防护、Tap 自动恢复和真机结论。探针代码验证完成后再决定哪些部分进入正式平台模块。

### 8.1 已验证的平台边界（2026-07-14）

在 MacBook Air、macOS 26.5.1 上，标准功能键模式的 F1–F4 能作为普通键盘事件监听和拦截。媒体模式的亮度键在 Session Tap 可被观察但无法阻止系统亮度变化，在 HID Tap 则未观察到对应事件；HID UserKeyMapping 也无法改变该内置媒体键路径。若产品坚持不修改系统设置，当前普通应用架构为 No-Go，必须进入独立的 HID 系统扩展可行性验证。

端到端探针已验证 F1/keyCode 122 可以被拦截并合成为带 KeyPilot 标记的 keyCode 0，前台终端能收到目标字符且监听器不递归。由此确认“事件监听 → 规则命中 → 原键抑制 → 动作合成”的主链路可行。

## 9. 演进顺序

1. M0：实现并验证 macOS 输入探针。
2. M1：补齐配置仓库、冲突检测、动作执行与核心测试。
3. M2：增加 `KeyPilotApp` 菜单栏 target 和规则编辑 UI。
4. M3：预设、导入导出、登录启动、诊断包和发布验证。
