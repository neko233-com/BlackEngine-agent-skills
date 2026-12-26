# BlackEngine-agent-skills

**BlackEngine 官方 Agent Skills 模块**：按开放的 [Agent Skills 规范](https://agentskills.io/specification)（`SKILL.md` + 可选 `scripts/`、`references/`、`assets/`）提供官方引擎技能、游戏制作/美术/音频规范与推荐技能；一条命令导入到任意工程级 Agent 宿主，并支持自动更新与校验。

- 仓库：`https://github.com/neko233-com/BlackEngine-agent-skills`（公开，MIT）
- 规范：`SKILL.md` frontmatter 仅需 `name`（小写 a-z/0-9/连字符、≤64、与目录同名）与 `description`（≤1024）；按需加载 `references/` / `assets/` / `scripts/`（渐进披露）
- 组成：`core` 默认包（53 个技能 = BlackEngine 官方引擎技能 + FlyPet3D/BlackEngine 推荐技能）+ `godot-prompter` 可选包（59 个 Godot 4.x 参考技能）
- 一键导入：`universal`（`.agents/skills`）、`opencode`（`.opencode/skills`）、`claude`（`.claude/skills`）、`cursor`（`.cursor/skills`）、`copilot`（`.github/skills`）、`codex-dir`（`.codex/skills`）与自定义 `--dirs`
- 自动更新：`skills-lock.json`（v2 兼容 `computedHash`）+ `update` 重新导入干净技能，拒绝覆盖本地修改（`--force` 才覆盖）
- 完整性：`validate` 按规范校验全部 112 个技能；`verify` 校验工程已装技能；美术/音频规范附校验器
- BlackEngine 集成：BlackEngine 默认开启并内置本模块（`be skill ...`，见下文）

## 快速开始

环境：PowerShell 7.5+（`pwsh`）；CLI 核心用 Wang 实现（`src/*.wang`），需要当前 Wang Release 编译器（`WANG_EXE`、兄弟目录 `../wang/target/release/wang` 或 PATH，自动发现）。

```powershell
# 查看模块与技能
pwsh -NoProfile -File ./tools/skills.ps1 catalog          # 重建 catalog.json + skill-index.md
pwsh -NoProfile -File ./tools/skills.ps1 validate         # 按 Agent Skills 规范校验全部技能
pwsh -NoProfile -File ./tools/skills.ps1 list             # 列出技能（--packs core / godot-prompter）
pwsh -NoProfile -File ./tools/skills.ps1 version

# 一键导入到工程（默认写入 .agents/skills + .opencode/skills，含 53 个 core 技能）
pwsh -NoProfile -File ./tools/skills.ps1 import ../MyGame
# 一次导入所有支持的 Agent 目录（含自定义目录）
pwsh -NoProfile -File ./tools/skills.ps1 import ../MyGame --agents all --dirs .custom/skills
# 只导入部分技能 / 可选 GodotPrompter 包 / 预演不写盘
pwsh -NoProfile -File ./tools/skills.ps1 import ../MyGame --skills using-blackengine-skills,blackengine-art-spec
pwsh -NoProfile -File ./tools/skills.ps1 import ../MyGame --packs godot-prompter --skills shader-basics
pwsh -NoProfile -File ./tools/skills.ps1 import ../MyGame --dry-run

# 校验、检查更新、更新（自动 ensure 模块 checkout 后重新导入）
pwsh -NoProfile -File ./tools/skills.ps1 verify ../MyGame
pwsh -NoProfile -File ./tools/skills.ps1 check ../MyGame
pwsh -NoProfile -File ./tools/skills.ps1 update ../MyGame
pwsh -NoProfile -File ./tools/skills.ps1 ensure              # 仅同步本模块（干净 main ff-only）
```

- `update` / `check` 默认先对本模块做 `git fetch + merge --ff-only`（仅干净 `main` 且 origin 为官方仓库时）；`--offline` / `--no-pull` 跳过。
- 工程已有同名技能目录且内容不同（或被本地修改）时默认拒绝并列出冲突；确需覆盖用 `--force`。
- `import` 默认 pack 为 `core`；`--agents` 可传 `all` 或逗号列表（`universal,opencode,claude,cursor,copilot,codex-dir`，别名见下表）。
- 导入后工程根生成 `skills-lock.json`（version 2，含 `source`、`skillPath`、`commit`、`computedHash`、`installMode`、`dirs`、`agents`、`pack`），可被本模块 `update/verify` 与兼容 `skills` v2 锁格式的工具读取。

### 一键导入的 Agent 目录

| 目标 | 别名 | 目录 | 宿主 |
| --- | --- | --- | --- |
| `universal` | `codex`、`gemini`、`gemini-cli`、`qwen`、`windsurf`、`cline`、`roo`、`amp`、`goose`、`trae` | `.agents/skills/` | Codex、Cursor、OpenCode、GitHub Copilot、Gemini CLI、Amp、Cline、Roo Code 等 |
| `opencode` | — | `.opencode/skills/` | OpenCode；BlackEngine 历史默认路径 |
| `claude` | `claude-code` | `.claude/skills/` | Claude Code |
| `cursor` | — | `.cursor/skills/` | Cursor |
| `copilot` | `github-copilot` | `.github/skills/` | GitHub Copilot |
| `codex-dir` | — | `.codex/skills/` | 兼容读取 `.codex/skills/` 的宿主 |

## 技能内容

完整索引见 [`skills/using-blackengine-skills/references/skill-index.md`](skills/using-blackengine-skills/references/skill-index.md)（自动生成）与 [`catalog.json`](catalog.json)。

### core 包（默认，53 个）

**官方引擎技能（22，原创）**

- 入口/路由：`using-blackengine-skills`（含 `references/expert-team.md` 专家团角色卡、`references/host-tools.md` 宿主工具对照、`references/skill-index.md`）
- 工程与语言：`blackengine-project-setup`、`blackengine-wang-patterns`、`blackengine-editor-agent`
- 玩法与运行时：`blackengine-gameplay-frame`、`blackengine-gameplay-libraries`、`blackengine-physics`、`blackengine-input`、`blackengine-audio`、`blackengine-save-data`
- 画面与资产：`blackengine-ui`、`blackengine-rendering`、**`blackengine-art-spec`**、**`blackengine-audio-spec`**
- 工程化：`blackengine-platform-export`、`blackengine-testing`、`blackengine-optimization`、`blackengine-debugging`、`blackengine-code-review`、`blackengine-module-development`
- 流程：`blackengine-design-grill`、`blackengine-mentor`

**从 FlyPet3D 迁移（3）**：`game-creator`（新增 `references/blackengine.md` 适配）、`device-adaptation`、`chinese-game-copy`

**BlackEngine 原推荐技能（28）**：`vbuilder`（默认技能）；`caveman`、`caveman-commit`、`caveman-compress`、`caveman-help`、`caveman-review`；`pm-animation`、`pm-art`、`pm-audio`、`pm-backend`、`pm-cinematic`、`pm-code`、`pm-coordinator`、`pm-design`、`pm-frontend`、`pm-publishing`、`pm-pv`、`pm-qa`、`pm-release`；平台内置技能 9 个（`blackengine-android`、`blackengine-douyin-minigame`、`blackengine-ios`、`blackengine-linux`、`blackengine-macos`、`blackengine-taptap-minigame`、`blackengine-web`、`blackengine-wechat-minigame`、`blackengine-windows`）

### godot-prompter 包（可选，59 个）

`packs/godot-prompter/` 收录 `jame581/GodotPrompter`（MIT）的 59 个 Godot 4.x 领域技能（经 FlyPet3D 迁移）：项目搭建、场景/状态机/事件/资源模式、2D/3D、物理、UI、动画、Shader、优化、多人、导出等。**默认不导入**，面向 Godot 项目或跨引擎参考：

```powershell
pwsh -NoProfile -File ./tools/skills.ps1 import ../MyGodotGame --packs godot-prompter
```

## 美术规范（`blackengine-art-spec`）

- 命名：`img_{业务模块}_{uid}`（拼 Prefab 的部件/图层）、`bg_{业务模块}_{uid}.png`（背景）、`icon_{业务模块}_{uid}.png`（动态加载资源）；`{模块}`/`{uid}` 小写字母数字，uid 永久不变、不复用。
- **必须维护美术尺寸规范大纲**：工程根 `ART_SPEC.md`（人读大纲）+ `art.spec.json`（可校验登记表；模板位于技能 `assets/`）。未登记/未批准例外的资源不允许出图或进仓库。
- 默认尺寸档位：画布 1920×1080（可 1280×720 / 2560×1440 / 3840×2160，竖屏 1080×1920）；`bg_` 与画布同尺寸且 5% 安全边；`img_` 按 Prefab 原生 1:1 像素逐 id 登记；`icon_` 256×256 主源（128/64/32 由工具缩小）；其它前缀/尺寸须先改大纲评审。
- 校验器：`scripts/check-art-spec.ps1 -Project <project>`（命名、类别、重复、允许尺寸/例外的批准、文件存在、PNG 尺寸一致）。
- 外包清单模板 `assets/ART_OUTSOURCING.template.md`；`[x]` 只是备注交付完成，不等于引擎验收。

## 音频规范（`blackengine-audio-spec`）

- 三类与命名：`bgm_`（背景音乐）、`voice_`（人声）、`sfx_`（音效），文件为 `{前缀}{业务模块}_{uid}.mp3`，目录 `assets/audio/{bgm,voice,sfx}/`。
- **默认统一 MP3** 确保兼容性（44.1 kHz；BGM 192–320 kbps 立体声、SFX 128–192 kbps、人声 96–128 kbps；峰值 ≤ -1 dBFS；响度基线写进 `AUDIO_SPEC.md`）。
- 三类各对应 1 张配置表：`data/audio/bgm.json`、`data/audio/voice.json`、`data/audio/sfx.json`（模板见技能 `assets/audio.*.template.json`）。每条必须有 `usage`（使用画面）与 `venue`（场地），便于外包给音频专业人士。
- **Demo 占位硬规则**：制作 Demo 时**禁止用电子合成音/程序 beep/假语音代替实际音频**；默认 `placeholder: true`、`status: "todo"`，代码只按配置表 id 调用，占位解析为静音/跳过并记录请求；换真实音频只改文件与表（`placeholder: false`、`status: "done"`），不改玩法代码。
- 外包清单模板 `assets/AUDIO_OUTSOURCING.template.md`：完成后 `[ ]` → `[x]`，**勾只是备注为完成**，仍须格式/响度/循环/实际播放验收。
- 校验器：`scripts/check-audio-spec.ps1 -Project <project>`（三表 schema、id/文件命名、必填 usage/venue/placeholder/status、mp3 头与文件存在性、done/placeholder 冲突警告）。

## BlackEngine 集成

BlackEngine 默认启用本模块作为官方 Agent Skills 源：

```powershell
# 在 BlackEngine 根目录
pwsh -NoProfile -File ./tools/be.ps1 skill list
pwsh -NoProfile -File ./tools/be.ps1 skill import <project> [--agents all] [--packs core] [--skills a,b] [--dirs .custom/skills] [--dry-run] [--force]
pwsh -NoProfile -File ./tools/be.ps1 skill update <project> [--check] [--offline]
pwsh -NoProfile -File ./tools/be.ps1 skill verify <project>
pwsh -NoProfile -File ./tools/be.ps1 skill ensure
pwsh -NoProfile -File ./tools/be.ps1 skill materialize <project>   # 兼容旧入口 = import 默认目标
```

- 模块 checkout 默认为 BlackEngine 兄弟目录 `../BlackEngine-agent-skills`；缺失时可自动 ensure 官方公开仓，或在完整安装包里使用内置同步副本。
- 项目模板 `AGENTS.md` 指向本模块；`blackengine.project.json` 可用 `"agentSkills": false` 显式关闭（默认开启）。
- 详细集成契约见 [docs/integration.md](docs/integration.md)。

## 仓库结构

```text
skills/                       core 包（官方引擎技能 + 迁移/推荐技能）
packs/godot-prompter/         godot-prompter 可选包（59 技能 + LICENSE + index.json）
src/                          Wang CLI 核心（main/Util/Hash/Catalog/Project）
tools/skills.ps1              薄 pwsh 入口（定位 Wang、git ensure、自动 update/check）
tools/test-skills.ps1         端到端测试（本地临时工程，不触网）
tests/                        Wang 单元测试（Hash、Frontmatter、Catalog 校验）
module.json / agents.json     模块与 Agent 目录元数据
provenance.json               技能来源/许可映射
catalog.json                  技能目录（自动生成）
docs/                         集成、宿主、维护者文档
```

## 开发与验证

```powershell
pwsh -NoProfile -File tools/test-skills.ps1
wang test tests/Hash.test.wang -j 1
wang test tests/Hash.test.wang -j 1 --native
wang test tests/Catalog.test.wang -j 1
wang test tests/Catalog.test.wang -j 1 --native
# 修改技能后
pwsh -NoProfile -File tools/skills.ps1 catalog
pwsh -NoProfile -File tools/skills.ps1 validate
```

## 许可

模块整体 MIT；迁移内容来源与许可见 [NOTICE.md](NOTICE.md)。GodotPrompter 参考包许可见 `packs/godot-prompter/LICENSE`。
