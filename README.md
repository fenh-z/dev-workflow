# dev-workflow

**清单驱动 + S/L 分级 + 范围约束 + 证据门禁 + 决策沉淀的 Coding Agent 开发规范工作流（Skill）。**

给 AI 编程助手（OpenCode / Claude Code / Codex 等）装上一套可执行的开发纪律：先立清单锁范围 → 后实现 → 拿证据验证 → 过关才打勾 → 沉淀决策 → 确认后上线。杜绝发散改代码、"改完就 push"的裸奔和空口假绿。

## 特性

| 能力 | 说明 |
|---|---|
| **单文件清单** | 所有进度集中在 `PROJECT_STATUS.md`，`#T<n>` 任务编号可追溯，禁止为单个 feature 另开进度文档 |
| **S/L 分级** | `S` 级小改全程只碰清单；`L` 级（跨模块/DB 协议变更/高危重构）强制回滚预案 + 按需导出 Spec/ADR |
| **范围白名单** | 立项锁死可改文件 + Non-goals，未列出的默认禁改；校验脚本自动点名越界文件 |
| **证据门禁** | 必须贴真实命令输出（通过/失败数、退出码），严禁口头"已通过"、严禁删测试凑绿灯 |
| **决策沉淀** | 有取舍的决策写入 `docs/adr/`（含"否决方案"必填段），修订不删条目只翻状态 |
| **敏感信息脱敏** | 贴日志/导出前脱敏；校验脚本对密钥/Token/私钥**硬阻断** |
| **分层门禁** | 开发态停在本地待提交；push/deploy 必须经用户明确确认；部署后回读核验，异常优先回滚 |
| **防漂移设计** | SKILL.md 只放强约束（常驻上下文小），格式细节进 `templates/` 按需读取，客观强制交给 `scripts/` |

## 目录结构

```
dev-workflow/
├── SKILL.md                  # 总控契约（精简，常驻上下文）
├── templates/                # 按需读取，平时不占上下文
│   ├── spec.md               # 复杂需求/工程分析契约（L 级导出用）
│   └── decision.md           # 架构/方案选型决策记录（ADR 精简版）
├── scripts/
│   └── check-workflow.sh     # 客观门禁校验（越界/脱敏/清单同步/任务号）
├── install.sh                # 一键安装到各 coding agent
└── README.md
```

## 安装

### 一键安装（推荐）

```bash
git clone git@github.com:fenh-z/dev-workflow.git
cd dev-workflow

./install.sh opencode     # → ~/.config/opencode/skills/dev-workflow
./install.sh claude       # → ~/.claude/skills/dev-workflow
./install.sh codex        # → ~/.codex/skills/dev-workflow
./install.sh all          # 以上全部
./install.sh --dir <路径>  # 任意自定义 skills 目录
```

可选参数：
- `--force`：覆盖已存在的安装（旧版本自动备份为 `dev-workflow.bak.<时间戳>`）
- `--link`：符号链接模式（开发调试用，改仓库即生效）

### 手动安装

把 `SKILL.md`、`templates/`、`scripts/` 三个条目复制到目标 agent 的 skills 目录下的 `dev-workflow/` 子目录即可。

## 使用说明

### 触发方式
- **自动**：在代码项目里说"开发/加功能/修 bug/优化/重构/实现需求/部署…"，agent 应自动走完整流程（即使没明说"按流程"）；
- **手动**：`按 dev-workflow 走` / `沉淀一下这次的决策` / `导出需求分析`。

### 五步流程
```
1. 立项   PROJECT_STATUS.md 追加 - [ ] #T<n> [S/L] 目标 + 范围/Non-goals/验证/回滚(L)
2. 实现   严守白名单；范围外问题只记待办，不顺手展开
3. 验证   贴真实命令输出；开发态定向测试 / 上线态全套+回读；连续失败 2 次停手汇报
4. 记录   全过后才勾 [x] 并补验证证据；有取舍的决策沉淀 D<n>/ADR
5. 门禁   开发态停在待提交；push/deploy 需用户确认；部署后回读核验，异常优先回滚
```

### 任务写法（PROJECT_STATUS.md）
```md
## 任务清单（进度 x/N）
- [ ] #T1 [L] 一句话目标
  - 范围：src/、test/ ｜ 不做：不改配置
  - 验证：<实测方式> ｜ 测试：<命令与预期>
  - 回滚：<仅 L 级> ｜ 文档：<仅 L 级，docs/specs/... 或 docs/adr/...>
- [x] #T2 [S] 已完成的（2026-12-23）→ 做了啥；验证：<命令 + 输出摘要 + 结论>
```

### 决策沉淀（docs/adr/）
- `L` 级必写；`S` 级仅在有取舍/推翻既有做法时写。格式用 `templates/decision.md`：
  **背景 / 采纳 / 否决（必填，最易丢的信息）/ 权衡 / 风险**；
- **修订不删旧条目**：状态标【已被取代】或【废弃】，正文保留。

### Commit 约定
```
fix: xxx  #T3
Assisted-by: opencode
Decision: D2
Spec: docs/specs/xxx.md
```
`#T<n>` 必填；trailer 有则必填（`git log --grep "Decision: D2"` 可直接检索）。

### 门禁脚本（可选，治"长会话约束漂移"）
```bash
ln -s "$PWD/scripts/check-workflow.sh" .git/hooks/pre-commit
ln -s "$PWD/scripts/check-workflow.sh" .git/hooks/commit-msg
```
校验策略——**安全红线阻断、流程项警告**：
- 🚫 阻断（exit 1）：暂存含密钥/Token/私钥；
- ⚠️ 警告（exit 0）：改了代码但 `PROJECT_STATUS.md` 未同步、越界文件（白名单自动解析自清单「范围：」行）、commit message 缺 `#T<n>`。

## 升级 / 卸载

```bash
./install.sh opencode --force    # 升级（旧版自动备份）
rm -rf ~/.config/opencode/skills/dev-workflow   # 卸载
```

## FAQ

**Q: 为什么 S 级禁止另开文档？**
进度文档泛滥是可追溯性的天敌。清单一行 + 同行验证证据 = 最小必要记录；Spec/ADR 是产物不是进度，仅 L 级按需导出。

**Q: 为什么校验脚本有的警告有的阻断？**
密钥进 Git 历史是不可逆事故，必须硬阻断；流程项若也阻断，会被开发者卸载——警告保命。

**Q: 与会话导出类工具（Session Control、GitMemo 等）什么关系？**
它们解决"原始会话归档"，本 skill 解决"工程纪律 + 决策蒸馏"。原始聊天流水禁止整篇落盘——仓库里只留 Spec/ADR/决策摘要。
