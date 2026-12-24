# agents

自作の Agent Skills・slash commands・Cursor project rules。正本は [`skills/`](skills/)、[`commands/`](commands/)、[`.cursor/rules/`](.cursor/rules/)。

## インストール

### skills

[`gh skill`](https://cli.github.com/manual/gh_skill) でリリース版をコピーする。

```bash
# ~/.agents/skills
gh skill install novr/agents --all --agent universal --scope user
# ~/.claude/skills
gh skill install novr/agents --all --agent claude-code --scope user
```

単体なら `--all` の代わりに skill 名を渡す。

以前の `sync.sh` が作った skill の symlink が残っている場合は、先に外す。

更新は、変更をマージして `gh skill publish --tag vX.Y.Z` でリリースしたあとに行う。

```bash
gh skill update --all
```

### commands

`~/.agents/commands` へ symlink する。

```bash
./sync.sh
```

`.cursor/rules/` は Cursor がワークスペースから読む。

## License

[MIT](LICENSE)。`slot-worktree` の一部は ConnorGriffin `spin-worktree` 由来（[skills/slot-worktree/NOTICE](skills/slot-worktree/NOTICE)）。

## 前提（スキル横断）

- [GitHub CLI](https://cli.github.com/) (`gh`) と公式 skill `gh`
- `pr-review-memory`: [Exocortex](https://github.com/fuwasegu/exocortex) MCP（任意）
- `slot-worktree`: Python 3

各 skill / command / rule の手順・オプションはそれぞれのファイルを見る。
