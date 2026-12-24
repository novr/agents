# agents

自作の Agent Skills・slash commands・Cursor project rules。正本は [`skills/`](skills/)、[`commands/`](commands/)、[`.cursor/rules/`](.cursor/rules/)。

## インストール

### `gh skill`（skills のみ）

```bash
gh skill install novr/agents --all
# 単体: gh skill install novr/agents slot-worktree
# user scope: gh skill install novr/agents --all --agent cursor --scope user
```

### `./sync.sh`（skills / commands）

```bash
./sync.sh
```

`sync.sh` は skills / commands のみ。`.cursor/rules/` は Cursor がワークスペースから読む。

## License

[MIT](LICENSE)。`slot-worktree` の一部は ConnorGriffin `spin-worktree` 由来（[skills/slot-worktree/NOTICE](skills/slot-worktree/NOTICE)）。

## 前提（スキル横断）

- [GitHub CLI](https://cli.github.com/) (`gh`) と公式 skill `gh`
- `pr-review-memory`: [Exocortex](https://github.com/fuwasegu/exocortex) MCP（任意）
- `slot-worktree`: Python 3

各 skill / command / rule の手順・オプションはそれぞれのファイルを見る。
