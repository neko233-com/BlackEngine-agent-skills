# AGENTS.md — BlackEngine-agent-skills

本仓库是 BlackEngine 官方 Agent Skills 模块（独立公开仓库 `neko233-com/BlackEngine-agent-skills`），同时被 BlackEngine 默认启用。风格与 BlackEngine 一致：工具核心用 Wang，入口用 pwsh 7。

## 规则

- 技能格式遵循开放 Agent Skills 规范：目录名 = frontmatter `name`（小写 a-z/0-9/连字符，≤64，无首尾/连续连字符），`description` ≤1024 字符，单个 `SKILL.md` 正文建议 ≤500 行；细节放 `references/`，模板放 `assets/`，脚本放 `scripts/`。
- 新增/修改技能后必须运行 `pwsh -NoProfile -File tools/skills.ps1 catalog`（重建 `catalog.json` 与 skill index）与 `validate`。
- 技能内相对链接必须指向技能目录内存在的文件；不要写 `../` 越界链接。
- 沿用 BlackEngine 事实口径：不凭 Godot/Unity API 编造 BlackEngine 能力；平台/性能结论区分实测、模拟、源码导出、未验证。
- 美术/音频资产必须遵守 `blackengine-art-spec` / `blackengine-audio-spec`（命名、尺寸大纲、mp3、三张配置表、Demo 禁止合成音、占位 id、外包清单与打勾仅备注完成）。
- 来源与许可变动同步 `NOTICE.md` 与 `provenance.json`。
- 不提交构建产物、`.wang-tmp/`、测试临时目录、密钥/凭据。

## 常用命令

```powershell
pwsh -NoProfile -File tools/skills.ps1 validate
pwsh -NoProfile -File tools/skills.ps1 catalog
pwsh -NoProfile -File tools/skills.ps1 list --packs core
pwsh -NoProfile -File tools/skills.ps1 import <project> --dry-run
pwsh -NoProfile -File tools/test-skills.ps1
wang test tests/Hash.test.wang -j 1
wang test tests/Hash.test.wang -j 1 --native
wang test tests/Catalog.test.wang -j 1
wang test tests/Catalog.test.wang -j 1 --native
```

## 交付与发布

- 分阶段提交并推送 `main`；每个阶段用独立提交说明范围。
- 版本标签（SemVer，如 `v0.1.0`）随 `module.json` / `catalog.json` 的版本同步，推送标签并创建 GitHub Release。
- 不自动改动 BlackEngine 仓库；引擎集成在 BlackEngine 仓库单独提交。
- 测试必须给实际命令与结果；未验证项明说。
