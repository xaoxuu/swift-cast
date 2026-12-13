# Cast

**CAST** · Capsule, Alert, Sheet, Toast

A Swift HUD toolkit for tailoring Capsule, Alert, Sheet, and Toast to your team’s design system.

Cast 使用 SwiftUI 渲染浮层，Sheet 通过系统原生容器呈现，Swift 包零第三方依赖。浮层默认按发起窗口的安全区定位。iOS、iPadOS 和 Mac Catalyst 上，SwiftUI 与 UIKit 共用所属场景的独立浮层窗口，可覆盖导航栏和分栏。

| 组件 | 调用方想表达的事 |
| --- | --- |
| **C**apsule · 状态胶囊 | 某个短状态发生变化，例如录制已经开始。同一位置可能需要覆盖或排队。 |
| **A**lert · 弹窗 | 当前任务需要用户确认、选择，或等待一个结果。 |
| **S**heet · 操作面板 | 临时展开一组操作、说明或自定义控件，完成后返回当前页面。 |
| **T**oast · 通知横幅 | 告知一个事件，例如同步完成。多条消息可同时可见，页面仍可操作。 |

## 运行示例

打开 **Guideline**，选择同名 scheme 和运行设备，按 ⌘R。首页从 Capsule 开始。左右滑动卡片区或点页签可切换 Alert、Sheet、Toast。选好卡片参数后，点「运行」体验效果，点「代码」查看对应示例或完整 Swift 文件。要体验从右到左的界面，可在 Xcode 中将 Guideline 的 App Language 设为 Arabic。[示例导览](examples/README.md) · [Guideline 工程](examples/Guideline/Guideline.xcodeproj)

**Usage_Rela** 是 iPhone 和 iPad 上的团队定制示例。首页按四种组件列出九个直播场景。点行标题直接体验，点右侧代码按钮查看业务调用和团队布局。试试好友邀请的两个按钮，或点网络错误的「重试」，看同一条横幅更新为恢复状态。两个工程都引用仓库根目录的 Cast 包。[Usage_Rela 工程](examples/Usage_Rela/Usage_Rela.xcodeproj) · [示例导览](examples/README.md)

## 安装和迁移

在 Xcode 的 Add Package Dependencies 中添加 `https://github.com/xaoxuu/swift-cast.git`，选择库产品 **Cast**。开发本仓库时也可以添加本地包。将已有项目中的 `import ProHUD` 改为 `import Cast`。旧 UIKit 视图定制见下方迁移表。包内图标使用 `UIImage(inCast: "cast.checkmark")`，旧资源名和旧初始化器亦可读取。

| 运行环境 | 最低系统 | 展示入口 |
| --- | --- | --- |
| iOS / iPadOS、Mac Catalyst | 18 | UIKit 场景桥接、组件快捷入口或 SwiftUI CastHost |
| macOS | 15 | SwiftUI CastHost、组件快捷入口 |
| watchOS | 11 | SwiftUI CastHost、组件快捷入口 |
| tvOS | 18 | SwiftUI CastHost、组件快捷入口 |
| visionOS | 2 | SwiftUI CastHost、组件快捷入口 |

### 团队集中定制

业务提交数据。Cast 按组件、模型类型和宿主找到生成器，使用生成器返回的 SwiftUI 卡片管理展示、交互、更新和移除。库为普通模型 `CastContent` 提供 Capsule、Alert、Sheet 和 Toast 四个内置生成器。团队可以在应用启动时为某个组件登记自己的布局。

```swift
@MainActor
func configureNotifications() {
    CastPresenter.defaultConfiguration.register(.toast, for: CastContent.self) { content, context in
        BrandBanner(content: content, onClose: context.dismiss)
    }
}
```

`BrandBanner` 是应用自己的 SwiftUI 视图。登记一次后，下面两个调用都显示这张横幅。字符串构造器只创建 `CastContent("已保存")`。成功、警告和加载等工厂也在入口构造普通模型，生成器可以读取 `content.status`、动作和原始可选字段。[团队样式登记](examples/Usage_Rela/App/Design/RelaDesign.swift)

