# /ship - Branch → Commit → Push → PR → Merge ワークフロー

変更を整理してPR作成、CI通過、マージまで一気に進めるワークフロー。

## 手順

1. **現状確認**: `git status` と `git diff` で変更内容を把握
2. **ブランチ作成**: mainにいる場合、変更内容に基づいた名前でフィーチャーブランチを作成（`feat/`, `fix/`, `refactor/` など）
3. **変更の分類**: 変更をアーキテクチャ層・機能領域ごとにグルーピング
4. **コミット**: グループごとに意味のある粒度でコミット
   - Conventional Commits形式（`feat:`, `fix:`, `refactor:` など）
   - 日本語で詳細に記述
   - 無関係な変更を1コミットにまとめない
5. **ビルド検証**: コミット後にビルド・テストを実行して確認
6. **Push**: リモートにpush（`git push -u origin <branch>`）
7. **PR作成**: `gh pr create` でPR作成
   - タイトルは簡潔に（70文字以内）
   - 本文はレビュアー目線で丁寧に（見てほしい点を明記）
8. **CI監視**: `gh pr checks --watch` でCI完了を待つ
9. **CI失敗時**: エラーを修正 → 再コミット → 再push → 再監視を繰り返す
10. **Merge**: CI成功後 `gh pr merge --squash --delete-branch` でマージ
11. **Main復帰**: `git checkout main && git pull` でローカルを最新化

## ルール

- mainブランチに直接コミットしない
- 各コミットが単一の論理的単位であること
- pushする前にビルド・テストが通ることを確認
- `.env` やクレデンシャルファイルをステージングしない
