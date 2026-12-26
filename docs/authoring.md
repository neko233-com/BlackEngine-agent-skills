# 维护指南：新增与修改技能

## 新增技能

1. 选择包：默认放 `skills/<name>/SKILL.md`（core）；Godot 参考放 `packs/godot-prompter/skills/`。
2. 目录名 = frontmatter `name`：小写 `[a-z0-9-]`、≤64、不以连字符开头/结尾、无连续 `--`。
3. frontmatter 至少：

```yaml
---
name: my-skill
description: 说明做什么 + 何时使用（含用户会说的关键词；≤1024 字符）。
license: MIT
metadata:
  author: neko233-com
  version: "0.1.0"
---
```

4. 正文按需分文件：`references/*.md`（细节/清单）、`assets/*`（模板）、`scripts/*`（校验/工具）。`SKILL.md` 保持聚焦，建议 ≤500 行。
5. 相对链接只指向技能目录内文件（`references/...`、`assets/...`、`scripts/...`），不写 `../`；不用的外部文档写成反引号路径说明。
6. 来源与许可登记到 `provenance.json`（`skills.<name>` 或 `packs.<pack>`；必要时写 `NOTICE.md`）。
7. 运行：

```powershell
pwsh -NoProfile -File tools/skills.ps1 catalog
pwsh -NoProfile -File tools/skills.ps1 validate
pwsh -NoProfile -File tools/test-skills.ps1
```

## 修改技能

- 修改后重新 `catalog`；`validate` 会检查 `catalog.json` 是否过期。
- 已安装该技能的工程用 `be skill update <project>`（或 `tools/skills.ps1 update <project>`）更新；模块内容变化 → `update` 自动覆盖未改动的工程副本；本地被改过的副本需 `--force` 或先合并。
- 版本变更同步 `module.json`、`catalog.json`、`CHANGELOG.md`；发布标签时打 tag。

## 迁移/收录外部技能

- 保留上游许可与归属（`NOTICE.md` + `provenance.json`）；GodotPrompter 需要保留 `packs/godot-prompter/LICENSE`。
- 只调整与本仓库规范冲突的最小内容（如越界链接），在 `NOTICE.md` 记录改动。
- 默认关闭的参考包（`default: false`）不会被默认导入。

## 校验器

- 美术：`skills/blackengine-art-spec/scripts/check-art-spec.ps1 -Project <project>`（检查 `art.spec.json`、`ART_SPEC.md` 对应登记、PNG 尺寸）。
- 音频：`skills/blackengine-audio-spec/scripts/check-audio-spec.ps1 -Project <project>`（检查三张表、mp3 头、占位与 usage/venue）。
- 两者都在 `tools/test-skills.ps1` 有正反例；修改后必须重跑。
