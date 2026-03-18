---
description: Gitルール。コミットやブランチ操作時に参照する。
user_invocable: true
---

# Git Rules

- **mainブランチは保護**: 直接push/merge禁止
- 「マージして」と言われたら → **PRを作成する**
- `git reset --hard` は実行前にユーザーに確認する
- 破壊的Git操作（force push等）は実行前に必ず確認する
- コミットメッセージは日本語OK（Conventional Commits形式推奨）

## コミット手順

1. `git add` で対象ファイルをステージング（`git add -A` は避け、ファイル名を明示する）
2. `git diff --staged` でステージング内容を確認（無関係なファイルが含まれていないか）
3. `git commit` でコミット
