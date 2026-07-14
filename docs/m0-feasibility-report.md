# KeyPilot M0 输入技术可行性报告

> 状态：Device validation in progress  
> 日期：2026-07-14  
> 结论：普通应用路线 No-Go；Driver/System Extension 路线待验证

## 1. 测试环境

| 项目 | 实际值 |
|---|---|
| Mac 型号 | 待填写 |
| macOS | 26.5.1 |
| 内置键盘 | 待填写 |
| 外接键盘 | 待填写 |
| Xcode / Swift | 待填写 |
| 探针构建版本 | 本地 M0 |

## 2. 测试结果

| 编号 | 场景 | 预期 | 实际 | 状态 |
|---|---|---|---|---|
| M0-01 | 辅助功能权限授予/拒绝 | 状态明确，拒绝时不拦截 | 已确认授权状态为 `granted`；拒绝/撤销路径待测 | 🟡 |
| M0-02 | 普通字母键 | 收到成对 keyDown/keyUp | 待测 | ⏳ |
| M0-03 | 标准功能键模式 F1–F12 | 收到普通键盘事件 | F1–F4 收到完整事件；F1/keyCode 122 已验证可拦截且未到达终端；F5–F12 待测 | 🟡 |
| M0-04 | 媒体模式亮度键 | 确认实际事件路径 | Session Tap 可见 keyCode 160 但无法阻止亮度；HID Tap 不产生该事件且亮度仍降低 | ✅ |
| M0-05 | 目标键拦截 | 系统/应用不再收到原事件 | 三次 keyCode 0 均被捕获但终端未出现 `a`；其他按键及 Control-C 正常放行 | ✅ |
| M0-06 | 合成事件 | 被目标应用接收 | F1/keyCode 122 成功拦截并转发为 keyCode 0；终端实际收到并显示 `a` | ✅ |
| M0-07 | 循环防护 | synthetic=true 且不递归 | 合成事件均为 `synthetic=true`，只观察到一对事件，无递归 | ✅ |
| M0-08 | 长按与自动重复 | 状态正确且无卡键 | 长按 F1 产生 repeat=true，逐次合成目标事件；松开后停止，共到达终端 7 个 `a`，无卡键 | ✅ |
| M0-09 | 睡眠/唤醒 | Tap 保持或自动恢复 | 待测 | ⏳ |
| M0-10 | 权限撤销/进程退出 | 原始键盘行为立即恢复 | 待测 | ⏳ |
| M0-11 | HID UserKeyMapping F1→F13 | 无需系统功能键设置即可阻止亮度并产生普通键 | 映射成功安装并恢复，但 F1 仍降低亮度且没有 F13 事件 | ❌ |

## 3. 事件样本

只粘贴探针的脱敏输出。不要记录或附加其他按键记录工具产生的文本内容。

```text
Accessibility permission: granted
type=keyDown keyCode=160 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=160 modifiers=function repeat=false synthetic=false
type=keyDown keyCode=177 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=177 modifiers=function repeat=false synthetic=false
type=keyDown keyCode=176 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=176 modifiers=function repeat=false synthetic=false
type=keyDown keyCode=178 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=178 modifiers=function repeat=false synthetic=false

type=keyDown keyCode=122 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=122 modifiers=function repeat=false synthetic=false
type=keyDown keyCode=120 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=120 modifiers=function repeat=false synthetic=false
type=keyDown keyCode=99 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=99 modifiers=function repeat=false synthetic=false
type=keyDown keyCode=118 modifiers=function repeat=false synthetic=false
type=keyUp keyCode=118 modifiers=function repeat=false synthetic=false

Synthetic key posted: keyCode=0
type=keyDown keyCode=0 modifiers=none repeat=false synthetic=true
type=keyUp keyCode=0 modifiers=none repeat=false synthetic=true
```

初步观察：上述事件均能形成完整的按下/释放配对，且探针未输出字符内容。由于本轮未同步记录实体按键顺序，暂不对虚拟键码含义作推断。

