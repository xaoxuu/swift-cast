# 回归与排障

## 在当前检出中验证改动

从仓库根目录运行。按受影响的代码和调用方选择验证范围。

| 改动 | 验证方式 |
| --- | --- |
| Guideline 卡片、语言与分页 | 从页头或卡片上滑，检查字标移出、页签吸顶。在 iPhone 或 iPad 上，从列表中段缓慢横拖，分别在四分之一页和超过半页处停住再松手。前者应回到原卡片，后者应翻到相邻页，拖动中两侧卡片的纵向位置应稳定。浅色和深色下各检查一次：停在半页时，两边的首字母应同样偏橙、正文同样明亮；反向拖回时颜色应随手指复原。分别滚动两页再切回，核对阅读位置，滚回顶部展开页头。用简体中文、繁体中文、英文和阿拉伯语分别检查卡片选项、代码与运行结果。Alert 首卡应包含六种内容组合，分别运行核对省略标题、正文或图标后的效果；首卡不提供时长选项，运行后应等待操作。第二张「持续时间」默认选中 2 秒；分别运行图标与标题、图标与标题和描述、倒计时图标与标题和操作，核对到时自动关闭。选择 5 秒或 10 秒后，在倒计时结束前分别点取消和确认，均应提前关闭；再次运行应从完整倒计时开始。代码页应展示当前示例和所选时长，返回首卡运行仍不自动关闭。阿拉伯语下从 Capsule 向右翻到 Alert，确认添加正文后仍居中，切换全局阅读起始侧和居中，运行「文字、图标与按钮」后再运行「长正文与圆角」，核对两张 Alert 的文字沿用同一对齐，以及取消和确认按钮的顺序。[卡片规范](../examples/Guideline/demo-spec.yaml) · [界面用例](../examples/Guideline/UITests/GuidelineCardTests.swift) |
| Guideline 首页的列表边界 | 在 Capsule 轻轻上滑，让字标只收起一部分，再从卡片区域慢慢横滑到 Alert。拖到半页时，两侧首卡的上缘应齐平。松手后，页签与首卡的间距应与首页初始间距一致。在 Alert 向下滚一点，再横滑回 Capsule，检查相同的间距。在 Alert 首卡切换「仅标题」和「图标、标题和正文」。换行时首卡顶部和页签保持原位，后续卡片按新增行高下移，切回后复位。列表下缘应到达屏幕底边。英文默认字号的 iPhone 竖屏可复现多排一行。 |
| SwiftUI 实例、队列、计时或宿主生命周期 | 在 macOS 执行 `swift test`，查看 Swift Testing 的用例结果。实例与任务断言在 [PresenterTests](../Tests/CastTests/PresenterTests.swift)，宿主退出、顶层模态与快捷入口在 [HostLifecycleTests](../Tests/CastTests/HostLifecycleTests.swift)。 |
| 卡片背景、容器尺寸或转场 | 运行 iOS 包中的 [CardMotionTests](../Tests/CastTests/CardMotionTests.swift)，核对入场中覆盖、伸缩与退场的渲染采样。用可控时钟结束 Alert 倒计时，分别保留弹窗和立即关闭，图标移除时容器高度应经过中间值，不能保留冻结的进度环；自绘内容仅改变内部状态时，三种自绘容器也应连续调整尺寸，Sheet 按系统的内容适配行为验收。再在 Demo 使用默认玻璃背景执行同样的操作，逐帧核对最后一段圆环消失后，玻璃外框与内容同步收拢，不能只移动文字而保持旧高度。[动效约定](motion.md) |
| UIKit 桥接或资源兼容 | 在 iOS 运行 [UIKitMigrationTests](../Tests/CastTests/UIKitMigrationTests.swift)，核对包内图标的现有名称和旧名称。窗口归属与宿主交互按平台验收场景检查。[平台验收场景](platforms.md) |
| 模型、集中登记或单次覆盖 | [生成器回归](../Tests/CastTests/GeneratorTests.swift) 核对模型、宿主及应用条件、转换、计时和队列。Usage_Rela 提供团队登记和业务调用。[团队样式](../examples/Usage_Rela/App/Design/RelaDesign.swift) |
| Alert 内容对齐 | 运行 iOS 包中的 [CardLayoutTests](../Tests/CastTests/CardLayoutTests.swift)，检查默认居中、增删正文、大字号、全局配置及宿主和单次覆盖在左右阅读方向下的实际渲染。Guideline 的「文字、图标与按钮」验证无「自动」选项，全局设置影响其他 Alert，源码使用全局配置。 |
| 容器裁切与全屏安全区 | `CardBoundaryTests` 检查 Capsule、Toast、Alert 的自绘边界。Sheet 使用真实 App 场景，在 Guideline 的全屏、材质、拖动、长文和嵌套 UI 用例中验收原生边界与可操作性；不再以旧自绘缩放比例或手势阈值断言系统动效。 |
| 按钮材质与配色继承 | macOS 的 `swift test` 运行 [ButtonStyleTests](../Tests/CastTests/ButtonStyleTests.swift)，检查六种配色继承材质、单次与宿主和应用的逐字段优先级，以及同一材质在不同配色下的实际按钮尺寸。iOS 的 [CardLayoutTests](../Tests/CastTests/CardLayoutTests.swift) 检查自定义材质收到最终配色。Guideline 从 Alert 首卡分别选择全局纯色、玻璃、自定义圆角及确认配色，再运行「失败后原位重试」，检查取消与重试沿用同一材质并完成加载。`GuidelineCardTests.testRetryInheritsGlobalButtonMaterialAndCompletes` 覆盖这三条流程。 |
| Guideline Alert 按钮示例 | 从 Alert 第三张「按钮增删改查」运行。初始展示「在顶部增加按钮」「只保留关闭按钮」「关闭」，使用内置按钮样式，关闭位于竖排按钮的末尾。增加按钮后点「修改当前按钮文字」，核对它变为不可点击的「已修改（已禁用）」。点「只保留关闭按钮」后，仅剩可用的关闭按钮，正文显示「已删除其他按钮。」。关闭后再次运行应恢复初始按钮，源码页应与运行代码一致。 |
| Guideline Sheet 表单按钮 | 从「表单输入与校验」分别打开名称和混音表单。保存与取消使用公共操作区及所在 Sheet 的按钮配置；清空名称或只输入空格时不能保存，输入有效名称后保存修剪后的文本；修改两个混音开关后保存当前值。两种表单都可取消后重开。「重复打开与更新」仍保留已输入的草稿。运行 `GuidelineCardTests.testSheetNameActionsValidateCurrentInputAndCancel`、`testSheetMixActionsSaveCurrentTogglesAndCancel` 和 `testSheetReopenKeepsItsDraftAndShowsItsSource`。 |
| Guideline Alert 多层级弹窗 | 从第四张「多层级弹窗」运行，连续点「再弹出一层」到第三层和第十二层，深层卡片应收拢在前景后方，不向屏幕顶部持续展开，背景遮罩不叠加变深。点「关闭当前弹窗」逐层回到第一层，再弹出第二层，核对仍可操作；逐层关闭后回到卡片列表。[界面用例](../examples/Guideline/UITests/GuidelineCardTests.swift) 保留三层和十二层截图，[渲染用例](../Tests/CastTests/CardMotionTests.swift) 检查十二层的可见边界及退回第一层后的尺寸和位置。 |
| Guideline 示例文案与操作 | 从四个组件页检查标题、选项、弹层正文及代码页是否指向同一能力。运行 Alert 的重试、弹出时更新、关闭回调；Sheet 的禁止交互关闭、按 ID 更新、原生嵌套和关闭父层，以及改名后重复显示保留输入；Toast 的上滑关闭和自定义视图。检查四语文案完整，Lottie／SVGA 选项明确标为未接入。 |
| 布局、手势、输入焦点或窗口选择 | 在 Guideline 的对应组件页调整参数并运行；按目标平台核对宿主、手势与焦点。[示例工程](../examples/Guideline/Guideline.xcodeproj) · [平台验收场景](platforms.md) |
| 包清单、依赖或条件编译 | 用 `xcodebuild -scheme Cast -showdestinations` 查看本机目的地，对受影响的平台分别运行 `xcodebuild -scheme Cast -destination '<目的地>' build`。记录编译结果，运行时行为另用对应测试或 Demo 验证。 |
| 示例导航与源码 | 在 iPhone 或 iPad 模拟器上选择 Guideline scheme 并按 ⌘U，验证共有页头、横滑分页、选项和源码阅读。[示例导览](../examples/README.md) |
| 自定义材质与容器 | 从 Guideline 运行 Capsule 自定义外观或 Sheet 自定义内容，按当前选项对照源码。团队样式可在 Usage_Rela 中验证。[示例导览](../examples/README.md) |
| SwiftUI 页面离开再返回 | 运行 Usage_Rela 方案的 [CastHostTests](../examples/Usage_Rela/Tests/PageLifecycleTests.swift)。iOS 18.1 上，无 App 宿主的包测试窗口可能收不到 SwiftUI 的页面切换回调。用 App 场景验证导航离开时旧提示关闭，返回时页面状态保留，旧 presenter 失效，新 presenter 能立即展示提示。 |
| 团队业务示例 | 在 iPhone、iPad 运行 Usage_Rela 的 UI 测试，检查两种来源的错误使用同一反馈样式、重连原位更新、排麦叫号、确认操作和九项源码。[业务回归](../examples/Usage_Rela/UITests/UsageRelaTests.swift) |
| 纯文档 | 核对相对链接、符号拼写和示例的适用平台。变更调用示例时在对应 Demo 中编译，变更验证命令时从文档指定的目录执行。 |

