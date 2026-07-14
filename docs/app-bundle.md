# KeyPilot macOS 应用包

## 构建

```bash
./scripts/build-app.sh
```

输出：

```text
dist/KeyPilot.app
```

该应用可以在 Finder 中双击打开，也可以拖入 `/Applications`。当前使用 ad-hoc 本地签名，适合本机开发和测试，不适合发给其他用户；正式分发仍需 Developer ID 签名与公证。

## 应用结构

```text
KeyPilot.app/
└── Contents/
    ├── Info.plist
    ├── MacOS/KeyPilot
    └── Resources/KeyPilot.icns
```

Bundle ID 为 `com.jhao.keypilot`，版本为 `0.2.0`。应用图标源文件保存在 `Assets/KeyPilotIcon-1024.png`。

## 安装

在 Finder 中将 `dist/KeyPilot.app` 拖到“应用程序”文件夹。之后可以通过启动台、Spotlight 或 `/Applications/KeyPilot.app` 打开，不需要终端。

