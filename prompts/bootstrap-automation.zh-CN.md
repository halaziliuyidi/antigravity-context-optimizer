# 一键自动化工程基建落地提示词（中文版）

在 **Google Antigravity 客户端** 打开你的项目，新建一个空白聊天窗口，直接复制下方第一部分的提示词发送。在右侧审阅并批准生成的 Implementation Plan 后，Agent 将自动适配你的项目技术栈完成全部部署与自检。

---

## 第一步：自动化基建部署提示词（直接复制发送）

```markdown
/plan 你现在是本项目的 AI 工程效能架构师。请为当前工作区构建一套“全自动、低上下文损耗”的 Antigravity 原生工程基建，彻底消除主会话盲搜代码、裸跑高噪音终端命令以及人工跨窗口测试交接的开销。

请全程基于当前仓库的实际技术栈与操作系统环境自动适配（不要硬编码无关工具链），按以下 5 个阶段生成计划并在获批后落地：

### 阶段 1：轻量级环境与规则审计（严禁通读业务源码）
1. 仅检查根目录构建/包管理配置文件、操作系统环境，以及现有的 `AGENTS.md`、`GEMINI.md`、`.agents/` 目录结构。
2. 识别本项目实际使用的核心验证命令（编译/构建检查、静态检查/Lint/Typecheck、单元/集成测试）。
3. 审计现有规则文件：
   - 清理常驻规则中的 `@[label](path)` 全文硬内联语法，排查是否存在强制每次对话结束写长篇交接报告的 `always_on` 高损耗规则；
   - 检查 `.agents/rules/` 是否符合一级扁平扫描规范、YAML Frontmatter 的 `trigger` 值是否为合法的 `snake_case`（`always_on` | `model_decision` | `glob` | `manual`）；
   - 检查所有 `glob` 子模块规则末尾是否存在“要求在主会话裸跑全量构建/测试命令”的冲突语句，列入改造计划；如有旧版 `.agents/workflows/`，列入向 `.agents/skills/` 的迁移计划。

### 阶段 2：构建“静默验证黑盒 Skill”（封杀终端日志洪峰）
在 `.agents/skills/quiet-verify/` 下创建渐进式披露技能包：
1. 在 `.agents/skills/quiet-verify/scripts/` 下编写匹配当前操作系统的黑盒包装脚本：
   - 封装本项目的【静态/编译检查】与【测试运行】（支持传入目标模块或单测过滤参数）；
   - 内部开启底层工具的静默/简短报错模式（Quiet / Short format），屏蔽所有进度条、构建过程与通过用例的冗余输出；
   - 成功时仅输出单行 `[PASS] <阶段> verified`；失败时仅提取核心错误定位（`文件:行号: 原因`）并强制截断输出（最多保留前 25 条错误 + 末尾汇总行）。
2. 创建 `.agents/skills/quiet-verify/SKILL.md`：包含标准 YAML Frontmatter（`description` 需含排除条件防误触发），正文强制规定将脚本作为纯黑盒调用，严禁无故读取包装脚本源码，严禁绕过脚本在终端裸跑原生全量 Verbose 命令。

### 阶段 3：部署双核心隔离 Subagents
在 `.agents/agents/` 一级目录下创建两个子智能体（关键铁律：**两个文件的 YAML 头部均严禁手写 `tools:` 字段**，确保安全继承全套内置工具，杜绝未知工具名挂起或因缺失终端权限触发临时降级预案）：
1. `.agents/agents/codebase-scout.md`：
   - YAML：`name: codebase-scout`、`subagent: true`、`mainAgent: false`、`commandExecutionPolicy: off`，配精准 `description`。
   - 提示词：锁定纯只读边界，严禁修改文件；在独立上下文检索后仅向主会话回传 `<= 600` Tokens 的文件路径、精确行号、接口签名与影响面摘要，禁贴大段源码。
2. `.agents/agents/qa-verifier.md`：
   - YAML：`name: qa-verifier`、`subagent: true`、`mainAgent: false`、`commandExecutionPolicy: auto`、`skills: ["//.agents/skills/quiet-verify"]`，配精准 `description`。
   - 提示词：严禁篡改业务源码；必须优先调用 `quiet-verify` 黑盒脚本验证；消化报错后仅向主会话回传 `<= 500` Tokens 的 `[PASS]` 或 `[FAIL] 文件:行号 + 根因与最小修复建议`。

### 阶段 4：固化常驻自动委派路由协议
将根目录常驻规则（`AGENTS.md` 或 `GEMINI.md`）总行数控制在 100 行以内，并在末尾追加不超过 15 行的 `## Automated Workflow Routing` 章节（同时修正其他 `glob` 规则末尾的验证指令使之对齐）：
1. **探索自动化**：凡涉及跨 2 个以上未知文件的定位或调用链摸排，主会话禁止亲自盲搜遍历，必须自动调用 `invoke_subagent` 派发 `codebase-scout`。
2. **验证自动化**：凡完成代码变更需验证编译、Lint 或测试，主会话禁止在终端裸跑原生命令，必须委派 `qa-verifier`（同一会话二次复测优先唤醒处于 `Idle` 状态的现有 `qa-verifier` 实例）。
3. **交接轻量化**：严禁自动生成叙事性工作总结 Markdown 落盘；跨阶段状态同步一律以 `git status / git diff --stat` 与 Plan Artifact 为准。

### 阶段 5：直连冒烟自检交付
文件写入后，直接通过 `invoke_subagent` 直连调用预定义的 `qa-verifier`（严禁调用 `define_subagent` 创建临时替代品）试跑一次 `quiet-verify` 轻量级检查，确认无权限降级且输出已被严格截断降噪，最后汇报变更文件清单与常驻规则当前总行数。
```

---

## 第二步：30 秒日常窗口自动化验收（可选）

部署完成后，再开一个**全新的日常开发窗口**，发送下面一句话验收“零人工干预”的自动调度效果：

```markdown
请帮我梳理一下本项目中核心入口模块的初始化调用链，并运行一次项目的基础编译/静态检查确认当前工作区状态正常（不要修改任何代码）。
```

### 验收通过标准：
1. 输入框上方自动弹出 **Subagent 状态胶囊**，主会话未在主窗口刷屏读文件，而是自动派发了 `codebase-scout`；
2. 随后自动直连唤醒预定义的 `qa-verifier`（未走临时降级预案）通过 `quiet-verify` 完成检查；
3. 主窗口仅留下精炼的坐标摘要与单行 `[PASS]`，主线上下文几乎零多余损耗。