```swift
Toast("已保存")
Toast(CastContent("已保存"))
```

生成器按单次整卡、宿主登记、应用登记、内置登记依次匹配。每个作用域先查条件规则，多条命中时采用最近登记的一条，再查该类型的无条件登记。再次登记无条件项会替换同一作用域的旧项。可以只替换某个页面的错误通知。

```swift
hud.configuration.register(.toast, for: CastContent.self,
                           when: { content, id in content.status == .error && id == "export" }) { content, context in
    ExportErrorBanner(content: content, onClose: context.dismiss)
}
```

### 普通模型表达不下的数据

上传清单等业务类型可以放在独立 Swift 模块。每个文件、失败原因以及有含义的 `nil` 都原样传给团队生成器。选择摘要布局时，可以对同一个业务类型登记带条件的转换。转换结果重新匹配当前宿主和应用的普通模型规则。

```swift
// 应用启动时
CastPresenter.defaultConfiguration.register(.toast, for: UploadBatch.self) { batch, context in
    UploadBanner(batch: batch, close: context.dismiss)
}
CastPresenter.defaultConfiguration.registerConversion(.toast, for: UploadBatch.self,
                                 when: { _, id in id == "summary" }) { batch in
    CastContent("共上传 " + String(batch.files.count) + " 个文件")
}

// 业务层
let handle = try hud.show(.toast(batch), id: "upload").get()
try handle.update(updatedBatch).get()
hud.show(.toast(batch), id: "summary")
```

同一宿主、组件和业务 id 复用实例。整值更新重新匹配规则，同一生成器保留控件的 SwiftUI 状态。即使提交时使用了转换，句柄仍可通过 `model(as:)` 读取原始类型。展示返回 `Result<CastHandle, CastError>`，更新返回 `Result<Void, CastError>`。缺少登记时报 `.missingGenerator(kind, typeName)`，原实例、内容和计时继续有效。[模型与生成器测试](Tests/CastTests/GeneratorTests.swift)

### SwiftUI 与 UIKit 宿主

在每个 SwiftUI 窗口的导航或分栏容器外放置 `CastHost`。页面也可以拥有自己的宿主，页面退出时收回其浮层。在系统 Sheet 内使用 `CastHost(placement: .local)` 可将遮罩和提示限定在面板内。

```swift
CastHost { hud in
    SwiftUI.Button("开始录制") {
        hud.show(.capsule("录制中", position: .bottom), id: "recording")
    }
}
```

UIKit 在主执行器取得发起事件的场景。单前台场景可直接调用 `Toast("已保存")`。需要指定窗口或页面时，在 `AppContext.withPresenter` 中调用快捷方法，或直接向同一 presenter 提交请求。两种宿主使用相同的登记。异步结果持有发起时的句柄，关闭后以同 id 重建的实例拥有新句柄。[UIKit 宿主](Sources/Cast/UIKitSupport/UIKitHost.swift)

```swift
guard let scene = view.window?.windowScene else { return }
let hud = AppContext.presenter(in: scene)
AppContext.withPresenter(hud) { Toast("已保存") }
```

### 单次定制与内置样式

个例可通过 `card:` 返回整卡。自定义视图决定卡片内容及其背景。Sheet 的容器尺寸、圆角和材质由原生呈现选项控制。需要在标准布局中插入控件时用 `accessory:`。使用团队布局时，生成器可以在需要的位置放置 `context.accessory`、`context.nativeContent(content)` 和 `context.nativeActions(content.actions)`，也可用 `context.perform(action)` 执行语义动作。自定义表单内的操作同样可以交给 `context.nativeActions`，继承所在组件的按钮配置；用稳定的动作 id 保持输入更新时的按钮身份，用 `isEnabled` 表达校验结果。[团队通知卡片](examples/Usage_Rela/App/Design/RelaDesign.swift) · [Sheet 表单与自定义内容](examples/Guideline/App/Recipes/SheetRecipes.swift)

```swift
hud.show(.toast(batch), card: { model, context in
    UploadBanner(batch: model, close: context.dismiss)
})
hud.show(.sheet(CastContent("网络选项")), accessory: { _ in UploadOptions() })
```