iOS 包测试先列出目的地，将第二条命令中的 `<UDID>` 替换为列表中一台可用 iOS Simulator 的 id。

```sh
xcodebuild -scheme Cast -showdestinations
xcodebuild -scheme Cast -destination 'platform=iOS Simulator,id=<UDID>' test
```

## 原生 Sheet 回归

生命周期测试覆盖首次布局前关闭、退场期间同 ID 重建、过期完成回调、关闭父层跨宿主结束子层、回调中重新打开、实例更新和窗口迁移。macOS 的窗口测试从公开的 `CastHost` 入口呈现，检查两个实际窗口上的原生 Sheet 和宿主退出后的状态。[生命周期用例](../Tests/CastTests/NativeSheetLifecycleTests.swift) · [双窗口用例](../Tests/CastTests/NativeSheetWindowTests.swift)

系统 Sheet 必须在真实 App 场景运行 UI 测试。无 App 宿主的 iOS 包 XCTest 可以创建呈现控制器，但不会完成原生呈现布局，因此界面回归放在 Guideline。`GuidelineCardTests` 覆盖材质、圆角与示例源码、原生高度档位、全屏安全区、拖动与禁止关闭、长正文、嵌套返回及父层关闭、Sheet 上的 Alert、Toast 操作后继续输入，以及表单和草稿复用。Usage_Rela 复测上麦确认、排麦与横屏大字号。旧 Sheet 自绘边界、任意底边扩展及堆叠缩放断言退出支持范围，对应新行为使用上述 App 用例验收。

