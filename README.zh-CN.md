# Antigravity Context & Token Optimizer（中文指南）

[English](./README.md) | **简体中文**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)
[![Platform: Google Antigravity](https://img.shields.io/badge/Google-Antigravity-4285F4.svg)](https://antigravity.google/docs/)
[![Static Payload](https://img.shields.io/badge/常驻规则负载-%3C1%2C500_Tokens-2ea043.svg)](#4-支柱一静态底座极限瘦身压降-80-开局开销)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](./CONTRIBUTING.md)

> 一套面向 **Google Antigravity** 中大型工程的上下文架构与 Token 极致降本增效实战方案。与编程语言无关、开箱即用，致力于彻底终结“开局上下文见底”、“频繁触发被动 Compact”与“人肉跨窗口搬运交接”。

---

## 目录

1. [为什么你需要这套方案？（典型症状与收益）](#1-为什么你需要这套方案典型症状与收益)
2. [核心隔离架构全景图](#2-核心隔离架构全景图)
3. [底层病灶解剖：你的 Token 与上下文是怎么被烧穿的？](#3-底层病灶解剖你的-token-与上下文是怎么被烧穿的)
4. [支柱一：静态底座极限瘦身（压降 80%+ 开局开销）](#4-支柱一静态底座极限瘦身压降-80-开局开销)
5. [支柱二：静默验证黑盒 Skill（封杀终端输出洪峰）](#5-支柱二静默验证黑盒-skill封杀终端输出洪峰)
6. [支柱三：原生 Subagent 物理隔离（废除人肉开窗传话）](#6-支柱三原生-subagent-物理隔离废除人肉开窗传话)
7. [支柱四：单会话“上下文外科手术”操作规范](#7-支柱四单会话上下文外科手术操作规范)
8. [快速开始：一键自动化部署或直接复用模板](#8-快速开始一键自动化部署或直接复用模板)
9. [仓库目录结构](#9-仓库目录结构)

---

## 1. 为什么你需要这套方案？（典型症状与收益）

当项目规模跨入中大型代码库后，绝大多数 Antigravity 开发者都会撞上同一堵“上下文高墙”：

- **开局即残血**：新开一个聊天窗口，仅仅发出一句需求或排查指令，上下文进度条与 AI 配额便大幅跳水，甚至直接触发 `RESOURCE_EXHAUSTED` 速率限制。
- **被动 Compact 死循环**：单个任务推进不到一半就频繁触发系统自动压缩（Auto-Compact）；压缩后核心架构约束丢失，Agent 陷入“失忆乱改 -> 编译报错刷屏 -> 再次触发 Compact”的恶性循环。
- **沦为“人肉消息总线”**：被迫采用“新任务开新窗口 -> 让旧窗口写工作总结落盘 -> 生成测试提示词复制到新窗口跑测试 -> 测试结果再落盘”的手工流程，不仅心智负担极重，总 Token 消耗反而成倍飙升。

通过本仓库的原生工程流重构，你将直接获得：

- **开局静态负载降低 80% 以上**（工作区常驻规则严格锁定在 `< 1,500` Tokens）；
- **构建与测试对主对话线程的日志污染降至接近 0**；
- **全自动上下文物理隔离**（代码探索与测试验证均在独立子智能体沙盒内闭环，彻底告别手工切窗与叙事性交接日记）。

---

## 2. 核心隔离架构全景图

```text
+-------------------------------------------------------------------------+
|                     主对话窗口 MAIN SESSION (极致纯净)                   |
|   常驻规则 < 1,500 Tokens   |   /plan 结构化契约   |   专注核心代码修改   |
+-------------------+-----------------------------------+-----------------+
                    |                                   |
   invoke_subagent  | (跨文件只读探索)                   | invoke_subagent (改动后静默验证)
                    v                                   v
+-------------------------------------+   +---------------------------------------+
|   子智能体: codebase-scout           |   |   子智能体: qa-verifier (支持 Idle 唤醒)|
|   [独立私有上下文沙盒]               |   |   [独立私有上下文沙盒]                 |
|   - 私下检索精读 20+ 源码文件        |   |   - 调用 quiet-verify 黑盒脚本         |
|   - 销毁所有中间搜索噪音             |   |   - 私下消化报错并核对源码行号         |
|   - 仅回传 <= 600 Tokens 坐标与契约  |   |   - 仅回传 <= 500 Tokens [PASS]/[FAIL]|
+-------------------------------------+   +-------------------+-------------------+
                                                              |
                                                              v
                                          +---------------------------------------+
                                          |   技能包: quiet-verify 跨平台包装脚本  |
                                          |   - 强制开启 --quiet / 短格式诊断      |
                                          |   - 硬性截断至最多前 25 条关键错误     |
                                          +---------------------------------------+
```

---

## 3. 底层病灶解剖：你的 Token 与上下文是怎么被烧穿的？

### 1. 单回合“多重请求乘数效应”（Turn Multiplier）
很多开发者误以为“发 1 条消息 = 消耗 1 次常驻规则的 Token”。实际上，Antigravity 的规则注入是全局 + 工作区全量累加（Cumulative）的；更关键的是，你每发送 **1 条 Prompt**，Agent 在后台执行检索、读取、编辑、验证工具链时，内部会连续发起 **5 到 10 次独立的模型推理请求**，每一次内部调用都会全额重发所有常驻上下文！

> **算账**：若全局插件、MCP 描述与工作区 `always_on` 规则合计占了 `12,000` Tokens，你只问一句话，单回合后台实际输入吞吐量就高达 **60,000 到 120,000 Tokens**。

### 2. 规则文件里的隐形炸弹（全文硬内联与豁免悖论）
- **`@[label](path)` 全文硬内联陷阱**：在常驻规则中使用 `@[架构文档](docs/arch.md)` 语法，会在每次请求评估前将目标文件全文硬拼接到系统提示词中，瞬间引爆开局预算。
- **“免责条款”悖论**：在冗长的 `always_on` 规则末尾写上“如果是纯技术问答则无需执行上述 6 条归档规范”，会导致模型在每一次技术问答的每一轮内部循环里，为了读到最后一句豁免条件而先把前面上千字规则全额付费读一遍。

### 3. 人肉切窗的“双倍冷启动税”与“上下文腐烂（Context Rot）”
- **双倍冷启动探索税**：每开一个新窗口，新 Agent 对代码库拓扑 100% 失忆。你先花输出 Token 让旧窗口写交接文档，再花输入 Token 让新窗口读文档，随后新窗口还得重新遍历目录、搜索定义来核实文档，反复支付探索税。
- **上下文腐烂**：AI 撰写的叙事性“工作总结 Markdown”充斥着排错废话与过时的中间假设。当后续窗口串联读取 `R1..Rn` 多轮历史总结（`O(N)` 滚雪球注入）时，注意力权重被严重稀释，陈旧假设直接误导新推理。**软件工程中代码变更的唯一事实来源（SSOT）只能是 Git Diff 与结构化契约，绝不是 AI 写的日记。**

### 4. 终端原始输出直灌主线程
未经裁剪的编译器进度条、全量测试日志与数百行堆栈一旦在主窗口终端裸跑，就会作为 `Tool Output` 永久钉死在主会话历史中，几轮排错即可撑爆窗口并触发有损被动压缩。

---

## 4. 支柱一：静态底座极限瘦身（压降 80%+ 开局开销）

**工程黄金红线**：将整个工作区的常驻规则总预算死死压在 **`1,500` Tokens（总计 `<= 100` 行）以内**。

### 1. 清查客户端全局隐形负载
1. **停用无关的市场插件（Plugins）**：Antigravity 插件市场（Marketplace）安装的插件默认**全局跨项目生效**。一个无关领域的插件往往捆绑了强制 `always_on` 规则、插件级 `AGENTS.md` 以及 30+ 个技能描述。进入左侧 `Plugins -> Installed`，将非当前项目必需的插件一律点击 **`Disable`（停用）**。
2. **审计生效规则与截断日志**：
   - 在客户端 `Settings -> Projects -> Customizations`（或对话面板右上角 `... -> Customizations -> Rules`）核查全局（`~/.gemini/`）与工作区（`.agents/`）的所有激活项。
   - 检查本地日志 `language_server.log`：若存在 `rule truncated from N characters to M characters` 警告，说明规则文件早已严重超载。
3. **收敛闲置 MCP Servers**：在项目级停用当前迭代用不到的外部 MCP 服务。

### 2. 重构 Rules 分层与懒加载触发器矩阵
- **根目录 `AGENTS.md` / `GEMINI.md` 硬限高 `<= 100` 行**：根目录指令文件永远处于 `always_on` 状态，仅允许保留三项内容（标准模板见 [`templates/AGENTS.minimal.md`](./templates/AGENTS.minimal.md)）：
  1. **顶层目录职责索引（`<= 20` 行）**
  2. **不可逾越的全局工程红线（`<= 30` 行）**
  3. **自动化委派路由协议（`<= 15` 行）**
  彻底清除 `@[label](path)` 语法（改为纯文本相对路径），剔除感性修辞散文与“旧版 vs 新版演进对比史”（防止模型发生负向锚定幻觉）。
- **一级扁平目录铁律**：细分规范统一拆入 `.agents/rules/*.md`。Antigravity 默认仅做**一级扁平扫描（Flat scanning）**，深层子目录（如 `.agents/rules/backend/db.md`）若未在 `.agents/rules.json` 显式注册会被静默忽略。
- **懒加载触发器配置表**（YAML 枚举值必须严格使用 `snake_case`）：

| 触发器类型 (`trigger`) | 闲置 Token 开销 | 适用规则场景 | 核心配置纪律 |
| :--- | :--- | :--- | :--- |
| `always_on` | **100% 每次重发** | 全局自动路由协议与最高安全红线 | 全工作区合并总计严格 `< 1,500` Tokens |
| `glob` | **0 Token** | 特定目录模块规范（如前端 UI、独立微服务） | 配准 `globs: "**/frontend/**"`；**末尾严禁写“在主窗口跑全量构建”等破坏隔离的指令** |
| `model_decision` | 仅一句话简介 | 跨目录低频专项规范（如数据库迁移、协议升级） | 编写高辨识度 `description` 供规划器按需挂载 |
| `manual` | **0 Token** | 偶发人工调用的模板或上线核对单 | 仅在输入框主动输入 `@规则名` 时加载 |

---

## 5. 支柱二：静默验证黑盒 Skill（封杀终端输出洪峰）

将所有构建、Lint、类型检查与测试指令从常驻规则中剥离，封装为渐进式披露技能包：[`.agents/skills/quiet-verify/SKILL.md`](./templates/.agents/skills/quiet-verify/SKILL.md)（旧版 `.agents/workflows/` 已废弃，应统一迁移至 `skills/`）。

### 核心范式：黑盒包装脚本原则（Use Scripts as Black Boxes）
1. **闲置零正文开销**：会话启动时仅暴露 Skill 的 `name` 与一句话 `description`（在 `description` 中注明排除范围以防误触发）。
2. **输出极限降噪**：在 `.agents/skills/quiet-verify/scripts/` 下放置跨平台包装脚本（本仓库 [`templates/`](./templates/.agents/skills/quiet-verify/scripts/verify_quiet.ps1) 已内置开箱即用的 Bash 与 PowerShell 跨语言脚本）：
   - 开启底层工具的静默与短格式参数（`--quiet`、单行报错格式），屏蔽进度条、编译刷屏与已通过测试日志；
   - **验证通过**：仅打印单行 `[PASS] <阶段> verified`；
   - **验证失败**：仅提取 `文件:行号: 核心报错原因`，并**硬性截断至最多前 25 条错误 + 1 行汇总统计**。
3. **黑盒执行铁律**：在 `SKILL.md` 中强制要求 Agent 将脚本作为黑盒直接调用（或传 `--help`），**严禁无故读取包装脚本源码，严禁绕过脚本在终端裸跑原生全量 Verbose 命令**。

---

## 6. 支柱三：原生 Subagent 物理隔离（废除人肉开窗传话）

Antigravity 支持主 Agent 通过 `invoke_subagent` 派生并发子智能体。**每一个 Subagent 都在全新、物理隔离的独立上下文窗口中运行**——它在私有沙盒内翻阅 25 个源码文件或消化编译堆栈，结束后过程垃圾随之销毁，**仅向主窗口回传不到 500 Tokens 的高密度结论**。

在 `.agents/agents/` 一级目录下部署两个核心子智能体：

1. **[`codebase-scout.md`](./templates/.agents/agents/codebase-scout.md)（只读架构侦察兵）**：
   - `commandExecutionPolicy: off`、`subagent: true`、`mainAgent: false`。
   - 替代主线程盲搜代码，在私有沙盒摸排调用链后仅回传 `<= 600` Tokens 的文件路径、精确起止行号、接口签名与影响面警告。
2. **[`qa-verifier.md`](./templates/.agents/agents/qa-verifier.md)（隔离测试与验证员）**：
   - `commandExecutionPolicy: auto`、`subagent: true`、`mainAgent: false`、`skills: ["//.agents/skills/quiet-verify"]`。
   - 专职调用 `quiet-verify` 黑盒脚本执行检查与测试，仅回传单行 `[PASS]` 或 `<= 500` Tokens 的报错根因诊断。

> **实战避坑铁律（必读）**：
> 1. **严禁在 YAML 中手写残缺的 `tools:` 列表**：一旦显式写出 `tools: [...]`，所有未列出的默认工具都会被剥夺——漏写 `run_command` 或 `send_message` 会导致无终端权限（迫使主会话调用 `define_subagent` 走临时降级预案白烧路由 Token），且一旦拼错未映射的工具名会导致子进程**永久挂起（Hang）**。**完全省略 `tools:` 字段**（保持 `excludeDefaultComponents: false`）即可安全继承全套内置工具，用正文提示词锁定只读边界即可。
> 2. **`qa-verifier` 务必设置 `commandExecutionPolicy: auto`**：编译器与测试运行器需要向本地缓存目录写入增量元数据，默认的 `sandbox` 常因拦截缓存写入而报错或频繁弹窗卡住无人值守流程。
> 3. **复用 `Idle` 休眠态实现“零冷启动复测”**：子智能体执行完毕后默认进入 **`Idle`（休眠待命）** 状态并保留其私有记忆。修完 Bug 后直接唤醒现有的 `@qa-verifier`，即可零冷启动完成增量复测！

---

## 7. 支柱四：单会话“上下文外科手术”操作规范

配合 Antigravity 客户端原生上下文裁剪操作，可将单窗口高智商有效寿命延长 3 到 5 倍：

| 工程节点 / 典型场景 | 高损耗错误反模式 | Antigravity 原生外科手术操作 | 直接收益 |
| :--- | :--- | :--- | :--- |
| **复杂任务开局** | 直接发模糊大需求边聊边试错改代码 | 输入 **`/plan`** 生成实施计划产物，在右侧 **Review Panel** 批注收敛后再动代码 | 零废代码返工，计划即结构化契约 |
| **调研完毕、准备写代码** | 顶着几万 Token 的探索讨论直接开写 | 发送 **`/compact 仅保留已确认的修改文件路径、接口契约与边界条件，丢弃探索过程并开始实现第一步`** | 在干净边界主动释放 70%+ 容量，摘要权重 100% 由你掌控 |
| **连续两轮排错未果** | 在对话底部继续追问“还是报错，再试试” | 在走偏前的消息卡片上点击 **`Revert`（回滚）**，补充约束后重发 | **物理擦除**错误代码快照与报错堆栈，阻断幻觉传染 |
| **权衡 A / B 两种实现方案** | 在主窗口写完 A 发现不行，删掉重改 B | 在分歧点卡片点击 **`Fork`（分叉）**，在平行分支线程做实验 | 试错垃圾完全隔离，主线上下文保持纯净 |
| **中途顺手查 API / 支线问题** | 直接在主输入框提问污染主线历史 | 输入 **`/btw 你的临时问题`** 唤起只读 **Side Question** 标签页 | **0 字节写入**主会话上下文 |
| **针对局部代码提修改意见** | 用自然语言描述位置逼 Agent 重读全文件 | 用 `@文件路径` 传指针 + 框选代码按 **`Cmd/Ctrl + L` 点击 `Quote`** | 精准锁定目标行，免去大文件全文重读 |
| **多阶段史诗任务跨窗口交接** | 让 AI 写数千字工作总结 Markdown 落盘 | 每阶段干净执行 `git commit`；新窗口用 `@` 引用原 Plan 产物并只查 `git show --stat` | `< 1,000` Tokens 零失真接管（确需人类封版台账时才手动运行 [`/milestone-archive`](./templates/.agents/skills/milestone-archive/SKILL.md)） |

---

## 8. 快速开始：一键自动化部署或直接复用模板

### 方式 A：一键自动化探测与部署（强烈推荐）
在 Antigravity 客户端打开你的项目并新建聊天窗口，复制 **[`prompts/bootstrap-automation.zh-CN.md`](./prompts/bootstrap-automation.zh-CN.md)**（或英文版 **[`prompts/bootstrap-automation.en.md`](./prompts/bootstrap-automation.en.md)**）中的启动提示词发送。Agent 会自动识别你的项目工具链与操作系统，生成定制化静默脚本、部署双子智能体、写入自动路由协议并完成直连冒烟自检。

### 方式 B：直接拷贝本仓库通用模板
将 [`templates/`](./templates/AGENTS.minimal.md) 下的标准模板直接复制到你的项目根目录：

```bash
cp templates/AGENTS.minimal.md /path/to/your-repo/AGENTS.md
cp -R templates/.agents /path/to/your-repo/.agents
chmod +x /path/to/your-repo/.agents/skills/quiet-verify/scripts/verify_quiet.sh
```

> 内置的 `verify_quiet.sh` 与 `verify_quiet.ps1` 支持自动探测 **Rust (`Cargo.toml`)**、**Node/TypeScript (`package.json` 含 `pnpm`/`yarn`/`bun`/`npm`)**、**Python (`pytest`/`ruff`)**、**Go (`go.mod`)** 与 **.NET (`*.sln`/`*.csproj`)**，同时也支持通过环境变量 `QUIET_VERIFY_CHECK_CMD` / `QUIET_VERIFY_TEST_CMD` 覆盖任意自定义构建栈。

---

## 9. 仓库目录结构

```text
antigravity-context-optimizer/
├── README.md                                              # 英文主指南（GitHub 默认首页）
├── README.zh-CN.md                                        # 简体中文完整指南
├── CONTRIBUTING.md                                        # 社区贡献指南
├── LICENSE                                                # MIT 开源许可证
├── .gitignore                                             # 标准 Git 忽略配置
├── prompts/
│   ├── bootstrap-automation.en.md                         # 一键自动化落地与冒烟测试提示词（英文）
│   └── bootstrap-automation.zh-CN.md                      # 一键自动化落地与冒烟测试提示词（中文）
└── templates/
    ├── AGENTS.minimal.md                                  # <100 行极简常驻规则与自动路由模板
    └── .agents/
        ├── agents/
        │   ├── codebase-scout.md                          # 只读架构侦察子智能体模板
        │   └── qa-verifier.md                             # 隔离测试与编译验证子智能体模板
        ├── rules/
        │   ├── module-scoped-ui-example.md                # 零闲置开销 `trigger: glob` 模块规则示例
        │   └── schema-migration-example.md                # 按需唤醒 `trigger: model_decision` 规则示例
        └── skills/
            ├── quiet-verify/
            │   ├── SKILL.md                               # 静默验证黑盒技能定义
            │   └── scripts/
            │       ├── verify_quiet.sh                    # Linux / macOS 跨语言输出截断脚本
            │       └── verify_quiet.ps1                   # Windows PowerShell 跨语言输出截断脚本
            └── milestone-archive/
                └── SKILL.md                               # 手动触发的 Git 事实台账归档技能
```

---

## 开源许可

本项目基于 [MIT License](./LICENSE) 开源发布。
