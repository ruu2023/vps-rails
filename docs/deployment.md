# 開発・デプロイ手順

## ローカル開発（OrbStack / Docker）

初回起動:

```sh
bin/dev-docker
```

`127.0.0.1:3001` で開発環境が起動する。初回は `.env.example` から `.env` を作成する。Googleログインを使う場合は、ローカル用OAuthクライアントの値を `.env` に設定する。

テスト:

```sh
bin/test-docker
```

特定のテストだけを実行する場合:

```sh
bin/test-docker test/controllers/kaikei/transactions_controller_test.rb
```

ローカルでは `compose.local.yml` を重ね、Mac mini専用の外部ネットワーク `tunnel-net` の代わりに隔離されたローカルネットワークを作る。

## 本番デプロイ

前提:

1. 変更を `main` にコミットする。
2. テストを通す。
3. GitHubの `origin/main` へpushする。
4. ローカル作業ツリーをクリーンにする。

デプロイ:

```sh
bin/deploy-mac-mini
```

スクリプトは以下を順番に実施する。

1. ローカルのブランチ、作業ツリー、`origin/main` との一致を検査
2. Mac mini上でGitHubの `main` をfast-forwardのみで反映
3. 本番コンテナの `/rails/storage` を圧縮バックアップ
4. `vps_rails` イメージのみ再ビルド・再作成
5. `http://127.0.0.1:3000/up` を最大60秒確認
6. `https://ruu2023.com/up` を確認

バックアップはMac miniの以下に保存する。

```text
/Volumes/docker-storage/docker-apps/backups/vps-rails/
```

`vps_rails_dev` と `cloudflared` はデプロイ時に再起動しない。

接続先を一時的に変更する場合は環境変数を使う。

```sh
DEPLOY_HOST=user@example DEPLOY_PATH=/path/to/app bin/deploy-mac-mini
```

## 障害時

ヘルスチェックに失敗した場合、スクリプトはエラー終了して直近100行の本番ログを表示する。DBを戻す必要がある場合は、`docs/db/backup-rollback-verification.md` を参照し、デプロイ直前に作成されたバックアップを使う。
