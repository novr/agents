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

更新は、`main` へマージして `gh skill publish --tag vX.Y.Z` でリリースしたあと、上の 2 つを `--force` 付きで再実行する。`gh skill update --all` は新しく追加した skill を導入せず、他リポジトリの skill も更新する。削除・改名した skill は、どちらの方法でも残るので手動で消す。

以前の `sync.sh` が作った symlink が残っていると、`--force` がリンク先の正本を上書きする。先にリポジトリのルートで外す。

```bash
for s in skills/*/; do
  for d in ~/.claude/skills ~/.agents/skills; do
    if [ -L "$d/$(basename "$s")" ]; then rm "$d/$(basename "$s")"; fi
  done
done
```

### commands

`~/.agents/commands` へ symlink する。checkout の内容が即時反映されるので、対応する skill の変更はリリースして揃える。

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
