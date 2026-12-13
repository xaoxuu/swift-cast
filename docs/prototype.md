# ProHUD 5.0 本地 SwiftUI 原型

这份原型保存在 ProHUD 本地 Git 对象 `63d30d1fd96061d50c3d1d16cfe6558c9c615021`，父版本为 4.0.3，快照里的包名仍是 ProHUD。它实现了 iOS 15 上的 SwiftUI 绘制和 UIKit 接入，移除了库对 SnapKit 的依赖。它可以回答“当时如何处理双窗口、旧句柄和输入焦点”，Cast 的 SwiftUI 入口复用了这份原型的状态管理与内容模型，当前调用名和宿主范围见[仓库首页](../README.md)。

## 调用方视角

SwiftUI 每个窗口根视图挂载一次 `.proHUDHost()`，子视图从 `@Environment(\.hud)` 获取该窗口的 presenter。宿主探针取得 scene 后才装入业务内容。UIKit 用 `ProHUD.presenter(for: scene)`，或用已经挂入窗口的控制器调用 `presenter(for: controller)`。相同 scene 的两种入口共享 presenter。缺少 SwiftUI 宿主会得到失活的 presenter，未挂入窗口的控制器入口返回 nil。

原型把一次展示拆为三部分。HUDPresentation 描述组件种类、位置、是否排队、是否可移除及交互回调。HUDContent 描述文字、系统符号、远端图标、加载、进度、时长、操作与自定义视图。HUDHandle 标识一次实例生命周期，用于更新、关闭或倒计时。

```swift
// ProHUD 5.0 原型，hud 为当前窗口的 HUDPresenter
let transfer = hud.show(.toast(.loading("正在传输")), id: "transfer")
var content = HUDContent("已传输一半")
content.progress = 0.5
content.duration = .persistent
transfer.update(content)
transfer.update(.success("传输完成"))
```

update 替换整份内容，旧按钮和时长随之被替换。duration 支持 automatic、seconds 和 persistent。自动时长为 Toast 10 秒、Capsule 3 秒，Alert 和 Sheet 持续显示。原型现代入口的 loading 预设常驻，success 预设 2 秒。自定义 SwiftUI 内容闭包可拿到句柄，UIKit 控件可用 HUDUIKitView 桥接。按钮只给标题会关闭，提供处理闭包则由调用方决定。

## 原型中已有的实现

| 所属文件 | 已建立的机制 | 对 Cast 的意义 |
| --- | --- | --- |
| HUDPresentation.swift | 展示请求、内容、动作、时长和业务回调 | 可作为比较业务 API 的样本。内容类型含 SwiftUI View、ButtonRole 和 AnyView。 |
| HUDPresenter.swift | 主执行器内按 presenter、kind、业务 id 查找或创建。实例持有 UUID、内容版本、超时、倒计时和图标任务。更新取消旧任务并校验版本。 | 同一窗同一种类可原地更新，重新创建后的旧句柄操作无效。计时使用单调时钟。状态管理内部仍使用 UIImage。 |
| HUDPresenter.swift 中的 Capsule 与退出逻辑 | 同一位置独立替换或 FIFO，进入可见状态后才启动超时和加载。换位置会提升旧位置的下一项。先移除条目再调用 onDismiss。断开窗口会先停止接收请求。 | 可作为重入、延迟完成、窗口关闭与队列取消的行为参照。 |
| SceneHost.swift | 每个 UIWindowScene 共享宿主，上下两个透明窗口按需创建。用 UIHostingController 绘制内容。非模态区域按卡片 HitRegion 命中，模态遮罩拦截输入，展示时不主动抢 key。 | iOS 专用依赖集中在场景探针、窗口层级、命中、无障碍播报与 UIView 桥接。原生 macOS 等需要相应宿主。 |
| HUDLayer.swift | 上层从顶部 Capsule 排到 Toast，下层从底部 Capsule、Sheet、中部 Capsule 排到 Alert。Alert 和 Sheet 共用整卡滚动布局，只允许同类顶层响应。 | 可参考顶层焦点与辅助功能处理。Cast 的弹窗和面板各自布局。[现行规则](../README.md#alert-的正文布局) |
| Legacy.swift | BaseViewModel 工厂、旧式快捷构造、Manager.find、Sheet.lazyPush 等转发到 presenter。适配层把无穷时长映射到 persistent，把非正秒数转为 0.01 秒。 | 可估算兼容成本。旧 find 仍遍历多个 presenter。全局快捷入口仅在指定 workspace 或只有一个活跃 scene 时展示。 |

## 与正式版的差距

- **Alert 的滚动范围**。4.0.3 和 4.1.0 的默认 Alert 都把内容栈直接放入卡片。5.0 重构计划要求适配动态字体。原型在 `HUDLayer.swift` 中给所有 Alert 和 Sheet 套了同一个纵向 `ScrollView`，随后在快照的 `docs/ai/architecture.md` 中以受限高度和大字号解释这项实现。这个差异没有列入迁移时确认的 Alert 特性。Cast 的标准 Alert 只在正文放不下时提供正文滚动。[4.1.0 默认布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertDefaultLayout.swift#L97) · [迁移取舍 A01–A07](prohud-feature-decisions.md#alert-居中弹窗)
- **公开定制面**。4.1.0 允许重写 Target.push、修改 UIKit 子视图、全局配置布局及按 id 增删按钮。原型支持内容闭包、操作回调与内嵌 UIKit 视图，旧子类、Objective-C 选择器和主题回调需要逐项决定如何迁移。
- **不同设备上的布局**。4.1.0 的宽屏 Sheet 有居中分支，原型以底对齐的可滚动模态卡片作为默认。视觉接近、业务语义兼容和 API 兼容需要分别验收。
- **SwiftUI 类型与平台绑定**。原型清单只声明 iOS。SceneHost 使用 UIKit，HUDPresenter 解码 UIImage，HUDLayer 使用 Image(uiImage:)，Legacy 暴露 UIKit 扩展。增加平台条目还需要处理这些编译和交互依赖。
- **测试资产**。原型包含 7 个 Swift Testing 用例、5 个 XCTest UI 用例。它们是可以对照的测试设计，本次仅核对了测试源码。[覆盖范围](verification.md)

## 如何查原始资料

在保留该快照的 ProHUD 克隆中执行以下只读命令即可查看原始记录。其他克隆可以直接使用本页和回归目录了解原型。

```sh
snapshot=63d30d1fd96061d50c3d1d16cfe6558c9c615021
git ls-tree -r --name-only "$snapshot" -- Sources Tests PHDemo docs/ai
git show "$snapshot:docs/ai/integration.md"
git show "$snapshot:docs/ai/architecture.md"
git show "$snapshot:docs/ai/migration.md"
git show "$snapshot:docs/ai/testing.md"
git show "$snapshot:Tests/ProHUDTests/PresenterTests.swift"
```
