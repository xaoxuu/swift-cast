# ProHUD 4.1.0 组件行为

同一个“保存”流程可以用到四种组件。保存成功后用 Toast 告知结果，持续录制时用 Capsule 显示状态，覆盖已有文件前用 Alert 确认，选择导出格式时用 Sheet 容纳选项。下表中的时长和手势来自 4.1.0 默认实现。

| 组件 | 同一场景的实例关系 | 默认退出 | 用户输入 |
| --- | --- | --- | --- |
| Capsule | 顶、中、底各容纳一条，默认覆盖，可选择排队 | 默认 3 秒 | 配置点击回调后才启用胶囊窗口交互 |
| Alert | 多个控制器叠在同一个遮罩窗口，最后加入的位于最前 | 未指定时长时常驻，可由按钮、调用方或指定时长关闭 | 背景阻挡底层输入 |
| Sheet | 每张面板各有窗口，可叠放 | 点背景或无处理器的按钮可关闭，也可由业务决定 | 自定义背景点击回调接管默认关闭 |
| Toast | 每条一个窗口，多条在顶部纵向排列 | 默认 10 秒，也可上滑或显式关闭 | 非模态，支持卡片点击和独立操作按钮 |

## Capsule

默认位于顶部，标题和正文以空格连接到同一个标签，默认最多两行。图标支持本地图片、URL、旋转和环形进度。窗口按内容测量，默认最小高 40 pt、最大尺寸 320 × 120 pt，图标 20 × 20 pt。顶部依据安全区定位，中部略高于几何中心，底部在底部布局边距之上再预留 60 pt。[布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleDefaultLayout.swift)

同位置繁忙时，普通请求替换该窗口的内容。指定 `queuedPush(true)` 会暂存 Target，当前条目退出时取同一场景、同位置的首个等候者。顶部条目的显示、尺寸变化和关闭都会触发 Toast 重排。按标识或位置查找会包含队列里的胶囊。[管理逻辑](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Capsule/CapsuleManager.swift)

## Alert

默认卡片包含可选图标、标题、正文与操作区。最大宽度取窗口宽度的 72% 与 400 pt 中的较小值。首次展示时，紧凑布局下少于三个按钮会横排，宽布局下少于四个会横排。自定义操作区时由调用方控制。已有弹窗按深度缩小并上移，弹出顶层后重新计算其余卡片的位置。最后一个退出时释放场景的弹窗窗口。[布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertDefaultLayout.swift) · [堆叠](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Alert/AlertManager.swift)

可以直接把 AlertTarget 作为子控制器放进业务页面。此时控制器的容纳和页面退出由调用方安排。这是评估新项目内嵌能力时应保留的用例。[页面内嵌示例](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L333)

## Sheet

标题、副标题、正文、按钮和任意 UIView 按添加顺序进入同一个垂直栈。反复 `add(title:)` 会追加标签。通过 `onTappedBackground` 可让表单先校验再关闭。默认卡片外边距 16 pt、圆角 32 pt、内边距 24 pt、最大宽度 500 pt。在宽 iPad 窗口中，若卡片宽度比可用宽度少 40 pt 以上，卡片垂直居中。其他布局通常靠底。全屏模式覆盖宿主范围，再给内容计入安全区。[布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetDefaultLayout.swift) · [交互](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetTarget.swift)

`stackDepthEffect` 默认关闭。开启后入场缩放业务窗口并设置圆角，退场时恢复。嵌套面板和多窗口都需要检查恢复顺序。旧版主要通过背景、按钮及 `pop()` 退出，产品规划中如需下拉关闭，应单独定义输入与拦截规则。[动画与窗口](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Sheet/SheetManager.swift)

## Toast

默认卡片左侧可放图标，右侧是标题和正文，下方可放水平按钮。宽度为窗口宽减去左右边距后与 500 pt 取小值。默认横向边距和条目间距均为 8 pt。新条目接在已有横幅下方。顶部 Capsule 占用首位。已有条目退出或内容重测后，剩余条目向上补位。[布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastDefaultLayout.swift) · [重排](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastManager.swift)

拖动会取消计时并移动窗口。允许手势移除时，向上拖出顶部并继续上移，或向上速度超过 1200 pt/s，都会触发关闭。拖动结束且未关闭时，窗口回弹后重新计时。设置 `isRemovable = false` 仍允许卡片点击和按钮操作。[手势实现](https://github.com/xaoxuu/ProHUD/blob/4.1.0/Sources/ProHUD/Toast/ToastTarget.swift)
