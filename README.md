# dev-workflow

> **怎么防止 Claude Code / Codex / OpenCode 在改 Bug 时顺手重构你 5 个无关文件，或者删掉测试断言来凑绿灯？**
>
> 一个给 Coding Agent 装上的开发纪律 Skill：**清单驱动 + S/L 分级 + 范围约束 + 证据门禁 + 决策沉淀**。不讲方法论，全是可执行的硬约束。

## 翻车对比

| 无约束的 AI 编程 | 装上 dev-workflow |
|---|---|
| "顺手"重构了 5 个无关文件 | 立项锁死**白名单 + Non-goals**，脚本自动点名越界文件 |
| 口头汇报"测试已通过" | 强制**贴真实命令输出**（通过/失败数、退出码） |
| 删掉/放宽断言凑绿灯 | 红线：**严禁凑绿灯**；同一问题连修 2 次失败 → 立即停手汇报 |
| 改完直接 push 上线 | 停在**本地待提交**，push/deploy 必须用户确认，部署后回读核验 |
| "为什么这么写"埋在聊天记录里 | 决策沉淀 ADR（**否决方案必填**），修订不删只翻状态 |
| 密钥随手贴进 commit | 门禁脚本**硬阻断**密钥/Token/私钥入仓 |

## 30 秒上手

```bash
git clone https://github.com/fenh-z/dev-workflow.git

# 一条命令装到你的 agent（选一个执行）
mkdir -p ~/.config/opencode/skills/dev-workflow && cp -R dev-workflow/SKILL.md dev-workflow/templates dev-workflow/scripts ~/.config/opencode/skills/dev-workflow/   # OpenCode
mkdir -p ~/.claude/skills/dev-workflow && cp -R dev-workflow/SKILL.md dev-workflow/templates dev-workflow/scripts ~/.claude/skills/dev-workflow/                        # Claude Code
mkdir -p ~/.codex/skills/dev-workflow && cp -R dev-workflow/SKILL.md dev-workflow/templates dev-workflow/scripts ~/.codex/skills/dev-workflow/                         # Codex
```

**怎么触发**：照常给 agent 提**具体需求**，末尾加一句「按 dev-workflow 走」即可进入流程；开发类关键词（修 bug/加功能/部署…）在多数 agent 下也会自动加载 skill，但别指望零提示全自动——**skill 管"怎么做"，需求本身仍要你提**。

**只想装个客观门禁？** 不用整套流程，两条命令把脚本挂到任意仓库：

```bash
ln -s /path/to/dev-workflow/scripts/check-workflow.sh .git/hooks/pre-commit
ln -s /path/to/dev-workflow/scripts/check-workflow.sh .git/hooks/commit-msg
```

- 🚫 **阻断**：暂存含密钥/Token/私钥；
- ⚠️ **警告**：改代码但 `PROJECT_STATUS.md` 未同步、越界文件（白名单自动解析）、commit 缺 `#T<n>`。

边界要说清：脚本只能查**客观可查**的（泄密、越界、清单同步、任务号）；**"假绿"它查不出来**——脚本不知道测试是否真跑过。防谎报靠 SKILL.md 的提示词约束（贴真实输出、禁删断言），而那需要 skill 在会话中生效 + 人工核对证据，脚本只是兜底提醒。

## 它是怎么工作的（5 步闭环）

```
1. 立项   PROJECT_STATUS.md 追加 - [ ] #T<n> [S/L] 目标 + 范围/Non-goals/验证/回滚(L)
2. 实现   严守白名单；范围外问题只记待办，不顺手展开
3. 验证   贴真实输出；连续失败 2 次停手汇报，不发散乱改
4. 记录   全过后才勾 [x]；有取舍的决策沉淀 ADR（含否决方案）
5. 门禁   开发态停在待提交；push/deploy 需确认；异常优先回滚
```

**S/L 分级**：`S` 级小改全程只碰一份清单；`L` 级（跨模块/DB 协议/高危重构）强制回滚预案 + 按需导出 `docs/specs/`、`docs/adr/`。真实用例见 [`examples/PROJECT_STATUS.md`](examples/PROJECT_STATUS.md)。

## 目录结构

```
dev-workflow/
├── SKILL.md                  # 总控契约（精简常驻；格式细节外置，防上下文膨胀）
├── templates/
│   ├── spec.md               # L 级需求/工程分析契约
│   └── decision.md           # ADR 精简版（背景/采纳/否决/权衡/风险）
├── scripts/
│   └── check-workflow.sh     # 客观门禁（可独立使用，见上文）
├── examples/
│   └── PROJECT_STATUS.md     # 脱敏真实样例（3 个任务的完整写法）
├── LICENSE                   # MIT
└── README.md
```

## 使用说明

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
`L` 级必写；`S` 级仅在有取舍/推翻既有做法时写。用 `templates/decision.md`：
**背景 / 采纳 / 否决（必填——这是最易丢的信息）/ 权衡 / 风险**。
**修订不删旧条目**：状态标【已被取代】或【废弃】，正文保留——留得住"否决过的路"，后人才不会重走。

### Commit 约定
```
fix: xxx  #T3
Assisted-by: opencode
Decision: D2
Spec: docs/specs/xxx.md
```
`#T<n>` 必填；trailer 有则必填，`git log --grep "Decision: D2"` 直接可检索。

### 完成定义（DoD）
- **开发态完成** = 不越界 + 编译/定向测试全绿（附真实输出）+ 验收实测过 + 清单已勾 + 按规则决策沉淀 + 无遗留未告知缺陷
- **上线态完成** = 开发态完成 + 全套测试全绿 + 用户确认后 commit/push/deploy + 线上回读核验 + 清单补记

## FAQ

**为什么 S 级禁止另开文档？** 进度文档泛滥是可追溯性的天敌。清单一行 + 同行验证证据 = 最小必要记录；Spec/ADR 是产物不是进度，仅 L 级按需导出。

**为什么校验脚本有的警告有的阻断？** 密钥进 Git 历史是不可逆事故，必须硬阻断；流程项若也阻断会被开发者卸载——警告保命。

**和会话导出类工具（Session Control、GitMemo）什么关系？** 它们解决"原始会话归档"，本 skill 解决"工程纪律 + 决策蒸馏"。原始聊天流水禁止整篇落盘——仓库里只留 Spec/ADR/决策摘要。

## License

[MIT](LICENSE)