媒体模式补测：关闭标准功能键开关后，实体 F1/降低亮度对应 keyCode 160，实体 F2/提高亮度对应 keyCode 177，两者均带 `function` 标志并形成完整按下/释放配对，屏幕亮度也会实际变化。下一步验证拦截事件是否能阻止亮度变化。

Session Tap 拦截：使用 `--intercept-keycode 160` 后探针收到完整事件并返回 nil，但屏幕亮度仍然降低。这表明 `.cgSessionEventTap` 不足以阻止该系统动作；需使用 `.cghidEventTap` 做更早层级的对照测试。

HID Tap 对照：使用 `--hid-tap --intercept-keycode 160` 后，按下降低亮度键没有产生 keyCode 160 日志，屏幕亮度仍然降低。结合 Session Tap 结果，可判定当前设备上的媒体亮度处理不在公开 CGEventTap 可可靠拦截的路径中。

HID UserKeyMapping 对照：在原映射为空的前提下，使用 `hidutil` 临时将 Keyboard F1 usage `0x70000003A` 映射为 F13 usage `0x700000068`。映射成功安装，退出后也成功恢复为 `(null)`；但按实体 F1 时屏幕亮度仍降低，且没有产生 F13 键盘事件。内置媒体模式顶排键绕过 Keyboard Page 的 UserKeyMapping。

合成验证：keyCode 0 的合成事件携带 KeyPilot 标记，监听端只收到一组按下/释放事件，循环防护成立。是否被具体目标应用正确响应将在动作转发测试中继续确认。

端到端重映射：使用 `--remap-keycode 122 0` 后，原始 F1 产生 `synthetic=false` 的 keyCode 122，随后生成 `synthetic=true` 的 keyCode 0 按下/释放事件；终端实际接收并显示 `a`，没有出现递归。监听、拦截、合成和目标应用接收的核心闭环成立。

自动重复：长按 F1 时，首个 keyDown 后连续产生 `repeat=true` 的源事件，每次均映射为完整的目标按下/释放；源 F1 keyUp 后立即停止，终端共接收 7 个 `a`，未观察到卡键或无限重复。

拦截验证：使用 `--intercept-keycode 0` 后，三次实体 A 键产生的事件均进入探针，但未传递为终端文本；Control-C 仍正常结束进程，证明按键过滤没有阻塞无关事件。

功能键验证：系统“将 F1、F2 等键用作标准功能键”开关已确认开启。依次按下 F1–F4 后得到虚拟键码 122、120、99、118，均有完整按下/释放配对。F2 测试期间终端输出了功能键转义序列，说明未拦截事件能够继续到达前台应用。

标准 F1 拦截：开启标准功能键后使用 `--intercept-keycode 122`，探针收到完整 keyDown/keyUp，终端未出现 F1 转义序列，亮度行为不受影响。V1 采用的标准 F1 输入入口成立。

## 4. 已知限制

- 第三方应用全局快捷键无法被完整枚举。
- Fn/媒体行为可能由操作系统、固件或外接键盘实现决定。
- 命令行探针的授权与未来签名 App 的授权记录不是同一发布身份。

## 5. 决策

- **Go**：普通快捷键与标准功能键模式稳定，安全恢复路径成立。
- **Conditional Go**：普通映射稳定，但媒体模式无法直接拦截；产品引导用户开启标准功能键。
- **No-Go**：普通键盘事件也不稳定，或存在无法可靠恢复输入的风险。

最终结论分为两个产品范围：

- **普通应用 + 用户开启标准功能键：Conditional Go**。监听、拦截、转发和恢复链路成立。
- **不修改系统功能键设置，应用开关直接接管/恢复亮度键：No-Go（当前普通应用架构）**。CGEventTap 与 UserKeyMapping 均无法在系统处理前接管内置亮度键。

若坚持第二个产品目标，下一阶段必须验证 HID DriverKit/System Extension 或虚拟 HID 驱动。该方案需要完整 Xcode、签名 App、Apple Developer Team、Apple 授予 DriverKit/HID entitlement，并需要用户批准系统扩展安装。
