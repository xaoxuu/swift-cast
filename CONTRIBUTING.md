# 贡献 Cast

## 提交与 Pull Request

按可独立评审和回退的目的组织提交。行为修改、对应测试和示例可以一起提交。暂存后用 `git diff --cached` 核对实际范围。标题写清具体变化，例如「关闭顶层 Alert 后恢复上一层的操作」。团队也可以采用 `fix(alert): …` 等前缀。

PR 说明应让评审者能回答以下问题。篇幅随改动大小调整，修正一个示例链接可以一句话写完。

- **为什么改，调用方会看到什么？** 内部重构给出用于前后对照的行为。公开用法调整给出旧调用的影响和可用的新写法。
- **本次目标覆盖完整了吗？** 移植或重做已有功能时，标出参照版本、目标中各项能力在新版本的入口，以及有依据的平台差异。一个页面可以承载多种场景。若仍有应交付的场景缺失，继续作为进行中的工作。
- **如何复核？** 写出实际运行的测试及平台。交互改动给出从 Demo 入口开始的操作和预期结果。文档改动说明核对过的链接、接口或片段。[验证指南](docs/verification.md)

## 合并验证

面向 `main` 的 PR 在创建、重新打开或推送新提交时运行 [Merge validation](.github/workflows/merge-checks.yml)。合并队列的候选提交和推送到 `main` 的提交也会运行。**Cast merge checks** 汇总以下检查，全部成功才通过。

- macOS 单独运行 Cast 包测试。iOS 上的 Cast、Guideline 和 Usage_Rela 各用独立模拟器，分别验证库、SwiftUI 与 UIKit 交互、团队业务场景。
- macOS、watchOS、tvOS 和 visionOS 分别构建 Guideline 及其 Cast 依赖。Guideline 使用原生 macOS 目标，Mac Catalyst 单独构建 Cast 包。

单项失败时，其他任务继续执行。iOS 测试失败后，可在该次运行的 Artifacts 中下载对应方案的测试结果，解压后用 Xcode 打开 `.xcresult` 查看断言和截图。结果保留 7 天。修复后可按[验证指南](docs/verification.md)复测。平台、入口或工程结构调整时，同步更新工作流。

评审时对照需求和实际入口检查覆盖范围，CI 只能验证已编入流程的场景。需要 GitHub 强制执行合并检查时，在首次远端运行后将 **Cast merge checks** 设为 `main` 的必需检查。
