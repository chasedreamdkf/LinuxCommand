# AGENTS.md

## 项目概览
- HarmonyOS（Stage 模型）原生 ArkTS/ArkUI 应用，只有一个模块 `entry`；不是 Web 项目。README 提到的 Vue/Web 仓库只是上游来源，本仓库没有 Vue/Vite 代码。
- 包名 `com.chasedream.linuxcommand`，SDK 26.0.0，设备类型 phone/tablet/2in1。入口 `entry/src/main/ets/entryability/EntryAbility.ets` 加载 `pages/Index`。
- `docs/README-MIGRATION.md` 记录当前实现与验证命令；`docs/项目迁移计划书.md` 是历史迁移计划，部分内容可能落后于代码。

## 构建与验证
- 仓库没有自动化测试目录（`ohosTest` target 已声明但无测试文件）。用以下命令验证：
  - `devecocli build --modules entry`
  - `devecocli check arkts`（当前 0 错误）
  - `devecocli check lint entry/src/main/ets`（规则见 `code-linter.json5`；基线已有 1 个 error 和若干性能 warning，注意区分既有问题与新回归）
- 真机/模拟器：
  - `hdc install -r entry/build/default/outputs/default/entry-default-signed.hap`
  - `hdc shell aa start -a EntryAbility -b com.chasedream.linuxcommand`
- `build-profile.json5` 被 `.gitignore` 忽略；克隆项目后从 `build-profile.json5.template` 复制过来，重新签名，保护隐私文件。

## 架构
- 分层：`model/`（`CommandRepository` 读 rawfile、提取标题/摘要并缓存索引、详情和全文文本；`CommandModel` 定义数据结构）、`viewmodel/`（搜索/详情状态与过滤逻辑）、`pages/Index.ets`、`views/`（ArkUI 组件）、`utils/`（`PrefsStore`、`Toast`）。路由名和 rawfile 路径集中在 `common/Constants.ets`。
- 只有 `pages/Index.ets` 一个页面：详情页是同一文件内的 `NavDestination`（路由名 `CommandDetail`），不是独立页面文件；新增页面/路由需在 `Index.ets` 的 `PageMap` 注册。
- 导航与布局：宽度断点由 `EntryAbility` 写入 AppStorage `currentWidthBreakpoint`；sm/xs 用 `Navigation` Stack + `pushPathByName`，md+ 用 Split + `replacePathByName`，宽屏首次进入会自动打开首个命令。收藏变更通过 AppStorage `favoriteVersion` 在详情与首页间同步。
- 离线数据在 `entry/src/main/resources/rawfile/`：`commands-index.json`（`{"commands": [...]}`，列表只读此索引）和 `commands/*.md`（当前 615 篇）。增删命令必须同时更新索引和 Markdown 文件。
- Markdown 渲染使用第三方库 `@luvi/lv-markdown-in`（`oh-package.json5` 依赖，`views/MarkdownRenderer.ets` 封装 `Markdown` + `MarkdownController`）。样式、代码块/选区复制（`pasteboard`）与超链接拦截都在该封装内；库的 `setBlockSpacing()` 返回 `void`，不能放进链式调用。文档正文由 `CommandRepository` 去掉 Setext/ATX 标题和摘要后传入，标题兼容 `name\n===` 与 `# name`。
- 收藏与最近浏览（最多 20 条）由 `utils/PrefsStore.ets` 通过 `@kit.ArkData` preferences 持久化；`init()` 幂等且读写内部会等待 ready，调用方无需先 await。全文搜索在首次开启时才一次性加载全部文档构建内存索引。

## ArkTS/ArkUI 约定
- 严格 ArkTS：变量、参数和回调返回值都显式标注类型，避免 `any`/`unknown`。统一使用 `@kit.*` 导入（如 `@kit.AbilityKit`、`@kit.ArkData`、`@kit.BasicServicesKit`）。
- 通过 `this.getUIContext().getHostContext()` 获取上下文并转为 `common.UIAbilityContext`。Toast 一律走 `utils/Toast.ets` 的 `showToast`，不要使用已弃用的全局 `promptAction.showToast`。
- 注释和 UI 文案使用中文，保持一致。

## 提交规范
- `package.json` 仅用于提交工具（commitizen/husky/commitlint/lint-staged），与构建无关，不要用它构建应用。
- Husky：`pre-commit` 运行 lint-staged（对暂存文件执行 `git diff --check`）；`commit-msg` 由 commitlint 校验 Conventional Commits，允许类型为 feat/fix/docs/style/refactor/perf/test/chore/revert/build，header 最长 180（`.cz-config.cts` subjectLimit 150）。可用 `pnpm cz` 交互式提交。
