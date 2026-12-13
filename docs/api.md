# ProHUD 4.1.0 公开 API 与定制

以下示例使用 `import ProHUD`，在主执行器调用。新建展示有两个常见入口。Provider 适合一次调用完成配置与展示。需要先持有对象、延迟显示或嵌入页面时可直接构造 Target。

```swift
import ProHUD

@MainActor
func showExamples() {
    Capsule(.bottom.message("麦克风已打开").queuedPush(true))
    Toast("草稿已保存")

    let confirmation = AlertTarget(.message("确定结束录制？"))
    confirmation.add(action: "继续录制", style: .gray)
    confirmation.add(action: "结束", style: .destructive) { alert in
        alert.pop()
    }
    confirmation.push()

    Sheet { sheet in
        sheet.add(title: "导出录音")
        sheet.add(message: "选择导出格式")
        sheet.add(action: "完成")
        sheet.onTappedBackground { panel in panel.pop() }
    }
}
```

## 标识、查找与更新

| 用途 | 4.1.0 入口及边界 |
| --- | --- |
| 更新已有通知，缺失时创建 | Capsule、Alert、Toast 可用带 `identifier` 的 ViewModel 构造 Provider。找到时更新查找结果的最后一项。初次创建通过主执行器 Task 调度。 |
| 只更新已有实例 | `CapsuleManager.find`、`AlertManager.find`、`ToastManager.find`、`Sheet.find` 返回数组。有更新闭包时逐项调用。范围可跨场景。Capsule 另支持 `find(position:)`。 |
| 面板去重 | `Sheet.lazyPush(identifier:handler:onExists:)` 更新已有面板或创建。命中时优先执行 onExists。若反复执行追加控件的 handler，需要注意按钮会重复。 |
| 作用域 | ViewModel 的 `identifier()` 与 Sheet.lazyPush 省略 id 时生成文件名加行号。业务上同一操作由多个调用点发起时宜使用显式业务 id。 |
| 刷新 | 有 Target 时可改内容后调用 `reloadData()`。Alert 文本可用 `reloadTextStack()`。三个模型驱动组件有 `vm(_:)`、`vm(handler:)` 和 `reloadData(handler:)`，Sheet 有 `update(handler:)`。 |

```swift
@MainActor
func finishDownload() {
    ToastManager.find(identifier: "download") { toast in
        toast.vm = .success(2).message("下载完成")
    }
}
```

4.1.0 的 `BaseViewModel` 提供 title、message、icon、iconURL、tintColor、rotation、duration、progress 和 identifier。内置 loading、success、warning、error、failure 预设及带时长形式，failure 转发到 error。可用 `progress(_:)` 推送进度，或 `countdown(seconds:onUpdate:onCompletion:)` 驱动倒计时。[模型与预设](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/BaseViewModel.swift)

## 团队设计系统如何接入

| 定制层次 | 旧项目提供的能力 |
| --- | --- |
| 组件默认值 | 四个具体 Configuration 各有 `global { … }`，保存一个配置闭包，在后续新建配置对象时调用。再次设置会替换旧闭包。具体实例可经 `target.config` 覆盖。CommonConfiguration 的 isEnabled 和 enablePrint 是共享静态开关。 |
| 样式 | 卡片尺寸、内外边距、圆角、主题色、图标大小。标题、正文、按钮、栈的定制回调。卡片背景层与 Alert/Sheet 的整窗遮罩。Capsule 可替换入场和退场动画，调用方负责通知动画完成。 |
| 行为 | Action 有标识、标题、样式和可选 handler。样式为 tinted、gray、destructive、filled、light、plain。未提供 handler 的按钮默认 pop。提供后由闭包决定是否关闭。 |
| 动态控件 | Alert、Sheet、Toast 提供 add、insert、button(for:)、update、remove，支持按标识或全部处理。可追加自定义 UIView 和间距，或用 `set(customView:)` 接管卡片内容并提供尺寸约束。旧实现的查找边界见[回归与排障](verification.md)。 |
| 完整布局 | 配置的 `reloadData` 闭包接收控制器，返回 true 代表调用方已完成布局，返回 false 继续默认布局。可按实例 id 逐步替换。 |
| 网络与动效 | `customWebImage` 可接入团队图片加载器。默认下载 UIImage 后在主线程赋值。LoadingAnimation 使用图标旋转和进度环，主题回调可调整图标及文字排版。 |
| 扩展方式 | 可扩展 ViewModel 工厂方法、组装 Provider 或继承可重写的 Target。Demo 中的 TestToast 和 GradientCapsule 是保留业务判断、自绘外观的样本。 |

[公共配置](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/Configuration.swift) · [按钮模型](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/Action.swift) · [布局协议](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Protocols/ConvenienceLayout.swift)

### 迁往 Cast

应用级 `CastPresenter.defaultConfiguration.register`、宿主级 `presenter.configuration.register` 承接 4.1.0 的集中布局选择。模板可消费 CastContent 或自有 Swift 类型。普通模型的显式构造、短调用和显式转换共享同一套匹配规则。单独一条的整卡和附加控件分别使用 `card:` 与 `accessory:`。[公开入口和迁移示例](../README.md#团队集中定制)

## 对照旧 README 与 Wiki

| 旧示例或注释 | 4.1.0 可核对的行为 |
| --- | --- |
| `Toast(...).push()` | `Toast(...)` 作为 Provider 已安排展示。手动调用的形式是 `ToastTarget(...).push()`。 |
| `Toast.lazyPush`、`Alert.find` | 这两类使用 ViewModel 标识和各自的 Manager.find。SheetProvider 本身实现 lazyPush 和 find。 |
| `Alert.Configuration.shared` | 该版公开配置入口为 `AlertConfiguration.global`。 |
| `duration(0)` 常驻 | 计时路径对非正值约 0.01 秒后请求关闭。`nil` 的含义由组件决定。Sheet 默认展示路径没有启动该计时器。 |
| `.loading` 一定常驻。`.note` 等可直接使用 | 旧版 loading 只设置风车与旋转，时长仍按组件计算。note 等业务预设的定义在 PHDemo 中。 |
| 给 Sheet 构造器传第二个背景回调 | 在 `Sheet { sheet in … }` 中对 Target 调用 `sheet.onTappedBackground { … }`。 |

[ToastProvider](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastProvider.swift) · [SheetProvider](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetProvider.swift) · [旧版 Wiki](https://xaoxuu.com/wiki/prohud/)
