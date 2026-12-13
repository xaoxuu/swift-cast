# ProHUD 特性取舍表

评审对象是 ProHUD 4.1.0 的 iOS UIKit 库及随附 PHDemo。基线提交为 `fdcb8422c6c93c1041af9effdbf3c22fa3983400`，包声明 iOS 15 起、Swift 6。旧 Demo 的 82 个菜单入口均按实际调用关联到本表，菜单外的公开能力按源码补入。旧行为用于追溯差异。Cast 的目标以本表的已确认决定为准，本轮实测范围见[验证记录](verification.md#本轮取舍的回归结果)。[基线源码](https://github.com/xaoxuu/ProHUD/tree/fdcb8422c6c93c1041af9effdbf3c22fa3983400) · [旧 Demo 逐项索引](demo.md) · [未发布的 SwiftUI 原型](prototype.md)

每个编号对应一个可独立判断的行为。64 项特性已确定保留 34 项、调整 28 项、废弃 2 项。18 项风险中，16 项采用修正后的预期，R11 按 H09 的关闭事件验收，R13 随 S06 取消修改业务窗口的效果。28 项调整各自的旧结果、新结果及迁移原因见[调整前后对照](prohud-adjustments.md)。

## 跨组件决定

| 决策 | 对调用方的约定 |
| --- | --- |
| 同 id 的作用范围 | 以宿主、组件种类、业务 id 三者识别。同页连续报告同一次下载就更新；两个窗口各自下载时独立。关闭后再用相同 id 展示属于新实例，旧句柄随旧实例失效。 |
| 四种组件各自怎样共存 | Capsule 每个位置默认覆盖，可显式排队。Toast 同时平铺并保留输入焦点。Alert 和 Sheet 支持多层，关闭顶层后原表单的输入与选择仍在。 |
| 加载、计时和异步结果 | 普通 Toast 10 秒、Capsule 3 秒，Alert 和 Sheet 默认持续显示。新入口的 loading 由业务结束。进度刷新沿用截止时间，明确展示新状态可获得新的阅读时长。 |
| 团队怎样定制 | 开箱提供语义化内容和动作，支持宿主主题、单实例覆盖、完整自绘和 UIKit 控件嵌入。取消修改业务窗口做景深、通用按钮转发 UIKit 触摸阶段、全局拦截 reloadData 三种机制。 |
| 第一批回归测什么 | 从真实客户端依次覆盖同 id 连发、双窗同名、排队中取消、旧任务晚到、输入中出现 Toast、Sheet 退场时创建下一层。每种顺序都能暴露只测“能弹出”看不见的问题。 |

## 展示、归属与实例管理

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| H01 | 一次调用完成配置和展示。四类都有闭包入口，Toast、Capsule、Alert 可传模型，Toast、Capsule 还可直接传字符串 | 用业务代码显示一句“已保存”，再以模型加闭包显示有按钮的 Alert | 保留。四类都有短调用。简单通知一行完成，复杂流程可显式选宿主并取得句柄。 | 保留 |
| H02 | 可直接持有 UIKit Target，准备内容后择时 push，之后显式 pop | 构造胶囊，等待期间不可见，调用 push 后出现，再手动关闭 | 调整。先构造展示内容，需要时再 show；从可见时开始计时，返回的句柄控制此次展示。调用方无需持有控制器。 [前后差异与理由](prohud-adjustments.md#h02-延后展示与关闭) | 调整 |
| H03 | 单窗口可自动选活跃 scene，多窗口可用 workspace 指定 scene、window、view 或 VC。旧版选择是全局可变状态 | A、B 两窗分别从本页发起展示，记录浮层出现在哪个窗口。延迟提交也要检查归属 | 调整。在发起业务操作时确定宿主，异步完成后仍回到原宿主；宿主已关闭就结束。单一明确宿主可用快捷入口。 [前后差异与理由](prohud-adjustments.md#h03-异步展示属于哪个窗口) | 调整 |
| H04 | 业务可给实例命名；模型 identifier() 和 Sheet.lazyPush 省略 id 时用文件及行号。无显式 id 的普通新 Target 自带标识 | 同一调用点连续触发、两个调用点传相同业务 id、两个普通无 id 请求，分别核对实例数 | 保留。普通调用新建，显式业务 id 或主动采用调用点标识时去重。该规则与旧版一致。 [前后差异与理由](prohud-adjustments.md#h04-普通调用与调用点去重) | 保留 |
| H05 | Capsule、Alert、Toast 按带 id 模型展示时，命中最后一个匹配实例并更新，缺失则安排创建 | 对同一下载先显示“进行中”，再发“完成”，观察条数和内容。首次连发见 R01 | 保留。把宿主、组件种类和业务 id 合起来识别实例。首次连发也只创建一个，后一次提交更新可见内容。 | 保留 |
| H06 | 四类都可按 id 查询，返回全部匹配，可逐项更新或 pop，查无结果时忽略。4.1.0 查询跨 scene；Capsule 还含队列 | A、B 各有同名条目，只查、更新、移除各做一次，明确批量操作的作用域 | 调整。单宿主使用 presenter.find，跨窗显式调用 AppContext.findAll，每个回调绑定到对应窗口。 | 调整 |
| H07 | Sheet.lazyPush 可复用已登记面板，命中时优先 onExists，缺省则重跑配置闭包 | 连点打开同一表单，分别检查面板数、按钮数和已输入内容 | 调整。新入口区分首次创建与重复打开，命中时仅运行显式更新。旧 lazyPush 调用迁往 openSheet。 [前后差异与理由](prohud-adjustments.md#h07-重复打开同一张表单) | 调整 |
| H08 | 三个模型组件支持替换模型、修改后刷新及按闭包更新；模型可复制通用展示字段。Sheet.update 闭包可改控件后重排 | 同一实例由加载切成成功，清掉旧图、旧正文并更新时长，再检查原实例 | 调整。用句柄提交一份新内容即可刷新。替换内容时清除旧文字、图片和按钮；表单草稿按业务身份保留。 [前后差异与理由](prohud-adjustments.md#h08-更新后哪些内容会留下) | 调整 |
| H09 | 有加载、即将出现、已出现、即将消失、已消失的注册入口，每事件保存一个闭包；Toast 的发出点见 R11 | 分组件记录第一次显示、同 id 更新、主动关闭的回调顺序和次数 | 调整。公开“关闭”回调，每个实例一次，移出队列、被覆盖、宿主退出也适用。视图出现和动画细节留给自定义视图。 [前后差异与理由](prohud-adjustments.md#h09-业务何时收到关闭通知) | 调整 |
| H10 | 旧窗口层级从高到低为顶部 Capsule、Toast、系统 alert 层级基准、Alert、中部 Capsule、Sheet、底部 Capsule | Sheet 上开 Alert，再发 Toast 和各位置胶囊；对重叠区域核对可见对象和点击归属 | 调整。Cast 内保留 Alert 在 Sheet 之上，只有最上层模态接收模态操作。顶部通知仍可见可点，系统弹窗的优先权交给系统。 [前后差异与理由](prohud-adjustments.md#h10-cast-与系统浮层的层级) | 调整 |
| H11 | 一套全局展示开关控制四类 Target.push；Debug 诊断输出另有独立开关 | 关展示后发四类新请求；单独关闭日志后仍能展示。已有实例更新是否受控需明确 | 调整。展示开关按宿主生效，只拦新实例，已有项可更新和关闭。诊断日志可独立控制。 [前后差异与理由](prohud-adjustments.md#h11-暂停展示的作用范围) | 调整 |

来源包括[四类组件入口](sources.md)、[场景选择](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Utils/AppContext.swift)、[窗口层级](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Utils/Utils.swift)、[生命周期回调](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Controllers/BaseController.swift)和 [Sheet 查找与复用](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetProvider.swift)。

## 内容、计时与动效

下表的模型展示能力适用于 Toast、Capsule、Alert。Sheet 走显式添加内容的路径。

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| M01 | 标题、正文、图标均可选；支持仅文字、仅图标、图文组合及显示期间换内容 | 从“只有图标”切到“标题＋正文”，再移除正文，观察排列和空位 | 保留。图、标题、正文独立可选，移除任何一项后立即收回占位。 | 保留 |
| M02 | 内置 loading、success、warning、error 和 failure（error 的别名），可显式给时长。loading 带旋转图标，时长按组件规则 | 同一预设分别放在 Toast 和 Alert，检查图标、旋转及存续时间 | 调整。保留四种常用状态和 failure 别名。新入口中 loading 默认持续到业务完成，success 默认 2 秒。旧版按下表迁移为显式时长。 [前后差异与理由](prohud-adjustments.md#m02-加载与成功预设的默认时长) | 调整 |
| M03 | 可传本地 UIImage、URL；字符串尝试解析 URL，解析失败才按图片名查找。可注入网络加载器 | 测本地图、有效 URL、失败请求和普通资源名。业务可给图片预留尺寸 | 调整。将资源名、本地图像与远端 URL 明确区分，允许接入业务图片加载器。失败时保留已配置的占位内容。 [前后差异与理由](prohud-adjustments.md#m03-本地资源与网络图片) | 调整 |
| M04 | 可从模块资源加载 windmill、checkmark、exclamationmark、xmark、rainbow、rainbow.ring 六个 prohud.* 旧名称 | 在外部客户端按六个名称加载图像，检查模块和宿主各自的资源归属 | 保留。UIKit 继续支持六个旧资源名。成本有限，能避免迁移时图标静默消失。 | 保留 |
| M05 | 可配置图标旋转方向、速度及有限或无限次数，旧实现监听进后台暂停和回前台恢复 | 逆时针转两圈；另一条在旋转中切后台再返回，完成后换静态图 | 调整。内置 loading 管理旋转、切后台和减少动态效果。方向、转速与圈数可在自定义图标中表达。 [前后差异与理由](prohud-adjustments.md#m05-图标旋转能定制到哪一层) | 调整 |
| M06 | 可直接推送进度，环绕图标绘制，非正值隐藏，绘制上限为满环 | 在同一下载上依次设 0、0.5、1、超界值，再更新为成功图标 | 保留。数值限定在 0～1 的绘制范围，允许切换到静态完成态；进度可独立于图标动画更新。 | 保留 |
| M07 | countdown 约每 0.1 秒更新剩余量，达零调用完成闭包；非正秒数清空进度。业务可在回调改文案、换模型或关闭 | 从 3 秒走到 0，记录进度与完成次数。另测途中重启、退出和宿主消失 | 保留。以实际经过时间计算剩余量。重启替换上一轮，取消后停止，只有自然完成才回调一次。 | 保留 |
| M08 | 默认时长由组件决定。有模型的 Capsule 3 秒、Toast 10 秒、Alert 默认常驻；Sheet 的 push 不启动超时。PHDemo 将 Toast 默认改为 5 秒 | 使用全新配置展示四类，再为 Toast 改默认值，检查新条目消失时机 | 保留。普通 Toast 默认 10 秒、Capsule 3 秒、Alert 和 Sheet 常驻。显式时长及约定了时长的状态预设优先。 | 保留 |
| M09 | 支持显式时长；Demo 用 .infinity 表示持续显示。旧模型将非正时长安排在约 0.01 秒后关闭，与旧说明有分歧 | 分别定义 nil、0、负数、有限正数、持续显示在当前 API 的对应写法 | 调整。新入口区分自动、持续和定时。定时为零或负数即到期，关闭已显示实例可直接 dismiss。旧 nil、正无穷和非正秒数分别迁为 automatic、persistent 和 seconds(0)。 [前后差异与理由](prohud-adjustments.md#m09-自动常驻与零秒) | 调整 |
| M10 | 模型组件 push 和已显示时的默认刷新会重新处理超时；倒计时完成和自动关闭是独立事件 | 展示 3 秒通知，第 2 秒改为成功并再给 3 秒，观察原截止点和新截止点 | 调整。刷新内容沿用截止点。再次 show 同 id 或显式续期才重新计时。 [前后差异与理由](prohud-adjustments.md#m10-哪种更新会重置展示时间) | 调整 |

来源包括[模型与计时](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/BaseViewModel.swift)、[倒计时数值](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/TimeProgress.swift)、[旋转恢复](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Utils/RotateAnimation.swift)、[进度环](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Views/ProgressView.swift)和[资源清单](sources.md)。

## Capsule 状态胶囊

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| C01 | 顶、中、底各有独立位置，默认顶部；顶部避开安全区，中间略偏上，底部预留底边距离 | 在同一窗口三个位置各放一条，逐个关闭 | 保留。顶、中、底各一条，同一窗口可同时表达三个状态。位置跟随宿主的可用空间。顶部 Capsule 的上沿距顶部安全区 8 pt（此前为 0 pt），为安全区边界保留间隔，现有调用无需修改。 | 保留 |
| C02 | 同位置普通 push 会覆盖当前内容并调整尺寸 | 顶部先发短消息再发长消息，只看见后一条，中部内容继续显示 | 保留。同位置普通请求替换当前项；已有等待项保持次序，替换项结束后继续出队。 | 保留 |
| C03 | queuedPush 在同 scene、同位置按提交次序等待，当前退出时调度下一条 | 连发 A、B、C，同时在底部发 D；核对 A→B→C 和 D 的独立性 | 保留。按宿主和位置分别排队，显示时才开始计算展示时长。相同业务 id 的更新保持原队位。 | 保留 |
| C04 | 可按位置或 id 查询、更新等待中的胶囊 | A 显示、B 排队时查找 B 并改名，等轮到 B 再检查显示值；取消见 R09 | 保留。等候项可按句柄或同宿主业务 id 更新、取消；按位置查看时区分当前项和队列顺序。 | 保留 |
| C05 | 标题与正文空格拼接，默认最多两行；可限制行数、固定最小宽度、设宽高上限及图标尺寸。默认最小高 40 pt，最大 320 × 120 pt | 长文切一行；倒计时数字不断变化时保持设定的最小宽度 | 调整。保留行数、尺寸上限和稳定数字宽度的能力，允许大字号增高。旧 pt 数值可作 iOS 默认样式参考。 [前后差异与理由](prohud-adjustments.md#c05-胶囊的默认高度与大字号) | 调整 |
| C06 | 三个位置各有进退动画；可替换进场和退场闭包，由业务通知完成 | 比较顶部滑入、中部淡入位移、底部回弹；自定义淡出后检查完成回调 | 调整。业务描述转场，由库保证动画中断后的清理和通知；队列继续由库推进。 [前后差异与理由](prohud-adjustments.md#c06-自定义动画由谁报告完成) | 调整 |
| C07 | 配置点击处理才启用胶囊窗口交互 | 同一区域先展示无回调胶囊，再显示“点击进入”，分别检查底层点击与业务回调 | 保留。纯展示的胶囊允许点到下方控件；带操作的胶囊只在自身可见范围内接收点击。 | 保留 |
| C08 | 顶部胶囊展示、重测或退出会触发 Toast 重排 | 先发两条 Toast，再放顶部胶囊、将其改高、关闭；各次检查是否避让和补位 | 保留。顶部胶囊占用空间变化时，同宿主 Toast 自动避让和补位。 | 保留 |

[Capsule 管理](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleManager.swift) · [尺寸与位置](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleDefaultLayout.swift) · [业务胶囊示例](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift)

## Toast 通知横幅

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| T01 | 多条纵向平铺，由上向下追加。移除或改变条目高度后重排 | 发 A、B、C，移除 B，随后把 A 改成多行，检查 C 两次的位置 | 保留。按提交顺序平铺，删除中间项或调整前项高度时，其余项跟随重排。 | 保留 |
| T02 | 默认顶部卡片，左图右文，下设水平操作区。最大宽 500 pt，水平外边距和条目间距默认各 8 pt，标题与正文的间距可调 | 窄屏、横屏显示长文和两个按钮，改内外边距及标题与正文间距，检查测量 | 调整。保留图文和操作区的默认布局及间距设置，宽度上限随平台选择，大字号下按钮和正文仍可读。 [前后差异与理由](prohud-adjustments.md#t02-横幅宽度和操作区如何适配) | 调整 |
| T03 | 卡片可接收点击回调；底层页面在横幅范围外仍需可操作 | 点击横幅打开 Alert，再在横幅外点击业务控件；输入焦点单列 R03 | 保留。卡片和按钮各自只触发对应操作；横幅外可继续点击，原输入框可继续打字。 | 保留 |
| T04 | 拖动跟手；向上拖过屏顶且速度向上，或速度低于 −1200 pt/s，触发关闭。未达阈值则回弹 | 慢拖后放开、快速上滑、向下拖动，分别观察结果 | 保留。触屏支持跟手、上滑关闭及未达到条件时回弹。按操作结果验收，速度阈值可随平台调校。 | 保留 |
| T05 | 拖动时取消超时，正常放开且回弹完成后重新计时 | 将到期时按住并拖动，停留超过剩余时间再释放，观察新的结束时间 | 保留。拖动期间暂停，到期也继续显示；放手回弹或系统中断后，重新给予完整阅读时间。 | 保留 |
| T06 | isRemovable 可禁止滑除，同时提供卡内按钮、卡片点击或业务关闭 | 禁滑的好友申请上滑后仍在，依次点拒绝、同意，核对业务反馈和关闭对象 | 保留。可以只禁用滑除，按钮、卡片点击和程序关闭维持各自的规则。 | 保留 |
| T07 | 图片或自建 UIKit 栈可接管横幅内容，按实际子视图测高；add(subview:) 会先摘下已挂载的默认内容栈 | 展示纯图片横幅，再展示带两个可点击按钮的自定义栈，检查尺寸与点击 | 调整。保留纯图与任意交互内容、尺寸测量；由一个自定义内容入口负责，UIKit 控件通过桥接使用。 [前后差异与理由](prohud-adjustments.md#t07-自定义-toast-用什么方式接入) | 调整 |

[Toast 手势](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastTarget.swift) · [排序与计时](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastManager.swift) · [测量](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastDefaultLayout.swift) · [自定义内容](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastConvenienceLayout.swift)

## Alert 居中弹窗

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| A01 | 居中模态卡片，背景阻挡页面操作，背景点击无默认关闭。可覆盖遮罩及卡片样式，限制最小、最大尺寸 | 打开确认删除，点背景和底层按钮，最后用取消返回 | 保留。确认型弹窗点背景保持打开；按钮或业务逻辑给出明确退出路径。 | 保留 |
| A02 | 同 scene 多层 Alert 共用背景。前层缩小上移，可调深度和阴影，最后一层退出才撤遮罩 | 连开三层和十二层，检查深层卡片收拢在前景后方；逐层退回，每次操作刚露出的按钮，检查背景亮度和最后一次退出 | 保留。多个 Alert 使用一层遮罩，默认缩放与位移衰减沿用 ProHUD，深层卡片不会持续向上展开。关闭顶部后恢复前一层的状态与交互。堆叠装饰可由主题决定。 | 保留 |
| A03 | 初次布局按空间和控件数量选按钮轴向；窄布局少于 3 个、宽布局少于 4 个可横排，自定义操作栈可覆盖 | 在窄、宽窗口分别显示 2、3、4 个操作，再强制纵排 | 调整。按可用宽度、按钮文字和字号决定横排或纵排。用长按钮标题验证布局，支持显式覆盖方向。 [前后差异与理由](prohud-adjustments.md#a03-弹窗按钮何时换行) | 调整 |
| A04 | 可单独刷新文本栈，在入场过程中或展示后添加和清除标题、正文 | willAppear 添加正文，展示后删标题、删正文，观察卡片尺寸和原按钮 | 保留。入场过程中也可增删文案，已有按钮及实例身份保持稳定；由内容更新触发布局。 | 保留 |
| A05 | 可往内容区和操作区分别插入自定义控件并设置间距 | 将分段控件、滑杆与业务按钮放进操作区，滑动后点击按钮 | 调整。支持内容区和操作区放自定义控件，操作区支持带状态的控件。用内容组合表达位置和间距。 [前后差异与理由](prohud-adjustments.md#a05-alert-中的自定义控件放在哪里) | 调整 |
| A06 | Target 可作为指定业务 VC 的子控制器，跟随该页面展示与退出 | 打开业务页内嵌 Alert，通过它的按钮返回上一页，确认宿主一起退出 | 保留。支持页面级宿主，业务页退出时释放所属弹窗，窗口中其他页面的浮层独立管理。 | 保留 |
| A07 | 业务可只使用弹窗容器，自行绘制整个居中视图，并按 id 接管布局 | 打开完全自定义卡片，给定尺寸、圆角与退场时间；再开普通 Alert 检查默认布局 | 保留。允许完整自绘卡片，宿主管理遮罩、模态交互和退出。业务视觉不同时仍能共用同一套实例管理。 | 保留 |

A01 于 2026-12-02 补充正文布局的验收。短确认框保持静止。窗口较矮或字号较大时，只有放不下的正文可以滚动，打开弹窗即可操作底部按钮。[与 SwiftUI 原型的差异](prototype.md#与正式版的差距) · [可运行示例](../examples/Guideline/App/Recipes/AlertRecipes.swift)

A01、A03 的内置外观以系统确认框为参照，状态提示保留按内容收窄的能力。2026-12-11 确认内容默认始终居中，避免添加正文时整组内容意外换边。对齐属于内置样式的全局配置，保留宿主和单次请求覆盖能力。Guideline 的「Alert → 文字、图标与按钮」只演示全局的「居中／阅读起始侧」，不提供「自动」或单次对齐覆盖。阅读起始侧随语言方向切换，图标和文字一起对齐。卡片材质和确认按钮样式可独立选择，同一按钮样式也可用于业务页面、横幅或面板。[宽度与按钮布局](prohud-adjustments.md#a01-确认框和状态提示的宽度)

[Alert 默认布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertDefaultLayout.swift) · [叠层](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertManager.swift) · [页面内嵌与自定义](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L333)

## Sheet 操作表

2026-12-12：确认采用原生容器优先，并提升到 iOS 18 同代最低系统。以下取舍取代早期自绘 Sheet 的布局、背景点击和堆叠动效约定。保留嵌套是为了支持既有的子任务返回流程；新增业务仍优先使用单个 Sheet。

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| S01 | 标题、副标题、正文、控件和按钮按追加顺序排列，可反复添加；反复设置 target.title 也会追加标签 | 插入两组标题、正文和选项，按顺序读出各组并选择第二组 | 调整。支持按顺序组织多组标题、正文、控件与操作。给同一标题属性赋新值应原位替换，多标题由显式追加表达。 [前后差异与理由](prohud-adjustments.md#s01-sheet-标题赋值和追加段落) | 调整 |
| S02 | 默认点背景关闭；背景回调接管关闭决定，可以校验、给出提示或手动 pop | 未选择时点背景显示提示并留在表单，选择后点按钮关闭 | 调整。原生 Sheet 的背景与关闭由系统管理，不再调用 onBackgroundTap；isRemovable 控制交互关闭，按钮和程序关闭仍可用。 | 调整 |
| S03 | 每张 Sheet 独立展示，可叠加，也可从面板打开 Alert 后回到原表单 | 第一层选择一项，再开第二层或确认框；仅关闭顶层，继续操作第一层 | 保留业务流程，使用原生嵌套。关闭顶层保留前层草稿，关闭父层同时结束子层；Alert 可在当前 Sheet 上确认并返回。 | 调整 |
| S04 | 默认底部卡片，外边距 16 pt、圆角 32 pt、内边距 24 pt、最大宽 500 pt。宽屏 iPad 满足宽度条件时居中 | 手机竖横屏和 iPad 宽、窄窗口分别打开，同步调圆角及屏幕边距 | 调整为原生布局。默认内容适配，可配置 sheetDetents、内容宽高约束和原生圆角；bottom、center 弃用并映射 automatic，外边距由系统决定。 | 调整 |
| S05 | 可全屏展示，默认内容按安全区留白 | 手机横竖屏打开全屏页，检查四边、刘海和底部按钮。横向边距差异见 R14 | 保留。支持的平台使用原生 fullScreenCover，macOS 使用原生 Sheet；背景填满呈现容器，内容内边距在原生安全区内应用一次。 | 调整 |
| S06 | stackDepthEffect 可在面板出现时缩放并圆角化业务窗口，默认关闭 | 连开两层，应用切后台再返回，再逐层退出，观察业务窗口外观 | 废弃。移除通过修改整个业务窗口形成的堆叠效果。Sheet 的层级景深改由系统原生呈现管理。 | 废弃 |
| S07 | 卡片背景与整窗遮罩可分别设色、模糊、透明；可在内容下放图片 | 透明整窗遮罩上显示图片卡片，切换毛玻璃并点背景，分别核对视觉和交互 | 调整。保留面板玻璃、模糊、纯色、渐变及自定义 ShapeStyle；遮罩改由系统管理。macOS 呈现背景不透明，自定义整卡可自行绘制内容背景。 | 调整 |
| S08 | 可混排 UIKit 控件、设置指定控件后的间距，也能用一个自定义视图替换全部默认内容 | 操作表内选环境、拖滑杆；另开只含一张定高图片的面板 | 保留。表单控件可混排，自定义内容可占满整张面板，UIKit 接入保留实际控件交互。 | 保留 |

[Sheet 默认布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetDefaultLayout.swift) · [面板交互](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetTarget.swift) · [堆叠动效](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetManager.swift) · [内容插入](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetConvenienceLayout.swift)

## 操作、外观和开发者扩展

| 编号 | 旧能力及边界 | 用什么操作判断取舍 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| D01 | Alert、Toast、Sheet 的按钮可接受业务回调；未传 handler 默认关闭，传入后由业务决定 | 一个按钮立即关闭，一个留在原卡片并改内容，一个等待确认后关闭 | 保留。无 handler 的按钮默认关闭；有 handler 时由业务选择继续编辑、显示确认或关闭。 | 保留 |
| D02 | 内置 tinted、gray、destructive、filled、light、plain 六种动作样式，部分可自选背景或文字色 | 在确认、取消和删除操作中对照字色、底色、内边距及可辨识度 | 调整。内置普通、取消、危险等动作语义。六种旧视觉可由按钮主题或自定义样式表达。 [前后差异与理由](prohud-adjustments.md#d02-按钮含义与外观分别如何指定) | 调整 |
| D03 | 可追加按钮、按索引插入、按 id 前后插入；不同组件的相对插入差异见 R04 | A、C 之间插入 B，确认最终显示顺序并实际点击 B | 调整。按稳定业务 id 排列按钮，更新一组有序操作即可实现前后插入；保留点击顺序和身份。 [前后差异与理由](prohud-adjustments.md#d03-如何在两个按钮之间插入操作) | 调整 |
| D04 | 可按 id 查按钮、改标题和样式、启用或禁用，再选择性删除一个、多个或全部按钮 | 加标题、滑杆和两按钮，只改第二个、删除第一个，最后清除按钮并检查滑杆 | 保留。业务可按稳定 id 更新按钮的文字、样式和可用性；只清除操作时保留其他内容及其状态。 | 保留 |
| D05 | 可获取实际 UIButton，单独监听按下、松开（含外部）、内部松开，支持按压和禁用反馈 | 按住滑出后松开、直接点按、禁用后点按，核对收到的事件 | 废弃。通用 Action 只提供激活与禁用语义。依赖按下、移出和松开时机的业务可嵌入自己的 UIKit 或 SwiftUI 控件。 | 废弃 |
| D06 | 每类 Configuration.global 保存该类默认配置闭包，可替换；新配置采用新默认，单实例还能覆盖 | 全局改 Toast 标题字号，只让其中一条使用小字号，再换全局配置并新建 | 调整。提供可复用主题，优先级为单实例、宿主、应用默认。两个窗口可同时使用不同主题。 [前后差异与理由](prohud-adjustments.md#d06-两个窗口使用不同的主题) | 调整 |
| D07 | 支持明暗动态色、主次文字色、主题色、卡片颜色、连续圆角及图标尺寸；可直接修改 UIKit 视图 | 切系统外观；同主题两条通知只改一条图标尺寸和圆角，确认作用范围 | 保留。团队可统一覆盖颜色、图标和圆角，支持明暗外观及单实例覆盖。 | 保留 |
| D08 | 标签、按钮及栈可经回调定制。区分单段文本、标题、正文、Sheet 副标题和 Toast 的信息栈 | 分别展示单段与双段文字，设不同字体、行数、轴向及间距，观察哪些控件生效 | 调整。以标题、正文、副标题、操作等可见角色设置样式。需要直接操作标签或栈时走自定义内容。 [前后差异与理由](prohud-adjustments.md#d08-标题和正文样式如何生效) | 调整 |
| D09 | 可调卡片/文本内边距、宽高约束，并为指定元素设置局部间距。各组件实际读取的配置不同 | 增大正文边距，只在末个按钮前加间隔，检查紧凑和宽屏布局 | 保留。常见卡片尺寸与边距能配置，更细的逐元素约束由自定义内容负责。 | 保留 |
| D10 | 支持分别配置入场、退场、刷新动画时长；组件有独立默认值和动画形式 | 分别设短入场、长退场、慢刷新，用三次不同操作观察 | 保留。入场、退场、内容更新可分别设置；系统要求减少动态效果时仍能完成展示与关闭。 | 保留 |
| D11 | 可在配置中接管 reloadData，按实例返回 true 自行布局或返回 false 继续默认布局 | 应用登记一次品牌横幅，字符串和显式普通模型均命中。再用条件只覆盖指定 id | 调整。保留集中选择并接管布局的能力。规则按组件、原始模型和业务 id 匹配，命中后返回整卡。窗口、队列和计时由 Cast 接管。 [前后差异与理由](prohud-adjustments.md#d11-集中选择并接管布局) | 调整 |
| D12 | 可定义业务模型工厂及自定义 Provider/Target，重写展示条件或外观。PHDemo 的消息、确认删除、音视频开关和渐变样式是扩展示例 | 外部客户端封装业务提示，关闭业务开关后抑制展示；另用业务胶囊连续上报状态 | 调整。业务 struct 或 enum 可直接登记生成器，也可以显式转换后交给普通模型生成器。条件、业务工厂和展示许可可组合使用。 [前后差异与理由](prohud-adjustments.md#d12-业务提示如何复用) | 调整 |
| D13 | 旧 Swift/UIKit 接口包括具体 Target、Button 子类、视图栈和可重写方法；部分声明供 Objective-C 调用 | 为决定保留的调用形态写外部客户端片段；允许换写法的逐项给出迁移示例 | 调整。SwiftUI 与 UIKit 共用泛型请求、登记与结果。旧 Target、Manager、样式和布局入口的替代写法列入迁移对照。 [迁移说明](../README.md#旧-api-对照) | 调整 |

[公共配置](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/Configuration.swift) · [Action](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/Action.swift) · [按钮触控](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Views/Button.swift) · [相对插入协议](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Protocols/ConvenienceLayout.swift) · [历史调用对照](api.md)

## 旧缺陷线索与回归预期

“4.1.0 证据”指出旧代码中的路径或触发条件。其中涉及时序、焦点和布局的现象属于回归输入。实际执行过的 Cast 用例和待实测的视觉条件见[验证记录](verification.md#本轮取舍的回归结果)。

| 编号 | 4.1.0 证据与触发条件 | 回归预期 | Cast 行为及迁移说明 | 已确认决定 |
| --- | --- | --- | --- | --- |
| R01 | 首次带 id 展示先查询，未命中后在 Task 内创建。无间隔连续提交两次可能双建。旧 Toast 防重 Demo 两次之间等了一秒。[ToastProvider](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastProvider.swift) | 同宿主同种类同 id 最终只有一项，显示第二份内容；Sheet.lazyPush 也测首次连发 | 采用。验收连续首次提交，同 id 只出现一项，最新内容可见。 | 采用 |
| R02 | 查找遍历所有 scene；延迟创建读取可变 workspace；Toast 的延迟重排任务也跨 scene 共用。A、B 两窗连续展示同名条目、各自调高并更新。[场景选择](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Utils/AppContext.swift) · [重排任务](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastManager.swift) | 默认操作绑定发起宿主，两边独立更新、补位；若保留全局查找，单独定义它的范围 | 采用。宿主切换、同时重排及旧窗口关闭分开验证；显式跨宿主查询按 H06 验收。 | 采用 |
| R03 | 共用窗口初始化时先成为 key 再 resign。系统输入焦点的实际结果需要 UI 验证。在页面和系统 Sheet 的输入框输入“甲”，显示通知后直接输入“乙”。[窗口初始化](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Views/Window.swift) | 原输入框保持焦点，结果为“甲乙”，用户无需再点输入框；卡内按钮仍可点击 | 采用。在普通页面、系统 Sheet 输入框分别实际连续打字一次，再检查横幅按钮。 | 采用 |
| R04 | Toast 按钮加入 actionStack，按 id 查改删却检查 contentStack；相对插入还依赖其未遵循的内部协议。remove(.all) 遍历内容栈。[Toast 按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastConvenienceLayout.swift) · [相对插入](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Protocols/ConvenienceLayout.swift) | 两个按钮可分别查改、相对插入和删除；清空按钮后仍有正文与图标 | 采用。以重排、删除后的可见内容及实际点击回调验收，覆盖 Toast。 | 采用 |
| R05 | Sheet 从按钮子集取索引再访问全部子视图；Alert 操作区混有 UIView 时也有索引错位；清空操作会遍历所在栈。用标签、滑杆、A、B 混排后改单项并清空。[Sheet](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetConvenienceLayout.swift) · [Alert](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertConvenienceLayout.swift) | 按 id 只命中对应按钮，移除全部按钮仍保留其他控件及顺序 | 采用。在混有表单控件的 Sheet 和 Alert 中分别验证，保留下方滑杆的值。 | 采用 |
| R06 | 非正 duration 的延迟 pop 未保存可取消句柄；同 Target 迅速替换为长时模型后，旧回调仍可能关闭当前展示。[超时路径](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/BaseViewModel.swift) | 先决定 M09 的数值语义；更新、关闭后同 id 重建，旧超时均只能作用于原展示版本 | 采用。旧超时在内容更新或同 id 重建后返回，新一轮展示存续到自己的截止时间。 | 采用 |
| R07 | 同一模型再次 countdown 会启动另一条递归回调，已排定的回调读取当前 progress。退场也未自动取消这个循环。[倒计时实现](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/BaseViewModel.swift) | 重启后按新截止时间完成一次；关闭或换模型后旧任务停止修改内容 | 采用。重启、关闭和宿主退出均使旧倒计时失效；新一轮自然完成一次。 | 采用 |
| R08 | 默认网络回调直接写 imageView。A 图请求发起后换 B 图，令 A 最后返回。[默认图片加载](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/Configuration.swift) | B 始终保留；换成本地图、清空图标、关闭后同 id 重建也能拒绝旧结果 | 采用。让旧图最后返回，分别覆盖换 URL、换本地图、清空、关闭后重建。 | 采用 |
| R09 | 可 find 排队 Capsule，但待显示 Target 的 pop 要求有 attachedWindow，无法用这条路径出队。[队列与 pop](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleManager.swift) | 若支持取消排队，让 B 在 A 显示时被取消，A 退出直接出现 C | 采用。排队时取消 B，后续看到 A、C；B 的关闭回调只触发一次。 | 采用 |
| R10 | Sheet 退场完成闭包写回开始退场时的窗口数组。让 A 退场期间打开 B，或令两个退场回调交错。[退场写回](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetManager.swift) | 先退场的回调只移除 A；B 仍可被查找、操作和关闭，已退出项不会重新登记 | 采用。A 退场期间创建 B，退场完成后 B 仍可找、可点、可关。 | 采用 |
| R11 | Toast 提供五个生命周期注册入口，但 push/pop 仅显式调用 didAppear/didDisappear，另在加载时发 didLoad。[ToastManager](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastManager.swift) | 按 H09，实例退出时通知一次；原位更新时保持打开，不触发关闭通知 | 调整。依 H09 验收一次关闭通知，覆盖主动关闭、超时、覆盖与宿主退出。原五个 UIKit 事件退出公共契约。 [前后差异与理由](prohud-adjustments.md#r11-生命周期回归的验收对象) | 按 H09 调整 |
| R12 | Toast 的默认退场时长读取入场配置；中部 Capsule 退场也改读入场时长。分别设置 0.1 秒入场与 1 秒退场。[Toast 配置](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastConfiguration.swift) · [Capsule 退场](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleManager.swift) | 两段时长独立生效，完成回调跟随实际动画 | 采用。用显著不同的进退时长检查视觉转场；减少动态效果时能正常结束。Cast 的业务关闭通知按 H09 在实例移出管理后触发。 | 采用 |
| R13 | 旧 Demo 明示 Sheet 深度效果切后台有显示问题。退场直接恢复 identity 和零圆角；嵌套面板或业务窗口原有自定义样式时可能提前或错误恢复。[旧 Demo 说明](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L90) · [恢复逻辑](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetManager.swift) | 开两层，切后台再回来，关一层仍有应有深度，最后关闭恢复原变换、圆角及裁剪状态 | 随 S06 废弃旧效果。保留一条宿主验收，开关 Sheet 和切前后台均保持业务窗口原有外观。 | 随 S06 废弃旧效果 |
| R14 | Sheet 全屏宽布局分支在已有左右内边距上再次加了自身；设左右内边距各 24 pt，观察横竖屏。[安全区计算](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetDefaultLayout.swift) | 每侧仅叠加一次约定的内容边距和安全区 | 采用。横屏各侧只计算一次安全区和内边距。 | 采用 |
| R15 | Sheet.add(message:) 调用标题样式钩子；add(title:) 经副标题入口后再应用标题样式。[标签创建](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetConvenienceLayout.swift) | 标题、副标题、正文使用各自约定的排版，单独调整正文不影响标题 | 采用。为三种文本角色设置明显不同的样式，一次验证角色对应关系。 | 采用 |
| R16 | Capsule 只在新文字非空时给 label 赋值。让有文字的同 id 胶囊切成纯图标。[刷新路径](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleDefaultLayout.swift) | 旧文字和占位一起消失，窗口按新内容测量 | 采用。由长文切纯图标，旧文字和原占用宽度同时消失。 | 采用 |
| R17 | Toast 拖动一开始取消计时，只在 recognized 分支回弹并重启。用系统中断使手势进入 cancelled 状态。[拖动状态](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastTarget.swift) | 手势取消后回到布局位置，恢复选定的超时策略 | 采用。系统取消手势时回到布局位置，并依 T05 重新计时。 | 采用 |
| R18 | Alert.pop 在移除后才完成动画。数组仅剩一项时移除逻辑直接清空，旧 Target 又可回退查找当前 Alert 窗口。连开 A、B，连续对 A 调用两次 pop。[移除逻辑](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertManager.swift) · [窗口查找](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertWindow.swift) | 重复关闭只作用于原实例一次，B 仍可见并可操作 | 采用。关闭操作对实例幂等，重复关闭和已失效的句柄都不能移除另一层。 | 采用 |

## 如何用本表验收下一次重构

从变更影响的编号开始，用该行的操作和预期选择用例。涉及源码兼容时，用仅 `import Cast` 的客户端编译并调用。涉及键盘和窗口归属时，从对应 Demo 首页操作。涉及时间和任务顺序时，分别控制到期、关闭、重建和回调返回。[本轮回归和待验条件](verification.md#本轮取舍的回归结果)

例如 R10 要在 Sheet A 退出时打开 B，再让 A 的旧句柄尝试关闭。此时应能找到 B、点击 B 的按钮并关闭 B。每次验收应记录编号、平台、宿主和实际观察到的结果。
