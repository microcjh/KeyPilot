# KeyPilot V2 产品与交付路线

> 状态：Accepted direction  
> 日期：2026-07-14

## 1. 终极目标

普通用户拿到对应系统的安装包后，通过图形界面完成安装和首次授权，不使用终端，不手工编辑配置，也不需要理解底层键码或 Bundle ID。

```text
macOS:  KeyPilot.dmg / KeyPilot.pkg → KeyPilot.app
Windows: KeyPilot-Setup.exe         → KeyPilot.exe
```

两个平台共用产品概念、规则 schema、预设和交互流程；输入拦截、软件发现、安装和权限使用各自的平台实现。

## 2. 添加映射的新流程

旧版技术表单（动作类型、Bundle ID、URL、作用域）不再作为默认入口。默认向导调整为：

1. 选择软件：显示已安装和最近使用的软件。
2. 选择功能：展示自动发现的菜单命令、应用预设和已有快捷键。
3. 按下触发键：例如实体 F1。
4. 冲突检查：用普通语言说明影响。
5. 保存并立即测试。

“高级设置”才展示 Bundle ID、原始目标组合键、URL 和作用域等技术字段。

## 3. 快捷键自动发现能力

### macOS

可实现：

- 扫描已安装 `.app` 和正在运行的应用。
- 通过 Accessibility API 读取支持该接口的应用菜单树。
- 从菜单项读取命令名称、主键和修饰键。
- 结合 KeyPilot 内置预设库补充 Snipaste、IDE、截图和录屏软件。

无法保证：

- 枚举应用没有暴露在菜单中的内部动作。
- 查询所有第三方后台程序注册的全局快捷键。
- 读取不支持 Accessibility 或使用自绘菜单的应用。

因此 UI 必须标注来源：`应用菜单`、`KeyPilot 预设`、`用户自定义`，并保留手工录入作为兜底。

### Windows

使用已安装应用清单、UI Automation 可见菜单/命令、KeyPilot 预设和用户自定义组合。与 macOS 相同，不承诺枚举所有第三方全局热键。

## 4. 规则开关

- 新建规则默认开启。
- 主窗口每条规则必须有独立开关。
- 关闭单条规则后立即从平台后端移除或停止匹配。
- 全局总开关用于临时暂停全部规则。
- UI 必须同时显示“全局暂停”和“规则关闭”的不同状态。

## 5. macOS 安装体验

KeyPilot 主应用可以携带或按需下载经过固定版本校验的 Karabiner 安装包，并在首次启动向导中发起安装。macOS 仍会要求用户批准后台服务、输入权限和系统扩展；KeyPilot 不能静默绕过这些安全确认。

对外分发要做到普通用户双击即开，还需要 Developer ID 签名和 Apple 公证。没有付费开发者账号时只能提供本地/ad-hoc 构建，其他 Mac 可能需要右键打开且信任体验不稳定。

## 6. Windows 架构

```text
Shared rule schema + presets
              │
        Windows desktop UI
              │
        Windows input backend
        ├── WH_KEYBOARD_LL
        ├── SendInput
        ├── foreground process detection
        └── vendor/firmware fallback detection
```

`WH_KEYBOARD_LL` 可以在事件到达目标线程前监视并通过非零返回值抑制普通键盘事件；合成目标输入使用 `SendInput`。笔记本亮度键若由固件或厂商服务提前处理，仍需在 Windows 真机上验证，不能仅凭普通键盘 Hook 承诺覆盖所有型号。

## 7. 分阶段交付

### V2-A：macOS 产品化

- 简化映射向导。
- 应用选择器和菜单快捷键扫描。
- 规则独立开关、编辑、删除和测试。
- Karabiner 首次安装向导与健康检查。
- 可重复构建 `.app`，后续补 Developer ID、公证和 DMG。

### V2-B：共享资产

- 冻结跨平台配置 schema。
- 建立应用预设仓库和版本机制。
- 抽离发现结果、冲突信息和诊断格式。

### V2-C：Windows MVP

- Windows 输入技术探针。
- Windows 后端和系统托盘 UI。
- MSI/Setup.exe 安装与卸载。
- 至少覆盖两台不同厂商笔记本。

## 8. 验收原则

- 普通用户不接触终端和原始 JSON。
- 添加常见软件映射不超过四步。
- 已添加规则可在主界面即时启停。
- 平台后端缺失或异常时明确说明，不显示虚假的“正在运行”。
- 安装包不会覆盖用户已有 Karabiner 或 KeyPilot 配置。
- 明确区分已验证设备能力与理论支持范围。

