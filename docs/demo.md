# ProHUD 4.1.0 Demo 用例目录

下列条目按 PHDemo 四个页面的菜单顺序排列。每个链接指向 4.1.0 中注册该示例的源码行。示例标题保留原文，其中关于实例数量的旧文案可对照[组件行为](components.md)。

评审编号对应[ProHUD 特性取舍表](prohud-feature-decisions.md)。同一菜单可同时体现多项行为。

## Capsule

| 菜单分组 | 示例 | 评审编号 |
| --- | --- | --- |
| 默认布局：纯文字 | [一条简短的消息](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L24) | H01、C05 |
| 默认布局：纯文字 | [一条稍微长一点的消息](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L30) | H01、C05 |
| 默认布局：纯文字 | [延迟显示](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L37) | H02 |
| 默认布局：纯文字 | [（限制1行）状态胶囊控件，用于状态显示，一个主程序窗口只有一个状态胶囊实例。](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L45) | C05、D08 |
| 默认布局：图文 | [短的消息](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L56) | M01、M05 |
| 默认布局：图文 | [下载进度](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L59) | M06、H08 |
| 默认布局：图文 | [倒计时3s](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L69) | M07、C05 |
| 默认布局：图文 | [倒计时10s](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L80) | M07、M10 |
| 默认布局：图文 | [接口报错提示](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L91) | M01、D12 |
| 默认布局：图文 | [（默认）状态胶囊控件，用于状态显示，一个主程序窗口只有一个状态胶囊实例。](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L94) | C05、D12 |
| 默认布局：图文 | [（限制1行）状态胶囊控件，用于状态显示，一个主程序窗口只有一个状态胶囊实例。](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L97) | C05、D08 |
| 不同位置、不同动画 | [顶部，默认动画](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L107) | C01、C06 |
| 不同位置、不同动画 | [中间，默认动画](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L110) | C01、C06 |
| 不同位置、不同动画 | [中间，黑底白字，透明渐变](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L113) | C06、D07 |
| 不同位置、不同动画 | [底部，渐变背景，默认回弹滑入](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L140) | C06、C07、D07 |
| 自定义子类，队列推送 | [视频采集，title:开](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L172) | C03、D12 |
| 自定义子类，队列推送 | [视频推流，title:开](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L175) | C03、D12 |
| 自定义子类，队列推送 | [音频采集，title:开](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L178) | C03、D12 |
| 自定义子类，队列推送 | [音频推流，title:开](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L181) | C03、D12 |
| 自定义子类，队列推送 | [视频采集，title:关](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L185) | C03、D12 |
| 自定义子类，队列推送 | [视频推流，title:关](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L188) | C03、D12 |
| 自定义子类，队列推送 | [音频采集，title:关](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L191) | C03、D12 |
| 自定义子类，队列推送 | [音频推流，title:关](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L194) | C03、D12 |
| lazy push | [以当前代码位置作为唯一标识符](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L201) | H04、H05 |
| lazy push | [指定id=a, haha](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L205) | H04、H05 |
| lazy push | [指定id=a, hahahahahaha](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L208) | H04、H05 |
| 网络图片 | [设置iconSize以修改默认约束尺寸](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoCapsuleVC.swift#L214) | M03、C05 |

## Alert

| 菜单分组 | 示例 | 评审编号 |
| --- | --- | --- |
| 纯文字 | [只有一句话](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L31) | M01、M09 |
| 纯文字 | [标题 + 正文](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L34) | M01、A01 |
| 图文弹窗 | [纯图标](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L44) | M02、M05 |
| 图文弹窗 | [图标 + 文字](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L47) | M06、H08、D01 |
| 图文弹窗 | [图标 + 标题 + 正文](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L62) | M01、M02 |
| 文字 + 按钮 | [只有一小段文字 + 无背景色按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L71) | A01、D02、D09 |
| 文字 + 按钮 | [只有一段文字 + 无背景色按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L101) | A03、D02 |
| 文字 + 按钮 | [只有一段文字 + 3个无背景色按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L131) | A03、D02、D08 |
| 文字 + 按钮 | [只有一段文字 + 按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L187) | D01、D02 |
| 文字 + 按钮 | [标题 + 正文 + 按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L194) | D01、D02 |
| 图标 + 文字 + 按钮 | [操作成功](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L206) | M02 |
| 图标 + 文字 + 按钮 | [操作失败](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L209) | M02、D01 |
| 图标 + 文字 + 按钮 | [警告](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L216) | M02、D02 |
| 图标 + 文字 + 按钮 | [确认选择](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L222) | D02、D12 |
| 图标 + 文字 + 按钮 | [确认删除](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L228) | D02、D12 |
| 控件管理 | [按钮增删改查](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L238) | D03、D04 |
| 控件管理 | [更新文字](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L265) | A04 |
| 控件管理 | [在弹出过程中增加元素](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L286) | A04、H09 |
| 实例管理 | [多层级弹窗](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L300) | A02 |
| 实例管理 | [弹出loading，如果已经存在就更新](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L312) | H05、D04 |
| 放在特定页面 | [放在一个VC中](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L334) | A06 |
| 自定义视图 | [自定义控件](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L352) | A05 |
| 自定义视图 | [圆角半径](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L381) | A05、D07 |
| 自定义视图 | [完全自定义容器](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoAlertVC.swift#L404) | A07、D11 |

## Sheet

| 菜单分组 | 示例 | 评审编号 |
| --- | --- | --- |
| 默认布局 | [标题 + 正文 + 按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L20) | S01、S03、D01 |
| 默认布局 | [放置自定义控件](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L35) | S08 |
| 事件管理 | [拦截背景点击事件](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L69) | S02 |
| 自定义样式 | [堆叠样式](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L90) | S06 |
| 自定义样式 | [圆角半径 & 屏幕边距](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L109) | S04、D07 |
| 自定义样式 | [卡片背景样式](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L152) | S07 |
| 自定义样式 | [自定义卡片背景](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L175) | S07、H09 |
| 自定义样式 | [透明背景](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L200) | S07、S02 |
| 自定义样式 | [自定义布局](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L209) | S08 |
| 自定义样式 | [全屏Sheet](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoSheetVC.swift#L222) | S05 |

## Toast

| 菜单分组 | 示例 | 评审编号 |
| --- | --- | --- |
| 默认布局 | [标题 + 正文](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L122) | T02、D12 |
| 默认布局 | [防止重复](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L125) | H05、D12 |
| 默认布局 | [一段长文本](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L131) | H01、T02 |
| 默认布局 | [图标 + 标题 + 正文](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L136) | M06、H08 |
| 默认布局 | [倒计时](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L152) | M06、M10 |
| 默认布局 | [图标 + 一段长文本](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L163) | M01、T02 |
| 默认布局 | [网络图标 + 一段文本](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L166) | M03 |
| 事件管理 | [点击事件](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L172) | T03 |
| 事件管理 | [增加按钮](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L182) | T06、D01、H10 |
| 事件管理 | [禁止手势移除](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L222) | T04、T06 |
| 实例管理 | [多实例共存](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L237) | T01 |
| 实例管理 | [不存在就创建，存在就更新](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L242) | H05 |
| 实例管理 | [如果存在就更新，如果不存在就忽略](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L246) | H06、H08 |
| 实例管理 | [移除指定实例](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L252) | H06 |
| 自定义视图 | [图片](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L260) | T07 |
| 自定义视图 | [修改内边距](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L273) | T02、D09 |
| 自定义视图 | [修改左右外边距](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L278) | T02、D07 |
| 自定义视图 | [圆角半径](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L284) | D06、D07 |
| 自定义视图 | [其它控件](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L321) | T07、D05 |
| 自定义视图 | [卡片背景样式](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L367) | D07 |
| 自定义视图 | [共享配置](https://github.com/xaoxuu/ProHUD/blob/4.1.0/PHDemo/PHDemo/DemoToastVC.swift#L386) | D06、D08 |
