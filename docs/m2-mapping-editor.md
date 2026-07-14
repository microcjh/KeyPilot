# M2 通用映射编辑器

> 状态：Runnable baseline  
> 日期：2026-07-14

## 功能范围

菜单栏面板现已支持创建和编辑通用规则：

- 直接按键录入触发快捷键。
- 目标动作支持发送快捷键、打开应用、打开 HTTP(S) URL 和保持系统默认。
- 作用范围支持全局或指定应用 Bundle ID。
- 可读取当前前台应用的 Bundle ID。
- 保存前显示 blocking、warning 和 informational 三类冲突。
- blocking 冲突禁止保存；warning 允许用户基于提示继续保存。
- 编辑已有规则时保留规则 UUID，避免制造重复记录。

## 录键行为

录键使用应用内 `NSEvent` local monitor，只在用户主动点击“录入快捷键”且编辑窗口处于活动状态时工作。捕获一个 `keyDown` 后立即停止，不维护按键历史，也不写入字符内容。

F1–F12 录入时会去掉系统附带的硬件 `function` 标志，使 UI 录入结果与正式 Event Engine 的归一化语义一致。

## 保存事务

```text
draft
  ├── required-field validation
  ├── configuration schema validation
  ├── conflict detection
  └── blocking? ── yes ──► keep editor open
              └── no  ──► replace runtime snapshot ──► atomic JSON save
```

无效 URL、空 Bundle ID、重复 UUID 或确定性快捷键冲突不会进入运行中的规则集合。

## 后续增强

- 使用应用选择器代替手工填写目标应用 Bundle ID。
- 对系统快捷键 warning 增加明确的“仍然保存”确认。
- 增加规则测试按钮和动作执行结果反馈。
- 支持更多特殊键、键盘布局说明和导入导出。

