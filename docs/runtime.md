# ProHUD 4.1.0 运行机制

## 从调用到显示

1. 在主执行器创建模型或配置闭包。Provider 收到非空的 initializer 时，在主执行器 Task 里构造 Target、执行配置并调用 push。带业务 id 的模型构造器会先查找现有实例。直接使用 Target 时，调用方控制 push 的时间。
2. Target 持有模型、配置和 UIKit 视图。模型弱引用控制器。设置模型标识后会同步给控制器。未显式指定时控制器使用创建时间生成默认字符串标识。
3. push 根据组件选取或新建窗口，建立父子关系或指定根控制器，测量布局、登记实例并执行入场动画。Capsule、Alert、Toast 在 push 时处理时长。Sheet 的内容主要来自调用方显式加入的控件。
4. 更新时由默认布局重算容器、图文、按钮或窗口尺寸。已展示的 Capsule、Alert、Toast 走默认刷新路径时会重新处理超时。替换模型与直接修改模型字段触发的工作不同，普通文本字段的修改需要调用刷新入口。
5. pop 移除条目、重排其他实例并执行退场。Alert 与 Toast 在动画之前更新登记，Sheet 在动画完成闭包里写回窗口列表。Capsule 在发起退场后即可调度同槽位的下一条。

[Provider 协议](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Protocols/Provider.swift) · [控制器](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Controllers/BaseController.swift) · [各组件实现入口](sources.md)

## 场景、窗口和层级

单窗口应用通常由 AppContext 从活跃场景集合中取最后一个。多窗口应用可用 `AppContext.workspace` 显式指定 UIWindowScene、UIView（含 UIWindow）或 UIViewController，再从其窗口解析场景。4.1.0 保存的是当前场景的全局选择。某些尺寸与重排操作还会读取这个选择。主窗口依照可见、类名为 UIWindow、层级为 normal 筛选，找不到时尺寸回退到屏幕范围。[AppContext](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Utils/AppContext.swift)

| 状态 | 存储范围 | 迁移时容易遗漏的点 |
| --- | --- | --- |
| Capsule 活动窗口 | 场景 → 位置 → 窗口 | 等候列表独立且全局，取下一项时同时匹配目标场景和位置。 |
| Alert | 场景 → 共享窗口 → 控制器数组 | 关闭顶层要露出前一张，清空后才撤掉背景。 |
| Sheet | 场景 → 窗口数组 | 每张独立退场。动画完成期间新展示的面板可能遇到旧数组写回。 |
| Toast | 场景 → 窗口数组 | 重排任务在全局合并，执行时还要考虑顶部 Capsule。两个场景连续重排值得单测。 |

4.1.0 声明的窗口层级由高至低为顶部 Capsule、Toast、系统 alert 基准、自定义 Alert、中部 Capsule、Sheet、底部 Capsule。底部 Capsule 文件的一处注释与具体常量有出入。`phCapsuleBottom` 和 `phSheet` 实际分别是 alert 层级减 25 和减 20。共用 Window 初始化会执行 `makeKeyAndVisible()` 再 `resignKey()`，系统输入框与键盘焦点是移植时的观察点。[层级常量](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Utils/Utils.swift) · [Window](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Views/Window.swift)

## 时间、进度与异步更新

- `restartTimer()` 先取消旧 Timer。正时长注册到主 RunLoop 的 common modes，触发后调用 pop。非正时长通过延时回调请求 pop。三个有超时机制的组件在替换 vm 时取消旧模型的 Timer，重新绑定模型。
- `TimeProgress` 保存 total、current 和 direction。倒计时每 0.1 秒递减一次，触发更新与完成回调。设置非正的倒计时秒数会清空进度。显示时进度环绘制在图标周围，绘制值限于 0 到 1。倒计时完成回调与 HUD 超时是两条独立路径。
- 默认网络图标请求在完成时给传入的 imageView 赋图。4.1.0 的默认回调未核对请求版本，在同一视图快速更换 URL 时可能发生旧图覆盖新图。
- BaseController 有加载、即将出现、已出现、即将消失、已消失五种注册入口。同一事件保存一个闭包。各 Manager 手动触发回调，Toast 的 push/pop 路径只显式发出 didAppear/didDisappear 两个出入场事件。业务若依赖完整事件序列，需逐组件回归。

[计时与状态更新](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/BaseViewModel.swift) · [进度模型](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Core/Models/TimeProgress.swift) · [Toast 生命周期](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastManager.swift)
