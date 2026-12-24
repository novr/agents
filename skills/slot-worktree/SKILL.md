---
name: slot-worktree
description: >-
  Fixed-slot isolated Git worktrees under
  ${AGENT_WORKTREE_ROOT:-~/worktrees}/<key>/slot-<N>. Use when isolating
  parallel branch or PR head work without touching the control checkout.
  Commands: spin, status, free, prune.
license: MIT
---

# slot-worktree

制御 checkout を切り替えず `slot-1`..`slot-6` に隔離する。出典は [NOTICE](NOTICE)。

既定ルート `${AGENT_WORKTREE_ROOT:-~/worktrees}`（`--worktree-root` 可）。配置キーは `--remote`（既定 `origin`）の `owner/repo` をサニタイズし、取れなければ `basename-<hash>`（basename 衝突回避）。指定 remote が未設定でもローカルブランチがあれば `spin --branch` 可。`--pr` は GitHub 解決が必要。

## 実行

1. この skill のディレクトリを解決する
2. 実行（成功時 stdout は JSON のみ）:

```bash
python3 <slot-worktree-skill-dir>/scripts/slot-worktree.py <subcommand> ...
```

| サブコマンド | 用途 |
|-------------|------|
| `spin --branch <name>` | 既存 checkout 再利用、または割り当て（未作成の slot → 解放が最も古い slot の順） |
| `spin … --clean` | 解放済み slot を再利用するとき、残った ignored ファイルを削除。既存 checkout の再利用では削除しない（実施の有無は JSON の `cleaned`） |
| `spin --pr <n>` | head 解決して同上（fork は失敗） |
| `status` | `in-use` / `freed` / `missing` / `orphan-dir`。割り当て可能なら `available: true` |
| `free --slot N` / `free --branch NAME` | detach して解放。ディレクトリは残す。dirty は失敗 |
| `free … --remove` | ディレクトリごと削除。`--force` は明示時のみ |
| `prune` | merge 済みかつ clean な slot を detach して解放し、空き slot を報告 |

共通: `--repo` / `--worktree-root` / `--remote` / `--dry-run`。

`worktree` を作業ルートにする。`cursor <slot>` は起動しない。CLI は push しない。

| `kind` | `slot` | |
|--------|--------|--|
| `slot` | 1..6 | `free` 可（手動または満杯時 `prune`） |
| `control` / `other` | `null` | 既存 path で続行。**`free` しない** |

解放判定は `slot != null` のみ。

## エージェント

1. `spin --branch <head>`（または `--pr`）
2. `worktree` で `move_agent_to_root` を単独呼び出しする（他ツールと並列実行しない）
3. ルート移動せず絶対パス編集しない
4. `free` は `slot` が数のときだけ
5. `free` 後に同じチャットで作業を続けるときは、先に `spin --branch` し直し、返った `worktree` へ移動する（元の slot は別ブランチに再利用されている可能性がある）

移動失敗時:
- Smart Mode でブロックされたら、同一の `move_agent_to_root` を承認カード付きで再試行する
- リモート未 push 起因（`Remote branch not found` 等）なら、必要なら手動 `push -u` 後に `move_agent_to_root` を再試行する
- `move_agent_to_cloned_root` は slot に使わない（同ブランチの clone 専用で、別ブランチの slot ではブランチ不整合を起こす）
- 移動不能なら編集しない

## 解放

呼び出し元の責任。dirty、またはどの ref にも属さない detached commit で失敗したら保持して報告。`orphan-dir` は `free --force`。

`free` はディレクトリを残すので、チャットのルートでも続行できる。ignored ファイル（`.env`、依存物、ビルド生成物）も残り、再利用後の検証に影響しうる。不要と分かっているときだけ `spin --clean` で消す（`.env` も消える）。

再利用しない slot: 解放後に dirty になった、HEAD が動いた、残ったファイルが切り替え先で上書きされる、または `.gitignore` の違いで未追跡として現れる（後の 2 つは `--clean` なら再利用できる）。

解放後に編集してしまった slot は、変更を残すなら slot 内で `git switch <元のブランチ>`（別の場所で checkout 済み、または切り替えを拒否されたら `git switch -c <新ブランチ>`）してコミットし、改めて `free` する。detached のままコミット済みなら `git switch -c <新ブランチ>` で保護する。破棄はユーザーの明示時だけ `free --slot N --remove --force`。

同じブランチの slot を複数チャットで共有しているとき、`free` は他方も detached にする。

`--remove` はディスクを空けるときだけ使う。

- チャットのルートを消すと、そのチャットは ENOENT で続行できない。自チャットのルートなら、先に `move_agent_to_root` で JSON の `repo` へ戻す。移動できなければ削除しない
- 他チャットのルートかどうかは検知しない。消えた場合は `spin --branch <name> --slot N` で同じ path に復元できる（その slot が空いているとき）
- ignored ファイルは `--force` なしでも黙って消えるため、先に `git status --ignored` で確認する

### 満杯時（空きなしで `spin` が失敗したとき）

1. `prune --dry-run` で解放対象を確認し、`prune` を実行する。
2. JSON の `freed`（解放した slot と根拠）、`skipped`（残した slot と理由）、`free_slots`（空き）を報告する。
3. `free_slots` があれば `spin` を再実行する。空かつ `skipped` が `orphan-dir` のみなら、中身が不要と確認できたときだけ `free --slot N --force`。
4. それでも空きがなければ（未 merge の PR、レビュー後に head が進んだ PR などは `prune` 対象外）、`skipped` を示してどの slot を `free` するかユーザーに確認する。独断で解放しない。

`prune` が解放する条件（すべて満たすとき）:

- ブランチ tip が merged PR の head と同一コミット（`gh`）、またはデフォルトブランチの祖先で、かつ自身の upstream を持つ（upstream なしは「作っただけで未着手」と区別できないため解放しない。squash merge は前者でのみ判定）
- 未コミット変更・untracked がない（ignored は残るため条件にしない）
- detached でない、実行時の cwd が slot 配下でない

`orphan-dir` は削除しない。`--remote` があれば先に fetch する。`gh` 照会は lock 外で行い、lock 内で tip の変化を再確認する。

指定 remote があるときだけ fetch する（既存ローカル tip は書き換えない）。remote 未設定時はローカルブランチのみ。

## 制約

- 上限 6。空きなし・fork PR・lock 失敗・指定 remote 未設定かつローカルブランチなしは非 0
- Cursor 公式 `/worktree` とは別系統