内置卡片使用平台材质和按钮。在支持的 26 及更新系统上使用 Liquid Glass，visionOS 使用空间玻璃。较早系统使用系统材质。字号、图标大小、圆角、背景、内边距、按钮布局和外观由 `CastNativeStyle` 提供，按单条、宿主、应用逐个属性取值。自绘浮层的遮罩、边距、队列、时长和动效由展示层管理；Sheet 的容器、位置、遮罩及转场由系统管理。内置 Alert 和 Sheet 保持标题与按钮可见，长正文可滚动。远程图标由宿主 `imageLoader` 加载，可用 `content.icon` 提供占位图。[样式与布局选项](Sources/Cast/Presentation/CastNativeStyle.swift) · [团队样式](examples/Usage_Rela/App/Design/RelaDesign.swift)

普通确认框以系统 Alert 为参照，常规字号首选 320 pt，辅助字号会放宽。无按钮和附加控件的状态提示随内容收窄。用 `material` 选择 `.glass`、`.blur` 或 `.solid(Color)`，已有的 `background = AnyShapeStyle(...)` 写法也可继续使用。[尺寸和布局取舍](docs/prohud-adjustments.md#a01-确认框和状态提示的宽度)

内置卡片默认不附加额外阴影，保留材质自身的边缘效果。需要额外阴影时，通过全局内置样式的 `shadowRadius` 配置。

Alert 的图标、标题、副标题和正文共用 `contentAlignment`，默认始终居中，不随内容组合改变。应用通过 `CastPresenter.defaultConfiguration[native: .alert].contentAlignment` 配置内置样式，宿主和单次请求仍可覆盖；`nil` 表示继承上层配置。使用 `.leading` 时，中文和英文从左侧对齐，阿拉伯语和希伯来语从右侧对齐。依赖旧版「标题配正文时靠阅读起始侧」行为的调用，需要显式设置 `.leading`。按钮排布由 `actionLayout` 控制。

`CastButtonStyle` 可以直接交给普通 SwiftUI 按钮，也可作为 Cast 卡片的 `actionAppearance` 或指定按钮 id 的 `actionAppearances`。`material` 选择玻璃、纯色或自定义材质，`colorStyle` 选择 `.tinted`、`.gray`、`.destructive`、`.filled(color)`、`.light(color)` 或 `.plain(color)`。每种材质负责这些配色的渲染与自身尺寸，纯文字配色也沿用所选材质的尺寸规则。[公共按钮样式](Sources/Cast/Presentation/CastButtonStyle.swift)

两个字段分别按单次按钮、单次组件、宿主按钮、宿主组件、应用按钮、应用组件、SDK 默认的顺序继承，`nil` 继续读取下一层。仅覆盖配色时，材质继承上层配置。卡片的 `nativeStyle.material` 独立控制卡片背景。

```swift
let primary = CastButtonStyle(material: .solid, colorStyle: .filled(.indigo))

// 普通 SwiftUI 页面
Button("保存", action: save).buttonStyle(primary)

// 应用的 Alert 使用纯色材质和中性配色
CastPresenter.defaultConfiguration[native: .alert].actionAppearance = .init(
    material: .solid, colorStyle: .gray
)

// 保存按钮继承纯色材质，仅指定强调色
var request = CastPresentation.alert(CastContent("可以稍后继续编辑。", title: "保存草稿？"))
request.model.actions = [CastAction("取消", role: .cancel), CastAction("保存", id: "save")]
request.options.nativeStyle.material = .blur
request.options.nativeStyle.actionAppearances["save"] = .init(colorStyle: .tinted)
hud.show(request)
```

自定义材质的双参数生成器接收按钮状态和最终配色，可通过 `colors.background`、`colors.foreground` 使用内置配色，或根据 `colors` 实现品牌颜色。按钮继续负责点击和禁用行为。[团队按钮在三种容器中的复用](examples/Usage_Rela/App/Design/RelaActions.swift)

```swift
let rounded = CastButtonStyle.Material.custom { button, colors in
    button.label
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .foregroundStyle(colors.foreground)
        .background(colors.background, in: RoundedRectangle(cornerRadius: 12))
        .opacity(button.isPressed ? 0.7 : 1)
}
let branded = CastButtonStyle(material: rounded, colorStyle: .tinted)
```

原有 `.glass`、`.solid(color, foreground:)` 和 `.custom` 构造写法继续可用，单参数自定义生成器继续自行绘制外观。`.tinted`、`.gray`、`.destructive`、`.filled`、`.light`、`.plain` 简写现在仅设置 `colorStyle`。需要玻璃材质的调用应显式设置 `material: .glass`，普通 SwiftUI 页面直接使用时默认采用玻璃材质。`CastButtonStyle` 已改为结构体，原先对整个样式的枚举匹配应改为检查 `material` 或 `colorStyle`。

```swift
CastPresenter.defaultConfiguration[native: .alert].contentAlignment = .center
CastPresenter.defaultConfiguration[native: .toast].cornerRadius = 18
hud.configuration[layout: .sheet].sheetDetents = [.medium, .large]
var request = CastPresentation.toast(CastContent("草稿已保存"))
request.options.nativeStyle.messageColor = .indigo
hud.show(request)
```

### 原生 Sheet

Sheet 默认使用系统容器并随内容适配尺寸。`layout.sheetDetents` 可指定 `[.medium, .large]` 或自定义高度档位。`nil` 继承上层配置，没有配置时随内容适配。传空集合可覆盖上层的档位，恢复内容适配。`nativeStyle.cornerRadius` 向系统请求圆角，宽高配置约束内容，最终容器尺寸服从平台。手机上将实测内容高度交给原生高度档位，系统负责限制最大高度。普通／全屏模式在本次打开时确定，内容更新不重建容器；改变呈现模式应关闭后重开。全屏模式在支持的平台使用 `fullScreenCover`，macOS 使用原生 Sheet。原生位置与尺寸能力因平台而异。

`nativeStyle.material` 支持 `.glass`、`.blur`、`.solid(Color)` 和 `.custom(AnyShapeStyle)`。`background` 也接受纯色、渐变或透明填充。内置内容和自定义整卡都默认使用系统玻璃。透明填充仍遵循平台外观，例如 iPhone Duo 的半高面板保留系统玻璃边缘和模糊，macOS 面板背景始终不透明。[Apple 呈现背景接口](https://developer.apple.com/documentation/swiftui/view/presentationbackground(_:))

`.bottom`、`.center` 已弃用并等价于 `.automatic`；`sheetIgnoresBottomSafeArea` 已弃用，安全区留给原生容器和内容。Sheet 不再使用 `edgeMargin`、`backdrop`、`stackDepth`、`stackScale`、`transition`、`entranceDuration`、`exitDuration`、`updateDuration` 或 `shadowRadius` 调整外壳。需要内容动画时在自定义视图中设置。

同一窗口的 Sheet 按原生父子关系嵌套，关闭顶层保留前层草稿，关闭父层同时结束子层。实例退出时 `onDismiss` 仍只回调一次；新面板等待旧容器退场完成后呈现。Alert、Toast 和 Capsule 显示在当前面板的前景层；原生 Sheet 不再承诺覆盖整个业务窗口的自绘遮罩。`CastHost(placement: .local)` 中的 Sheet 同样走系统呈现，提示和 Alert 仍限制在本地宿主。

### 计时、排队与表单

普通 Toast 默认显示 10 秒，Capsule 显示 3 秒，Alert 与 Sheet 常驻。加载工厂创建常驻模型，成功工厂默认 2 秒。配置在使用时读取，排队 Capsule 从实际展示时开始计时。出队时重新选择可用的登记，若应用撤下了原规则且没有替代项，则沿用入队后最近一次有效的规则。常规更新保留相同有效时长的截止时间，`restartTimeout: true` 或再次展示相同 id 可续期。`modify` 可以增量修改数据并保留倒计时，`update` 提交完整新值并结束旧倒计时。`onDismiss` 在实例退出管理后触发一次，包括队列取消和宿主退出。

`hud.openSheet(id:onExists:content:)` 仅在首次打开时执行返回展示请求的闭包，重复打开时保留草稿。设置 `request.options.isRemovable` 可控制原生交互关闭，按钮与程序关闭始终可用；Sheet 不再调用 `onBackgroundTap`。宿主可使用 `allowsNewPresentations` 暂停接收新实例。[可运行的表单、滚动和手势示例](examples/Guideline/App/Recipes/SheetRecipes.swift)

### 旧 API 对照

| ProHUD 4.x 或早期 Cast 调用 | 迁移写法 |
| --- | --- |
| `Toast("已保存")` | 原样使用。等价于 `Toast(CastContent("已保存"))`。 |
| `Capsule(.bottom.message("录制中"))`、模型链式 id | `Capsule("录制中", id: "recording", position: .bottom)`。需要按调用点去重时传 `CastID.callSite()`。 |
| `Configuration.global` 中接管 `reloadData`、自定义 Provider/Target | 应用或宿主的 `register(_:for:when:card:)` 接管普通或业务模型的整卡布局。 |
| `CastContent { … }`、`set(customView:)`、操作内部栈 | 单次整卡用 `card:`，操作区控件用 `accessory:`，UIKit 控件用 `UIViewRepresentable`。 |
| `defaultTheme`、`hud.theme`、`content.style` | 内置外观分别在 `defaultConfiguration[native:]`、`hud.configuration[native:]`、`request.options.nativeStyle` 设置。展示行为用对应的 `layout`。 |
| 单个动作的 `appearance:` | 给 `CastAction` 业务 id，在 `nativeStyle.actionAppearances[id]` 配置该内置按钮的外观，组件默认外观用 `actionAppearance`。 |
| 保存 Target 或直接用旧 `show` 返回值更新 | 对 `show` 的结果调用 `try … .get()` 取得 `CastHandle`，用 `update`、`modify` 或 `dismiss`。 |
| `Manager.find` 跨窗口广播、按位置查 Capsule | `AppContext.findAll(id:kind:perform:)`、`hud.capsules(at:)`。单窗查找使用 `hud.find(id:kind:)`。 |
| `Sheet.lazyPush` | `hud.openSheet(id: "draft") { .sheet(form) }`，需要命中时更新可指定 `onExists`。 |
| UIKit 按钮子类、旧包资源 | 使用 `CastAction` 或自己的控件，包内图标的旧名称和资源初始化器仍可用。 |

## 项目知识库

| 想了解什么 | 阅读入口 |
| --- | --- |
| 如何在本仓库定位改动、维护公开 API 并验证结果？ | [开发与维护约定](AGENTS.md) |
| 如何提交变更、准备 PR 和检查合并结果？ | [贡献指南](CONTRIBUTING.md) |
| 这次迁移参考哪些版本？代码、资源、示例在哪里？ | [版本与仓库地图](docs/sources.md) |
| 重构要保留、调整或废弃哪些原有行为？ | [ProHUD 特性取舍表](docs/prohud-feature-decisions.md) |
| 四种浮层如何展示、共存、更新和退出？ | [ProHUD 4.1.0 组件行为](docs/components.md) |
| 旧项目怎么调用？如何接入设计系统？哪些旧教程需要更正？ | [公开 API 与定制](docs/api.md) |
| 窗口如何选择？计时、生命周期和多场景有什么边界？ | [运行机制](docs/runtime.md) |
| 已有的 SwiftUI 重写探索了什么，有哪些能力仍需补齐？ | [ProHUD 5.0 本地原型](docs/prototype.md) |
| 已适配哪些平台，各平台怎样验收？ | [Cast 平台适配](docs/platforms.md) |
| 迁移后怎样对照旧产品验收、定位行为差异？ | [回归与排障](docs/verification.md) · [旧 Demo 用例目录](docs/demo.md) |

知识库以 ProHUD 4.1.0 的源码为发布基线，另收录未发布原型的设计与测试。当前版本的平台能力以本页与包清单为准。[ProHUD 4.1.0](https://github.com/xaoxuu/ProHUD/tree/4.1.0) · [Cast 许可证](LICENSE)