### 2026-12-12 运行结果

使用 Xcode 27.2。示例按操作分组运行，下表按不同用例计数。

| 运行目标 | 实测结果 |
| --- | --- |
| macOS 27.2.1 | `swift test` 的 40 项用例通过。两个窗口各自呈现同 ID 的原生 Sheet，包括 macOS 的全屏入口。移除第一个宿主后，它的面板关闭，旧句柄失效，第二个面板仍可原位更新并关闭。 |
| iPhone Duo，iOS 27.2 模拟器 | Cast 包的 38 项 Swift Testing 和 14 项 XCTest 通过。Guideline 的 13 项 Sheet 用例通过，包含六种材质或圆角选项、从中档拖到大档、内容展开收起、表单保存与取消、关闭后立即重开及嵌套返回。编辑时操作 Toast、切换材质、关闭 Alert 后均可继续输入。Usage_Rela 的 7 项用例分组通过，包含排麦、横屏大字号上麦及从各源码页返回。 |
| iPad Pro 11 英寸（M5），iPadOS 27.0 模拟器 | Guideline 的 7 项用例通过，覆盖内容高度变化、全屏旋转、本地宿主、长文滚动、键盘焦点、嵌套草稿与同 ID 重开。Usage_Rela 的上麦与排队、横屏辅助功能最大字号、九项示例源码共 3 项用例通过。 |
| 其他平台构建 | Guideline 的原生 macOS、watchOS Simulator、tvOS Simulator、visionOS Simulator 构建通过。Mac Catalyst 18 使用 Cast 包目标构建通过。 |

