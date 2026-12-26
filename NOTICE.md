# 来源与许可 / NOTICE

本仓库 `BlackEngine-agent-skills` 由 neko233-com 维护，整体以 MIT 许可发布（见 `LICENSE`）。迁移/收录的内容保留以下来源与许可说明。

## 官方引擎技能（core 包）

`skills/blackengine-*`、`skills/using-blackengine-skills` 为 neko233-com 原创，MIT。

## 从 FlyPet3D 迁移的技能（core 包）

来源仓库：`https://github.com/neko233-com/godot-project-FlyPet3D`（`.agents/skills/`，2026-12-26 迁移）。

| 技能 | 原始来源 | 许可 |
| --- | --- | --- |
| `game-creator` | `neko233-com/skill233-game-creator-mig`（经 FlyPet3D） | MIT（neko233-com）；新增 `references/blackengine.md` 适配页 |
| `device-adaptation` | `neko233-com/skill233-game-creator-mig`（经 FlyPet3D） | MIT（neko233-com） |
| `chinese-game-copy` | `neko233-com/godot-project-FlyPet3D` | MIT（neko233-com） |

FlyPet3D 中 `godot-prompter` 技能包的 59 个 Godot 4.x 技能已整体迁入 `packs/godot-prompter/`，来源为 `jame581/GodotPrompter`（MIT，Copyright (c) 2026 GodotPrompter Contributors），许可见 `packs/godot-prompter/LICENSE`。该包默认不导入（`default: false`），作为 Godot 项目或跨引擎参考按需安装。

FlyPet3D 中以 submodule 引用的 `skill233-code2video` 未 vendoring；它是独立仓库 `neko233-com/skill233-code2video`，按需从上游安装。

## 从 BlackEngine 迁移的技能（core 包）

来源仓库：`https://github.com/neko233-com/BlackEngine`（2026-12-26 迁移；MIT）。

| 技能 | 原位置 | 说明 |
| --- | --- | --- |
| `vbuilder` | `skills/vbuilder/SKILL.md` | BlackEngine 默认技能；`vbuilder` 仓库 `neko233-com/vbuilder`，MIT |
| `caveman`、`caveman-commit`、`caveman-compress`、`caveman-help`、`caveman-review` | `.opencode/skills/` | BlackEngine 于 2026-12-10 安装的第三方 caveman 技能族；`caveman-compress` 自带第三方 Python 脚本（`scripts/`），保留原 README/SECURITY 说明，仅在该技能被调用时使用 |
| `pm-animation`、`pm-art`、`pm-audio`、`pm-backend`、`pm-cinematic`、`pm-code`、`pm-coordinator`、`pm-design`、`pm-frontend`、`pm-publishing`、`pm-pv`、`pm-qa`、`pm-release` | `pm/skills/` | blackengine-PM 制作管理岗位技能（13 个） |
| `blackengine-android`、`blackengine-douyin-minigame`、`blackengine-ios`、`blackengine-linux`、`blackengine-macos`、`blackengine-taptap-minigame`、`blackengine-web`、`blackengine-wechat-minigame`、`blackengine-windows` | `platforms/<id>/SKILL.md` | 平台模块内置技能镜像；BlackEngine 运行期路径保持同名内容 |

## 工具与脚本

- 模块 CLI 实现：`src/*.wang`（纯 Wang）+ `tools/skills.ps1`（pwsh 薄入口），MIT。
- 技能内校验器 `skills/blackengine-art-spec/scripts/check-art-spec.ps1`、`skills/blackengine-audio-spec/scripts/check-audio-spec.ps1` 为 neko233-com 原创，MIT。
- 迁移自上游技能的原有脚本/资产（如 `game-creator/scripts/*.py`、`caveman-compress/scripts/*.py`）版权归各上游作者，沿用其原许可与说明。
