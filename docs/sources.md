# 版本与仓库地图

| 快照 | 能从中确认什么 |
| --- | --- |
| ProHUD 4.0.3 · `d151c3c` | Swift tools 5.6、iOS 13 起。是本地 5.0 原型开发时的父版本。 [清单](https://github.com/xaoxuu/ProHUD/blob/4.0.3/Package.swift) |
| ProHUD 4.1.0 · `fdcb8422c6c93c1041af9effdbf3c22fa3983400` | 迁移前的发布基线。Swift tools 6.0、Swift 6 语言模式、iOS 15 起。包、库产品及唯一 target 都叫 ProHUD。 [清单](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Package.swift) |
| ProHUD 5.0 本地原型 · `63d30d1fd96061d50c3d1d16cfe6558c9c615021` | 独立于 4.1.0 的本地 Git 快照。含 SwiftUI 重写、UIKit 示例、状态测试、UI 测试和四篇知识库。可复用的设计与差异已整理在[原型页](prototype.md)。 |
| swift-cast 初始提交 · `d62bc36139f7051167b47f47688ab7f56025cfe7` | 新仓库的初始内容为 README、MIT 许可证和 Git 忽略规则。Cast 是项目名，CAST 是四组件的宣传名。 |

## 当前 Cast 仓库

Cast 是一个 SwiftPM target，源码按维护时要改的行为组织。

| 要改的行为 | 代码入口 |
| --- | --- |
| 描述要展示的浮层、内容、操作和样式 | [Presentation](../Sources/Cast/Presentation) |
| 为窗口选择宿主，管理实例、排队、计时和更新 | [Runtime](../Sources/Cast/Runtime) |
| 在 SwiftUI 页面挂载宿主，绘制两个入口共用的浮层、卡片和按钮 | [Views](../Sources/Cast/Views) |
| 用 Toast、Alert、Sheet、Capsule 快捷调用构造和更新浮层 | [Shortcuts](../Sources/Cast/Shortcuts) |
| 通过 UIKit 场景窗口展示浮层，使用 UIImage 接口 | [UIKitSupport](../Sources/Cast/UIKitSupport) |
| 维护包内图标 | [Resources](../Sources/Cast/Resources) |

运行 Guideline，从首页进入组件、通用定制或项目接入。下方链接保留了迁移时核对的历史源文件。[示例导览](../examples/README.md)

## 正式版代码入口

| 位置 | 主要职责 |
| --- | --- |
| [Core/Models](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Core/Models) | BaseViewModel 保存内容与计时，Configuration 管理主题，Action 描述按钮，Rotation、TimeProgress、TimeDirection 描述动效与进度。 |
| [Core/Protocols](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Core/Protocols) | Provider、Target 定义创建和控制入口。CommonLayout、DefaultLayout、ConvenienceLayout 分别覆盖刷新、内置布局、增删控件。LoadingAnimation 约定图标和进度视图。 |
| [Core/Controllers](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Core/Controllers) · [Core/Views](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Core/Views) | BaseController 保存回调、内容与按钮事件。Window、ContentView、StackView、Button 和 ProgressView 是共用的 UIKit 构件。 |
| [Core/Utils](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Core/Utils) | AppContext 保存场景和窗口。Utils 定义资源加载、尺寸判断和窗口层级。其他文件处理旋转、图层、动画及 Debug 日志。 |
| [Capsule](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Capsule) · [Alert](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Alert) · [Sheet](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Sheet) · [Toast](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Toast) | 每个目录的 Provider 是业务入口，Target 持有控件，ViewModel 描述内容，Manager 管理展示与关闭，Window 管理承载窗口，Configuration 与 DefaultLayout 决定外观。Alert、Sheet、Toast 另有 Button 与 ConvenienceLayout。 |
| [PHDemo](https://github.com/xaoxuu/ProHUD/tree/4.1.0/PHDemo) | Xcode 工程用本地包引用 `..` 连接库，Storyboard 与 SceneDelegate 启动 UIKit 示例，支持多窗口。四个 Demo 页面构成可操作的行为样本。 |
| [README](https://github.com/xaoxuu/ProHUD/blob/4.1.0/README.md) · [在线 Wiki](https://xaoxuu.com/wiki/prohud/) | 历史使用说明和视觉示例。部分写法早于 4.1.0，现行调用对照[公开 API](api.md)。 |

## 依赖、素材与授权

4.1.0 的 SwiftPM 清单要求 SnapKit `5.0.0..<6.0.0`。包和 Demo 的锁文件均记录 5.6.0。清单只处理 `Sources/ProHUD/Resources/ProHUD.xcassets`。库的构建路径、依赖选择与图片命名是三个独立的迁移点。[锁文件](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Package.resolved)

| 资产 | 用途 |
| --- | --- |
| [包内 Asset Catalog](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Sources/ProHUD/Resources/ProHUD.xcassets) | 六组 `prohud.*` 图片含 windmill、checkmark、exclamationmark、xmark、rainbow、rainbow.ring，各有 2x/3x。库用 `UIImage(inProHUD:)` 从模块 bundle 读取。 |
| [根目录 Resources](https://github.com/xaoxuu/ProHUD/tree/4.1.0/Resources) | 设计源文件 Icons.sketch 和导出的 PNG，供维护图标时参考。 |
| [Demo 素材](https://github.com/xaoxuu/ProHUD/tree/4.1.0/PHDemo/PHDemo/Assets.xcassets) · [Demo 扩展](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/Extensions.swift) | 头像、风景、示意图等属于示例应用。`.msg`、`.note`、`.confirm`、`.delete` 在示例 target 中扩展。 |

ProHUD 的 MIT 许可证署名为 2019 Mr. X，Cast 在自己的 MIT 许可证中同时保留了 2026 xaoxuu 与原项目 2019 Mr. X 的版权声明。[原许可证](https://github.com/xaoxuu/ProHUD/blob/4.1.0/LICENSE) · [Cast 许可证](../LICENSE)
