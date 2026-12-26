# 与 BlackEngine 集成

## 模块身份

- 模块 id：`agent-skills`；名称：`BlackEngine-agent-skills`；版本：`0.1.0`（`module.json`）。
- 默认包：`core`；可选包：`godot-prompter`；默认导入 Agent：`universal` + `opencode`。
- 官方仓库：`https://github.com/neko233-com/BlackEngine-agent-skills`（公开，`main`）。

## BlackEngine 侧默认启用

BlackEngine 仓库：

- `tools/agent-skills.json`：模块注册表（repo、branch、enabled:true、default packs/agents、内置快照路径、sibling 目录）。
- `tools/default-skills.ps1`：默认技能物化入口，读取注册表；优先委托模块 CLI（`tools/skills.ps1`），缺模块时用引擎内置快照。
- `tools/be.ps1 skill ...`：`list | import | update | check | verify | ensure | materialize | materialize-legacy`。
  - `import`：一键导入（默认目标 universal + opencode；`--agents all` 全部宿主目录；`--packs`、`--skills`、`--dirs`、`--dry-run`、`--force`）。
  - `materialize <project>`：兼容旧入口，等价于 `import <project>`（默认包）。
  - `update` / `check`：自动 ensure 模块 checkout（干净 main ff-only）后重新导入，保护本地修改；不覆盖 `../vbuilder` 等用户兄弟仓。
  - `ensure`：仅同步模块 checkout（缺省兄弟目录 `../BlackEngine-agent-skills`）。
- `blackengine.project.json` 可选 `"agentSkills": false` 关闭；缺省为开启。
- 引擎内置快照：`skills/agent-skills/`（core 包技能 + `catalog.json` + `module.json` + `agents.json`），桌面发行（Core/Full）随包；未安装模块 checkout 时离线可用。
- 平台模块运行期仍使用 `platforms/<id>/SKILL.md`（`src/platform/PlatformModules.wang` 契约），内容与模块内 `blackengine-<platform>` 镜像一致；`tools/test-agent-skills.ps1` 校验镜像一致与模块/快照同步。

## 更新协议

1. 拉取模块（clone 或 `git fetch` + 干净 `main` `merge --ff-only`；脏工作区/非 main/非官方 origin 跳过并说明）。
2. 读取模块 `catalog.json` / `module.json` / `agents.json`。
3. 按 `skills-lock.json`（v2 兼容）记录，对工程各 Agent 目录逐个技能：
   - 目标不存在 → `install`
   - 目标与源一致 → `unchanged`
   - 目标与锁中哈希一致（未被本地改动）→ `update`
   - 目标与锁不一致且与源不同 → `conflict`，除非 `--force`
4. 每个文件原子写；删除目标技能目录中源已不存在的文件；更新 `skills-lock.json`。
5. 输出单行 JSON：`schema: blackengine.agent-skills/1`、`ok`、`action`、`counts`、`files`、`changes` 等。

## 证据边界

- 仓库内 `validate` / Wang 单元测试 / `tools/test-skills.ps1` 为本地可复跑证据（无网络）。
- 在线 `ensure` / GitHub E2E 需要真实远程；未执行时如实写“未验证”。
- 不声称任意 Agent 宿主已实际加载；只声明目录与开放规范兼容。
