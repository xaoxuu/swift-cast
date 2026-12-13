# Cast 的 Apple 平台适配

Cast 声明 iOS / iPadOS 18、Mac Catalyst 18、macOS 15、watchOS 11、tvOS 18 和 visionOS 2。每个目标都提供 Capsule、Alert、Sheet、Toast。[SwiftPM 清单](../Package.swift)

| 接入方式 | 展示范围 | 输入与生命周期 |
| --- | --- | --- |
| UIKit 场景桥接（iOS、iPadOS、Catalyst） | 每个 UIWindowScene 按需创建一个浮层窗口。该场景的 UIKit 调用和 SwiftUI 窗口浮层在这里统一排列。 | 通知卡片外的触摸传给业务窗口。模态浮层接管输入，关闭后归还窗口焦点。场景断开时取消所属实例及任务。 |
| SwiftUI CastHost（所有平台） | 每个宿主有独立 presenter。macOS、watchOS、tvOS 和 visionOS 由导航容器外的根 CastHost 绘制窗口浮层。系统面板内可用 `placement: .local` 限定布局和遮罩范围。 | 传递根 presenter 的浮层可跨页面展示。另建宿主的页面退出时结束自己的实例和任务，返回后取得新 presenter，业务视图保留自己的 SwiftUI 状态。 |

两种入口共享布局、排队、更新、图片加载和关闭逻辑。自定义内容和样式使用 CastContent。macOS Escape 与 tvOS 返回键在自绘 Alert 上走背景点击规则，在 Sheet 上遵循系统关闭行为。[SwiftUI 渲染](../Sources/Cast/Views/CastLayer.swift) · [UIKit 桥接](../Sources/Cast/UIKitSupport/UIKitHost.swift) · [实例管理](../Sources/Cast/Runtime/CastPresenter.swift)

Sheet 使用各平台原生呈现。背景和圆角通过公开系统接口定制；macOS 不支持透明或半透明呈现背景。原生 detent、全屏、安全区和键盘交互按平台支持范围工作，不通过自绘模拟缺失能力。

## 平台验收场景

| 运行环境 | 宿主与交互要解决什么 | 有区分度的验收场景 |
| --- | --- | --- |
| iOS / iPhone | UIKit 与 SwiftUI 页面属于哪个窗口。通知与系统模态、键盘如何共存 | 输入过程中显示带按钮 Toast，继续输入后关闭横幅。旋转时最上层 Alert 仍可操作。 |
| iPadOS | 多个独立窗口、分屏与动态调整尺寸。Sheet 在宽窗口的布局 | 两窗以同一 id 发起下载，分别更新。把一个窗口从宽拖窄，核对面板和顶部堆列。 |
| macOS 原生 | 桌面窗口归属、键盘与鼠标操作、窗口关闭后的任务释放 | 两个文档窗口同时展示，通知出现后继续输入。Tab 选择操作，关闭文档窗口后其浮层一并释放。 |
| Mac Catalyst | 复用 UIKit 宿主时仍需验证 Mac 的窗口尺寸、键盘、指针和模态行为 | 调整窗口大小，使用键盘完成 Alert。切换到另一窗口后原窗口的通知仍归原窗口。 |
| visionOS | 明确承载浮层的窗口或场景、内容距离与选取方式 | 在不同窗口展示同名状态。通过凝视定位和手势完成选择。验证提示和模态的输入范围。 |
| tvOS | 遥控器焦点、远距离可读性和返回行为。为纯触摸手势提供等价入口 | Toast 出现期间保留原焦点，Alert 出现后焦点进入可选项，关闭后恢复到触发控件。 |
| watchOS | 小屏、短时交互、Digital Crown 滚动。逐组件确定合适的呈现密度 | 大字号下读取完整内容并选中操作。连续事件可理解。关闭面板后能回到原任务。 |

Apple 将 SwiftUI Scene 定义为由系统管理生命周期的界面容器。同一视图层级在不同平台可以按窗口或整屏呈现。面向 Mac 的 UIKit 路径可参考 Mac Catalyst，原生 macOS 的宿主需独立评估。[Scene](https://developer.apple.com/documentation/swiftui/scene) · [Mac Catalyst](https://developer.apple.com/documentation/uikit/mac-catalyst)

电视、手表和空间界面的输入方式及观看条件不同。表中案例是据此为 Cast 拟定的验收场景。[tvOS 设计指南](https://developer.apple.com/design/human-interface-guidelines/designing-for-tvos) · [watchOS 设计指南](https://developer.apple.com/design/human-interface-guidelines/designing-for-watchos) · [visionOS 设计指南](https://developer.apple.com/design/human-interface-guidelines/designing-for-visionos)

## 从旧实现看到的移植边界

| 边界 | 现有耦合 | 可评估的设计 |
| --- | --- | --- |
| 状态与标识 | 4.x 的队列依赖 AppContext 与窗口字典。原型的 presenter 同时持有 UIImage | 分开管理场景内标识、实例生命周期与图像解码。用不依赖窗口的用例验证队列和计时。 |
| 宿主 | 4.x 使用 UIApplication、UIScreen、UIWindow.Level。原型通过探针与 UIHostingController 管理窗口 | 先定义“显示到发起操作的窗口、阻挡哪些输入、何时释放”，再选视图内 overlay、独立窗口或系统呈现。 |
| 主题与内容 | 4.x 直接暴露 UIColor、UIFont、UIView、UIStackView、SnapKit 约束。原型在视图内部固定多项样式 | 区分可共享的颜色、字号、角色、间距等设计参数与平台专用视图。给深度定制保留内容与操作入口。 |
| 输入与辅助功能 | 上滑、点背景、窗口命中、UIAccessibility 播报均受宿主影响 | 为确认、取消、关闭指定触摸、键盘或焦点路径。单独验证 VoiceOver、减少动态效果、大字号和遮罩内焦点。 |
| 构建、资源与发布 | 两份历史清单只有 iOS，4.x 锁定 SnapKit 5.x，图片依赖模块 bundle | 为选定平台分别验证最低目标编译、资源定位、包消费者导入以及实际显示交互，记录每个组件的能力差异。 |

## 迁移与示例

四种组件共用按模型类型登记的 SwiftUI 生成器。UIKit 场景在自己的 presenter 上提交同一种请求，UIKit 视图用 UIViewRepresentable 嵌入。快捷入口、窗口选择、旧资源名和视图定制的迁移方式见 [README](../README.md)。Guideline 的四个页签各展示一种组件。左右滑动卡片区可以换页，在卡片内调整参数、运行示例或查看源码。[运行示例](../examples/README.md) · [4.1.0 历史用例](demo.md)
