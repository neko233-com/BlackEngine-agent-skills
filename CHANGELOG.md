# Changelog

## 0.1.2 — 2026-12-26

- 精确说明 BlueStacks Air 验收的 pause/resume 边界：仅配置 `player-position` HUD 的项目运行 Back 暂停与点按恢复；无 HUD 时记录为未测并保留 Android 默认 Back 行为。

## 0.1.1 — 2026-12-26

- 更新 Web 与 Android 技能：GPU 项目通过 Wang Wasm C ABI v2 保留逐帧 VM 状态；Android 使用离线 WebView APK，当前限制为调试签名且不支持 AAB。
- 补充 macOS BlueStacks Air 验收范围：核对 APK 内资源与网络权限、首帧绘制、返回键暂停、点按恢复并保存证据；不把基础启动验收写成完整玩法覆盖。

## 0.1.0 — 2026-12-26

- 建立 BlackEngine 官方 Agent Skills 模块（开放 Agent Skills 规范，`SKILL.md` + `references/assets/scripts`）。
- 新增 22 个 BlackEngine 官方引擎技能（入口路由/专家团、工程、Wang 惯例、Editor Agent、Frame API v2、UI、渲染、物理、输入、音频、存档数据、玩法库、平台导出、测试、性能、排障、代码审查、模块开发、设计定案、导师、美术规范、音频规范）。
- 从 `neko233-com/godot-project-FlyPet3D` 迁移 `game-creator`（附 BlackEngine 适配）、`device-adaptation`、`chinese-game-copy`；59 个 GodotPrompter 技能收入可选 `godot-prompter` 包（MIT，默认不导入）。
- 从 BlackEngine 迁移 BlackEngine 推荐技能：`vbuilder`、`caveman` 族 5 个、`pm-*` 13 个、平台内置技能镜像 9 个。
- 新增 `blackengine-art-spec`：`img_/bg_/icon_` 命名、`ART_SPEC.md` + `art.spec.json` 尺寸大纲、外包清单与 `check-art-spec.ps1` 校验器。
- 新增 `blackengine-audio-spec`：`bgm_/voice_/sfx_` 命名、默认 mp3、三张配置表（`data/audio/{bgm,voice,sfx}.json`）、Demo 禁止合成音只用 id 占位、使用画面/场地备注、外包清单打勾仅备注完成、`check-audio-spec.ps1` 校验器。
- 新增 Wang CLI（`src/`）+ pwsh 薄入口（`tools/skills.ps1`）：`list/catalog/validate/import/update/check/verify/ensure/version`；一键导入 `universal/opencode/claude/cursor/copilot/codex-dir` 与自定义目录；`skills-lock.json` v2 兼容哈希；自动 ensure + 更新、保护本地修改、`--force` 覆盖。
- 新增 Wang 单元测试（Hash 对齐 skills CLI 测试向量、Frontmatter、Catalog 校验）与 `tools/test-skills.ps1` 端到端回归。
- BlackEngine 默认启用该模块：`be skill ...` 委托模块 CLI，缺模块时使用引擎内置快照。
