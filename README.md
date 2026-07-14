<div align="center">
  <img src="Assets/KeyPilotIcon-1024.png" width="150" alt="KeyPilot app icon">

  # KeyPilot

  **把 Mac 功能键变成你的效率控制台。**

  在一个清晰的桌面界面里，将 F1–F12 映射为截图、启动应用或任意快捷键；关闭映射后，亮度等系统功能立即恢复。

  [![macOS](https://img.shields.io/badge/macOS-13%2B-111827?style=for-the-badge&logo=apple&logoColor=white)](#系统要求)
  [![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=for-the-badge&logo=swift&logoColor=white)](Package.swift)
  [![Build](https://img.shields.io/badge/build-passing-22C55E?style=for-the-badge)](#本地验证)
  [![License](https://img.shields.io/badge/license-TBD-64748B?style=for-the-badge)](#项目状态)

  [功能亮点](#为什么是-keypilot) · [快速开始](#快速开始) · [工作原理](#工作原理) · [开发文档](#开发文档)
</div>

---

## 为什么是 KeyPilot

macOS 的功能键同时承担亮度、媒体控制和标准 F 键职责。常规快捷键工具能“看到”按键，却不一定能阻止系统先调节亮度。KeyPilot 将复杂的底层处理封装成一个简单开关。

| 能力 | 使用体验 | 当前状态 |
| --- | --- | :---: |
| **功能键映射** | 直接选择 F1–F12，无需依赖键盘录制是否识别媒体键 | ✅ |
| **一键启停** | 开启时执行自定义动作，关闭时恢复亮度等系统默认行为 | ✅ |
| **独立规则开关** | 每条映射可单独开启、编辑或删除 | ✅ |
| **Snipaste 预设** | 一键创建 F1 截图映射 | ✅ |
| **本地持久化** | 规则保存在本机，并保留上一版配置备份 | ✅ |
| **应用快捷键发现** | 从应用菜单提取可用快捷键并自动推荐 | 🚧 |
| **Windows 版本** | 统一产品体验，使用 Windows 原生键盘后端 | 🗺️ |

## 体验原则

- **不用修改系统 F 键偏好。** 映射行为由 KeyPilot 控制。
- **关闭即恢复。** 总开关关闭后不接管功能键。
- **默认安全。** 引擎不可用时不应吞掉原始按键。
- **隐私优先。** 不记录输入字符，也不上传按键历史。
- **规则可解释。** 触发键、目标动作和启用状态始终可见。

## 快速开始

### 直接运行源码

```bash
git clone https://github.com/microcjh/KeyPilot.git
cd KeyPilot
swift run KeyPilotApp
```

### 构建可双击的 macOS 应用

```bash
./scripts/build-app.sh
open dist/KeyPilot.app
```

构建完成后，可以把 `dist/KeyPilot.app` 拖入“应用程序”目录，之后像普通 Mac 软件一样从启动台打开。

> [!IMPORTANT]
> 当前版本使用 Karabiner-Elements 作为功能键底层引擎。首次使用需要安装并完成 macOS 要求的系统扩展授权；后续目标是由 KeyPilot 提供引导式安装流程。

## 第一个映射

以 **F1 → Snipaste 截图** 为例：

1. 启动 KeyPilot，并确认键盘引擎状态正常。
2. 点击“添加 Snipaste 示例”，或在“添加映射”中选择 F1。
3. 打开该规则右侧的开关。
4. 打开顶部“启用映射”总开关。
5. 按物理 F1：执行截图；关闭总开关后，F1 恢复系统亮度功能。

## 工作原理

```mermaid
flowchart LR
    A["物理键盘<br/>F1–F12"] --> B["Karabiner<br/>键盘事件接管"]
    B --> C{"KeyPilot<br/>映射已开启?"}
    C -- 是 --> D["规则匹配<br/>全局 / 指定应用"]
    D --> E["发送目标快捷键<br/>或执行动作"]
    C -- 否 --> F["恢复系统默认行为<br/>亮度 / 媒体控制"]
```

KeyPilot 将产品界面、规则模型和平台键盘后端分离。SwiftUI 负责配置体验，平台无关核心负责规则与冲突检测，macOS 后端只同步 KeyPilot 自己管理的 Karabiner 规则，不覆盖用户已有配置。

### 架构分层

| 模块 | 职责 |
| --- | --- |
| `KeyPilotApp` | SwiftUI 主窗口、菜单栏、映射编辑器和状态反馈 |
| `KeyPilotCore` | 快捷键模型、规则匹配、冲突检测和配置校验 |
| `KeyPilotApplication` | 配置仓库、映射引擎及应用服务协议 |
| `KeyPilotMacOS` | macOS 权限、事件处理与 Karabiner 后端 |
| `KeyPilotProbe` | 输入事件、合成事件和 HID 可行性诊断工具 |

## 系统要求

| 项目 | 要求 |
| --- | --- |
| 操作系统 | macOS 13 或更高版本 |
| 架构 | Apple Silicon / Intel（源码构建） |
| 开发环境 | Swift 5.9 或更高版本 |
| 键盘后端 | Karabiner-Elements 16.x |
| 权限 | 根据功能需要启用辅助功能与系统扩展 |

## 本地验证

```bash
swift build
swift test
```

需要检查底层键盘事件时：

```bash
swift run KeyPilotProbe --listen
```

探针只输出事件类型、键码、修饰键和合成标记，不输出用户实际输入的字符。

## 项目结构

```text
KeyPilot/
├── Assets/                 # 应用图标与品牌资源
├── Sources/
│   ├── KeyPilotApp/        # SwiftUI 桌面应用
│   ├── KeyPilotCore/       # 平台无关领域模型
│   ├── KeyPilotApplication/# 应用服务与持久化
│   ├── KeyPilotMacOS/      # macOS 平台实现
│   └── KeyPilotProbe/      # 输入技术探针
├── tests/                  # 单元测试
├── packaging/              # App Bundle 元数据
├── scripts/                # 构建与打包脚本
└── docs/                   # 架构、里程碑与决策记录
```

## 开发文档

- [总体架构](docs/architecture.md)
- [V1 技术方案](docs/KeyPilot-V1-技术方案.md)
- [V2 产品与跨平台交付路线](docs/KeyPilot-V2-产品与交付路线.md)
- [项目结构与开发约定](docs/project-structure.md)
- [Karabiner 本地后端](docs/karabiner-backend.md)
- [M0 可行性报告](docs/m0-feasibility-report.md)
- [M1 核心引擎](docs/m1-core-engine.md)
- [M2 菜单栏 MVP](docs/m2-menubar-mvp.md)
- [M2 通用映射编辑器](docs/m2-mapping-editor.md)
- [ADR-002：媒体键需要 HID 系统扩展](docs/adr/002-hid-system-extension-required.md)
- [macOS 应用打包](docs/app-bundle.md)

## 路线图

- [x] 证明功能键监听、拦截和合成事件链路
- [x] SwiftUI 桌面应用与菜单栏常驻
- [x] 可持久化的映射编辑器与规则独立开关
- [x] Karabiner 规则隔离、备份和启停同步
- [ ] 应用选择器与菜单快捷键自动发现
- [ ] 首次运行安装向导和统一权限检查
- [ ] Developer ID 签名、公证与可下载安装包
- [ ] Windows 原生后端与安装程序

## 项目状态

KeyPilot 目前处于 **macOS 原型验证 / MVP 阶段**。核心交互和功能键技术路线已经打通，但尚未作为面向普通用户的签名发行版发布。

欢迎通过 [Issues](https://github.com/microcjh/KeyPilot/issues) 提交使用反馈、兼容性问题和功能建议。

---

<div align="center">
  <sub>Built with Swift, SwiftUI and a stubborn refusal to waste good function keys.</sub>
</div>