材质用例在测试结果中附有六张截图。iPhone Duo 的渐变和纯色覆盖整个原生面板，48 pt 圆角改变面板轮廓，透明填充保留系统玻璃的外观。上述运行覆盖了表中所列系统版本。最低支持版本已按部署目标编译，真机以及手表、电视和空间设备的输入体验尚待实测。[复跑命令](#重跑命令)

## 旧版 Guideline 的验证记录

以 [ProHUD 特性取舍表](prohud-feature-decisions.md) 为验收依据。以下记录使用 Xcode 27.2。编号对应的操作和预期保留在原表中。

| 编号 | 回归入口 | 核对的结果 |
| --- | --- | --- |
| H01–H08、H11、R01、R02 | [实例测试](../Tests/CastTests/PresenterTests.swift)、[宿主与续期测试](../Tests/CastTests/RefactorContractTests.swift)、UIKit 双窗口 | 同一宿主、组件和 id 原位更新。表单只构造一次，暂停创建仍可改已有项。iPad 的 A 发起导出，B 显示同名提示并编辑草稿；切回 A 可看到结果。真正关闭 A 后再次回传，B 仍保留提示和输入值。SwiftUI 页面离开再返回，页面自己的状态保留，返回时首次 onAppear 取得新 presenter 并能展示。 |
| H09、H10、A01、A02、S02、S03、R10、R11、R18 | [生命周期测试](../Tests/CastTests/HostLifecycleTests.swift)、[实例测试](../Tests/CastTests/PresenterTests.swift)、示例交互 | 关闭回调中可打开新 Sheet，旧句柄再次关闭无效。宿主退出拒绝重入展示。Alert 在 Sheet 上方，关顶层可回到原表单。实例结束与视觉退场完成分别处理。 |
| M01–M04、M06–M10、T05、R06–R08、R17 | [可控时间与图片测试](../Tests/CastTests/RefactorContractTests.swift)、[资源测试](../Tests/CastTests/UIKitMigrationTests.swift)、Toast → 计时与交互 → 刷新文字与续期 | 控制过期、续期、重建及倒计时重启的先后。旧图片最后返回时分别检验替换 URL、本地图、清空和重建。拖动与取消路径覆盖暂停和恢复计时。系统中断手势的实际手感另按设备验收。 |
| C01–C08、T01、T04、T06 | [队列测试](../Tests/CastTests/PresenterTests.swift)、队列操作页、[横幅示例](../examples/Guideline/App/Recipes/ToastRecipes.swift) | 模型覆盖按位置覆盖、FIFO、更新及取消队列。Demo 的「依次播报三条连接状态」经过 UI 回归。顶端避让、拖动惯性与减少动态效果可用「与通知横幅共存」「锁定重要通知」逐项观察。 |
| T03、A06、R03 | UIKit 输入与卡片命中、SwiftUI 系统 Sheet 编辑器 | 页面输入 A，Toast 出现后继续输入 B，原输入框得到 AB。系统 Sheet 内另挂宿主，退出编辑器同时移除自己的通知。 |
| A03–A05、A07、T02、T07、S01、S08、D01–D05、R04、R05 | [动态操作测试](../Tests/CastTests/RefactorContractTests.swift)、[按钮增删改查](../examples/Guideline/App/Recipes/AlertRecipes.swift)、UIKit 接入 → 在 Sheet 嵌入原生分段控件 | Toast、Alert、Sheet 共享稳定动作 id。包测试在三种组件中插入、禁用、清空操作，核对正文与附加控件。UI 测试中，Alert 清空操作后保留勾选值，Toast 插入的新按钮可清除操作并保留正文，Sheet 重复打开、清除操作后仍能保存原草稿。UIKit 分段控件验证原生输入。 |
| M05、S04–S07、D06–D12、R12–R16 | [主题](../Sources/Cast/Presentation/CastNativeStyle.swift)、[卡片布局](../Sources/Cast/Views/CastCard.swift)、Sheet → 布局与滚动 → 全屏内容与安全区、Capsule → 进度与倒计时 → 渐变胶囊与倒计时 | 主题测试核对三级覆盖顺序。[iOS 布局测试](../Tests/CastTests/CardLayoutTests.swift) 实测左右安全区内仅叠加一次 24/32 pt 内容边距，同一胶囊长文变纯图标后触摸区域同步收窄。横屏 UI 用例读到标题、副标题和正文后点击完成退出。动画进退时长、深色与辅助功能字号、前后台时业务窗口外观仍需视觉核对。 |
| D11、D12 | [生成器选择](../Tests/CastTests/GeneratorTests.swift)、[尺寸与命中](../Tests/CastTests/CardLayoutTests.swift)、团队示例 | 字符串、显式普通模型和业务摘要命中同一布局。覆盖原始类型、条件、单次整卡、业务字段中的 nil、失败更新与原计时、排队时换模板和真实控件状态。自绘卡片从 140×38 变为 70×38，非模态触摸区域同步收窄。 |
| D13 | [迁移对照与外部调用清点](prohud-adjustments.md#d13-对旧外部调用承诺到哪一层)、[SwiftUI 和 UIKit 示例](../examples/README.md) | 两种宿主的公开入口均通过应用客户端编译并运行。依赖 UIKit 子视图和约束的外部调用列入迁移说明。 |

### Guideline 与 Usage_Rela 拆分（2026-12-02）

| 运行目标 | 本次结果 |
| --- | --- |
| Guideline | iPhone Air 模拟器通过 44 项，2 项 iPad 专属用例按条件跳过。iPad Pro 11 英寸模拟器的 5 项定向测试覆盖双窗口回传、窗口改宽、字号和源码。 |
| Usage_Rela | iPhone 18 Pro Max 和 iPad Pro 11 英寸模拟器各通过全部 6 项 UI 测试。测试从首页进入九个场景与对应源码，覆盖好友邀请重放、重连原位更新、排麦取消及叫号、横屏大字号下确认上麦。网络错误与列表加载失败的截图中，横幅背景均为 `#FF474A`。 |
| iPhone 15 真机，iOS 27.2.1 | 两个 App 均安装并启动成功。两个工程的真机 XCTest 运行器在与 Xcode 建立连接前退出（code 74），交互结果取自模拟器。 |
| 示例源码与构建 | 两个 App 均使用本地 Cast 包。Guideline 另在 macOS、Mac Catalyst、watchOS Simulator、tvOS Simulator 和 visionOS Simulator 构建通过。各 App 在所有已构建目标中展示的 Swift 文件均与相应目标的编译输入逐文件一致。 |
| Cast 包 | macOS 的 `swift test` 通过 29 项，iPhone 模拟器通过 38 项。 |

### 集中布局生成器重构（2026-12-02）

ProHUD 4.1.0 提交 `fdcb8422` 中，四个组件都允许应用在全局 `reloadData` 中按实例接管布局。修改前先保存 Cast 工作树快照，macOS 包 23 项、iPhone 包 23 项 Swift Testing 和 8 项 XCTest 均通过。iPhone Demo 基线运行 45 项，43 项通过、2 项 iPad 专属跳过，保留了四种材质和自绘容器的截图。

| 环境 | 操作与结果 |
| --- | --- |
| macOS SwiftPM | `swift test` 通过 29 项。独立 SwiftPM 客户端编译通过，其业务模块完全由普通 Swift 类型组成，消费模块仅用 Cast 的公开接口登记、转换、展示和更新。 |
| iPhone 模拟器，iOS 27.0 | 包测试通过 29 项 Swift Testing 和 9 项 XCTest。真实窗口检查自绘尺寸及命中、控件状态、居中缩放和退场轨迹。 |
| iPhone 18 Pro Max 模拟器，iOS 27.0 | 最终 Demo 全量运行 46 项，44 项通过、2 项 iPad 专属跳过。验证原输入框继续输入、双层 Alert 逐层返回、Sheet 草稿与滚动、Capsule 连续出队，以及品牌横幅和文件清单。iPhone Air 的全量回归同样通过，新增的默认材质与示例材质切换另作定向复验。 |
| iPad Pro 11 英寸模拟器，iPadOS 27.0 | 双窗导出与关闭原窗口后的迟到结果、缩窄再拉宽窗口保留草稿，2 项通过。 |
| iPhone 15 真机，iOS 27.2.1 | Debug Demo 安装并启动。7 项 UI 测试通过，包括 SwiftUI 与 UIKit 品牌横幅、原输入框继续输入、上传清单原位更新、内置材质、单次整卡、跨导航显示和连续出队。字符串、显式普通模型和转换摘要的三张真机截图，在横幅内容区（1110 × 195 像素）逐像素相同。另外在同一 Debug Demo 连续展示底部短胶囊、更新为长胶囊、关闭，真机截图核对了两次居中位置、材质和退出后的页面。 |
| 其他目标 | 使用本地包编译 macOS、Mac Catalyst、watchOS Simulator、tvOS Simulator、visionOS Simulator 的 Demo，五个目的地均成功。 |

### 合并示例工程前的运行记录

| 平台及宿主 | 本轮结果 |
| --- | --- |
| macOS 原生 SwiftPM | 21 项 Swift Testing 测试通过。 |
| iOS 27.0，iPhone Air 模拟器 | 21 项 Swift Testing 测试和 3 项 UIKit 宿主测试通过。后者实测命中尺寸、边距及离开再返回页面的状态。UIKit Demo 3 项单窗交互通过，双窗用例按设备条件跳过。 |
| iOS 27.0，iPhone 18 Pro Max 模拟器 | SwiftUI Demo 11 项交互测试通过，包含全屏 Sheet 旋转后点击完成，以及在系统 Sheet 输入过程中显示 Toast。 |
| iPadOS 27.0，iPad Pro 11 英寸模拟器 | UIKit Demo 双场景测试通过，覆盖切换窗口、同 id 隔离、销毁发起场景后再次回传。 |
| SDK 构建 | Cast 的 iOS 设备目标、UIKit Demo 的 Mac Catalyst 目标和 SwiftUI Demo 的原生 macOS、watchOS、tvOS、visionOS 目标构建通过。 |

待设备验收的条件包括 iPad 两窗并排拖拽改宽、真机键盘与系统手势中断，以及手表表冠、电视遥控器、空间输入。动画手感、辅助功能字号和 VoiceOver 阅读顺序需结合平台验收。[平台操作清单](platforms.md)

### 按组件重构后的 Demo 验证

2026-12-01 使用 Xcode 27.2 从新版首页运行测试。旧菜单的逐项操作和结果见[示例导览](../examples/README.md)。

| 运行目标 | 实测结果 |
| --- | --- |
| iPhone Air，iOS 27.0 模拟器 | 完整 Demo UI 套件中 36 项通过，2 项 iPad 专属场景按设备条件跳过。覆盖自选事件排队、修改和撤销等待项、双层 Alert 返回、表单保留、Toast 更新和手势、原生输入焦点、示例源码，以及图片失败和旧请求最后返回。 |
| iPad Pro 11 英寸，iPadOS 27.0 模拟器 | 3 项通过。导出回传归属原窗口，窗口关闭后迟到结果保留另一个窗口的输入。把编辑中的窗口拖至 600 pt 以下再拉回 700 pt 以上，仍保留原草稿。辅助功能最大字号下可运行示例并阅读源码。 |
| Cast 包 | macOS 执行 `swift test`，22 项通过。iPhone 18 Pro Max 模拟器执行包测试，29 项通过，包含布局与动效采样。 |
| 其他 Demo 构建 | macOS、Mac Catalyst、watchOS、tvOS、visionOS 构建通过。六个平台构建产物中的示例源码逐文件与编译输入一致。 |

### 向导与四个组件 Tab

2026-12-02 使用 Xcode 27.2 验证。

| 运行目标 | 实测结果 |
| --- | --- |
| iPhone Air 与 iPhone 18 Pro Max，iOS 27.0 模拟器 | 两台设备分组执行全部 45 项 Demo UI 测试，43 项通过，2 项 iPad 专属用例跳过。从默认「向导」点「请求确认」进入 Alert，再点标签回到向导。覆盖胶囊排队、双层弹窗返回、表单草稿、通知独立关闭和跨 Tab 浮层。运行 Capsule 的「下载 75%」后可查看对应调用，切回原 Tab 仍保留展开位置。 |
| iPad Pro 11 英寸，iPadOS 27.0 模拟器 | 5 项通过。切换 Tab、缩窄和拉宽窗口均保留编辑草稿。双窗口导出回传到发起窗口。最大辅助功能字号下可以操作示例和阅读源码，Sheet 草稿和 Capsule 排队页也能打开对应源码。 |
| iPhone 15，iOS 27.2 真机 | 新版 Demo 已安装并启动。 |
| Cast 包与其他 Demo 目标 | macOS 的 `swift test` 通过全部 23 项。macOS、Mac Catalyst、watchOS、tvOS、visionOS 的 Demo 构建通过。各目标打包的示例源码与编译输入一致。 |

### 重跑命令

从仓库根目录运行。用 `xcodebuild -scheme Cast -showdestinations` 选本机的 iPhone 或 iPad 模拟器。

```sh
swift test
xcodebuild -scheme Cast -destination 'platform=iOS Simulator,id=<iPhone UDID>' test
xcodebuild -project examples/Guideline/Guideline.xcodeproj -scheme Guideline \
  -destination 'platform=iOS Simulator,id=<iPhone UDID>' -parallel-testing-enabled NO test
for device in '<iPhone UDID>' '<iPad UDID>'; do
  xcodebuild -project examples/Usage_Rela/Usage_Rela.xcodeproj -scheme Usage_Rela \
    -destination "platform=iOS Simulator,id=$device" -parallel-testing-enabled NO test || break
done
xcodebuild -project examples/Guideline/Guideline.xcodeproj -scheme Guideline \
  -destination 'platform=iOS Simulator,id=<iPad UDID>' -parallel-testing-enabled NO test
```

分别用以下目的地构建其他平台的 Demo。

```sh
(
  for destination in 'platform=macOS' \
    'generic/platform=watchOS Simulator' 'generic/platform=tvOS Simulator' \
    'generic/platform=visionOS Simulator'
  do
    xcodebuild -project examples/Guideline/Guideline.xcodeproj -scheme Guideline \
      -destination "$destination" CODE_SIGNING_ALLOWED=NO build || exit 1
  done
)
```

Guideline 工程启用原生 macOS 目标。Mac Catalyst 的构建使用包目标。

```sh
xcodebuild -scheme Cast -destination 'generic/platform=macOS,variant=Mac Catalyst' CODE_SIGNING_ALLOWED=NO build
```

## 用正式版建立对照

在 ProHUD 4.1.0 检出中打开 `PHDemo/PHDemo.xcodeproj`，选择 PHDemo scheme 和 iPhone 或 iPad 运行目的地。工程从父目录加载本地包。先保留默认配置的结果，再在同一设备重复团队定制的结果。四个页面的原始菜单和实现位置见[Demo 用例目录](demo.md)。

| 场景 | 操作与可观察结果 |
| --- | --- |
| 胶囊替换和排队 | 同位置依次显示 A、排队 B、排队 C，底部另显示 D。顶部退出后依次看到 B、C。底部独立。同一时刻有 Toast 时，顶部两者之间留出间距。 |
| 强、弱阻塞 | 连开两张 Alert，关闭顶层后前一层仍可用。Sheet 先用默认背景关闭，再用自定义背景回调拦截。按钮 handler 主动关闭后可回到原页面。 |
| 通知交互 | 连发多条 Toast，更新其中一条长文本，检查其它条目重排。测试上滑移除、禁止手势移除、回弹后自动退出及卡片之外的页面输入。 |
| 外观与自定义 | 比对浅色/深色、图标与长文本组合、按钮样式及禁用状态。分别测试业务子视图、整个卡片替换、全局布局回调。宽窗口、窄窗口和横屏各观察一次。 |
| 异步生命周期 | 更新下载进度，替换图标地址，关闭后立即以同一业务 id 重建。记录旧图片、超时、倒计时回调是否影响新内容。 |
| 多窗口 | 两个窗口同时创建同名业务 id。分别调用全局查找和按窗口的更新，记录命中数量、显示位置、输入焦点，以及关闭一个窗口后另一窗口能否继续使用。 |

## 原型已有的自动化用例

| 状态测试名称 | 核心断言 |
| --- | --- |
| identityIsScopedToPresenterAndKind | 相同 presenter、kind 和 id 得到同一句柄，其他 presenter 或 kind 中同名条目独立。 |
| capsuleReplacementAndFIFOAreIndependentByPosition | 同位置覆盖与 FIFO 提升，其他位置保留。 |
| dismissalIsIdempotentAndCanReenter | 重复关闭只回调一次，回调中重新展示后旧句柄失效，断开后旧 presenter 拒绝新请求。 |
| obsoleteTimeoutCannotDismissUpdatedOrRecreatedHUD | 手动释放旧延时后，更新为常驻的实例仍在。有效的新延时可以关闭实例。 |
| countdownUsesElapsedTimeAndCanBeCancelled | 模拟时钟跳跃触发一次完成。断开后的延迟不会再次完成。 |
| lateImageCannotReplaceNewContent | 更新内容后，即使旧网络图标返回也不覆盖新内容。 |
| publishedCompatibilityExamplesCompileAndKeepLegacyDuration | 旧快捷入口、find 和 Sheet.lazyPush 可编译，模型保留无穷时长表达。 |

原型的 5 个 UI 用例覆盖系统 Sheet 上显示 Toast 后继续输入、Alert 与 Sheet 分层退出、旋转后的渐变示例与 UIKit 控件、下载完成与排队胶囊先后出现、辅助功能字号下的文本裁切检查。状态测试使用可注入的时间、sleep 和图片加载函数控制回调顺序。原始位置为 `Tests/ProHUDTests/PresenterTests.swift` 与 `PHDemo/PHDemoUITests/HUDUITests.swift`。[原型快照读取方法](prototype.md)

## 已知差异与定位方法

| 现象 | 如何区分原因 |
| --- | --- |
| 首次连续显示同 id 的 Toast 出现两条 | 4.x Provider 先查找再通过 Task 创建，可在首个实例登记前再次查找。原型 presenter 在一次主执行器调用中完成查找和登记。 |
| 点击按钮后面板留在原处 | 查看业务是否传入 handler。提供 handler 后要由业务决定何时 pop。Sheet 的背景回调也会接管默认退出。 |
| 动态按钮查不到，删除后非按钮内容也消失 | 4.x Toast 把按钮插入 actionStack，但按 id 查找和删除操作查看 contentStack。Sheet 在按钮子集里计算索引，再按完整内容栈取视图。其 remove(.all) 遍历整个内容栈。以“标题、自定义控件、两个带 id 的按钮”作为回归输入。 |
| 设置 Toast 退场时长没生效 | ToastConfiguration 的退场默认值实际读取 animateDurationForBuildIn。用不同的进、退时长能单独暴露这个差异。 |
| 同名条目更新到另一窗口 | 4.x Manager.find 汇总所有场景。记录传入 workspace、命中数和目标窗口。原型现代 API 用所属场景的 presenter，兼容 find 仍可跨场景。 |
| 键盘退出、后方控件不能继续输入 | 检查窗口是否改变 key 状态、当前是否有模态项、非模态窗口的命中区域。先复测系统 Sheet 内输入文字、展示通知、继续输入。 |
| 时长为 0 后消失或图片回退 | 先核对正式版 duration 语义，再核对旧请求完成时绑定的实例和版本。[计时与任务](runtime.md) |

[Toast 按钮管理](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastConvenienceLayout.swift) · [Sheet 混合内容栈](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetConvenienceLayout.swift) · [Toast 动画配置](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastConfiguration.swift)

验收 Cast 时，给每个结论附上平台和系统、宿主类型、组件、操作、预期与实测结果。记录哪些差异已被接受，哪些仍需修复。跨平台特有的输入和窗口场景见[平台规划](platforms.md)。
