# M1 核心引擎实现说明

> 状态：In progress  
> 日期：2026-07-14  
> 前置结论：[M0 输入技术可行性报告](m0-feasibility-report.md)

## 1. 当前交付范围

M1 已建立从配置到平台执行的正式代码路径：

```text
config.json
    │ decode + schema validation + backup recovery
    ▼
KeyMapping[]
    │ conflict detection + immutable replacement
    ▼
MacOSEventEngine
    │ synchronous match in CGEventTap callback
    ├── no match / ambiguous / paused ──► pass through
    └── matched ──► suppress original ──► MacOSActionExecutor
```

## 2. 已实现组件

### Core

- `KeyPilotConfiguration`：带 `schemaVersion` 的配置根对象。
- `ConfigurationValidator`：版本、ID、名称、Bundle ID 和 URL 校验。
- `RuleMatcher.Result`：明确区分无匹配、唯一匹配和歧义。
- `ConflictDetector`：确定冲突、应用规则覆盖和已知系统快捷键提示。
- `KeyIdentifier`：F1–F12、字母、数字、方向键及常见控制键。

### Application

- `JSONConfigurationStore`：JSON 编解码、写前校验、临时文件替换、上一版本备份和损坏恢复。
- `MappingEngine`：映射集合与暂停状态的 actor 隔离。
- 平台端口：`EventSource`、`ActionExecuting`、`MappingRepository`。

### macOS

- `MacOSKeyCodeMapper`：语义键与虚拟键码双向转换，标准 F 键会归一化掉硬件 `function` 标志。
- `MacOSEventEngine`：同步读取线程安全规则快照、合成事件旁路、原键抑制、keyUp 配对和 Tap 恢复。
- `MacOSActionExecutor`：发送快捷键、打开应用、打开 HTTP(S) URL。
- `FrontmostApplicationMonitor`：缓存前台应用 Bundle ID，避免回调线程查询 AppKit。
- `MacOSKnownShortcutCatalog`：首批系统快捷键知识库。

## 3. 安全行为

- 配置损坏且备份有效时读取备份；两者都无效时明确报错，不静默覆盖用户文件。
- 规则歧义、引擎暂停、未知键码和未匹配事件一律放行。
- 只有已确认动作的源键才被抑制；对应 keyUp 由状态集合配对处理。
- 所有目标键事件写入 KeyPilot 标记，正式引擎直接放行自己的事件。
- Event Tap 回调不执行文件 I/O、AppKit 查询或阻塞式配置加载。

## 4. 当前验证状态

- `swift build` 已通过。
- M0 真机已验证 F1 拦截、转发、循环防护与自动重复。
- XCTest 测试源已覆盖匹配、冲突、配置校验、备份恢复和键码归一化。
- 当前 Command Line Tools 不包含 XCTest 模块，需安装完整 Xcode 后执行 `swift test`。

## 5. M1 剩余工作

1. 用完整 Xcode 跑通全部测试并修复问题。
2. 增加配置 schema 迁移框架，而不只拒绝未知版本。
3. 为动作执行增加结构化错误和诊断事件。
4. 在 App 生命周期组合配置仓库、前台应用监视器和事件引擎。
5. 通过签名 App 验证权限身份和休眠恢复。

