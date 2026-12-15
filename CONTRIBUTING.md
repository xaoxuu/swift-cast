# 贡献 Cast

新增或修改公开 API 时，请按[公开 API 的文档注释](AGENTS.md#公开-api-的文档注释)为每个声明和重载同步维护英文、简体中文、繁体中文三语 Swift 文档注释。

## 提交与 Pull Request

按可独立评审和回退的目的组织提交。行为修改、对应测试和示例可以一起提交。暂存后用 `git diff --cached` 核对实际范围。标题写清具体变化，例如「关闭顶层 Alert 后恢复上一层的操作」。团队也可以采用 `fix(alert): …` 等前缀。

PR 说明应让评审者能回答以下问题。篇幅随改动大小调整，修正一个示例链接可以一句话写完。

- **为什么改，调用方会看到什么？** 内部重构给出用于前后对照的行为。公开用法调整给出旧调用的影响和可用的新写法。
- **本次目标覆盖完整了吗？** 移植或重做已有功能时，标出参照版本、目标中各项能力在新版本的入口，以及有依据的平台差异。一个页面可以承载多种场景。若仍有应交付的场景缺失，继续作为进行中的工作。
- **如何复核？** 写出实际运行的测试及平台。交互改动给出从 Demo 入口开始的操作和预期结果。文档改动说明核对过的链接、接口或片段。[验证指南](docs/verification.md)

## 合并验证

面向 `main` 的 PR 在创建、重新打开或推送新提交时运行 [Merge validation](.github/workflows/merge-checks.yml)。合并队列的候选提交和推送到 `main` 的提交也会运行。**Cast merge checks** 在一台 macOS 执行机上运行 `swift test`，再用 `build-for-testing` 编译 iOS 包和测试目标。两步都成功才通过。日常检查不启动模拟器。

改动布局、动效、平台适配或示例时，按[验证指南](docs/verification.md)在本地运行受影响的测试，并在 PR 中写明设备和结果。需要完整回归时，在 GitHub 的 **Actions → Merge validation → Run workflow** 选择分支运行。除日常检查外，还会执行以下任务。

- 在独立的 iOS 模拟器上分别运行 Cast 包测试、Guideline 和 Usage_Rela 界面测试。
- 在 macOS、watchOS、tvOS 和 visionOS 上构建 Guideline 及其 Cast 依赖，在 Mac Catalyst 上构建 Cast 包。

手动运行时请核对整个工作流的结果。iOS 测试失败后，可在该次运行的 Artifacts 中下载对应方案的测试结果，解压后用 Xcode 打开 `.xcresult` 查看断言和截图。结果保留 7 天。

评审时对照需求和实际入口检查覆盖范围，CI 只能验证已编入流程的场景。需要 GitHub 强制执行合并检查时，在首次远端运行后将 **Cast merge checks** 设为 `main` 的必需检查。
