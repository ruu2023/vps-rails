# デプロイ状況（2026-08-30）

## 概要

`vps-rails` は Mac mini (`sabanoMac-mini.local`) 上の Rancher Desktop / Docker で稼働し、共有 Cloudflare Tunnel を経由して本番環境と開発環境を公開している。

確認日時: 2026-08-30（Asia/Tokyo）

## 公開先

| 環境 | URL | Cloudflare Tunnel の転送先 | ローカルポート | 確認結果 |
| --- | --- | --- | --- | --- |
| 本番 | `https://ruu2023.com` | `http://vps_rails:80` | `127.0.0.1:3000` | `/up` が HTTP 200 |
| 開発 | `https://dev.ruu2023.com` | `http://vps_rails_dev:80` | `127.0.0.1:3001` | `/up` が HTTP 200 |

Cloudflare エッジで TLS を終端し、Tunnel からRailsコンテナへはHTTPで転送する。Rails本番環境では `config.assume_ssl = true` を設定済み。

## 配置場所

- アプリ: `/Volumes/docker-storage/docker-apps/app/vps-rails`
- Cloudflare Tunnel共有基盤: `/Volumes/docker-storage/docker-apps/cloudflare`
- Docker永続ストレージ: `/Volumes/docker-storage`

## コンテナ稼働状況

2026-08-30の確認時点では、以下のコンテナがすべて稼働中だった。

| コンテナ | イメージ | 状態 | 再起動回数 | 起動日時（UTC） |
| --- | --- | --- | --- | --- |
| `vps_rails` | `vps-rails-vps_rails` | running | 0 | 2026-07-18 02:45:39 |
| `vps_rails_dev` | `vps-rails-vps_rails_dev` | running | 0 | 2026-07-16 11:24:18 |
| `cloudflared` | `cloudflare/cloudflared:latest` | running | 0 | 2026-07-18 02:51:02 |

いずれもDockerのヘルスチェックは未設定。外形確認としてローカルおよび公開URLの `/up` がHTTP 200を返すことを確認した。

## Dockerネットワーク

外部ネットワーク `tunnel-net` を共有している。確認時点の参加コンテナは次のとおり。

- `vps_rails`
- `vps_rails_dev`
- `cloudflared`
- `immich_server`

Cloudflare Tunnelのingressは以下の対応になっている。

```yaml
ingress:
  - hostname: ruu2023.com
    service: http://vps_rails:80
  - hostname: dev.ruu2023.com
    service: http://vps_rails_dev:80
  - service: http_status:404
```

## データ永続化

- 本番: `vps_rails_storage` を `/rails/storage` にマウント
- 開発: `vps_rails_dev_storage` を `/rails/storage` にマウント
- 開発用gem: `vps_rails_dev_bundle` を `/usr/local/bundle` にマウント
- 開発コンテナはアプリの作業ツリーを `/rails` にバインドマウント

本番環境ではSQLiteの本体・キャッシュ・キュー・Cable用DBを名前付きボリューム内に保持する。

## デプロイ方式

旧VPSへのKamal / GitHub Actions自動デプロイは廃止済み。現在はMac mini上でDocker Composeを使って手動でビルド・更新する。

通常の本番更新は、内容を確認したうえでアプリ配置ディレクトリにて以下に相当する操作を行う。

```sh
docker compose build vps_rails
docker compose up -d vps_rails
```

実際のMac miniではRancher Desktop付属のDocker CLIを使用している。SSHの非ログイン環境ではDocker CLIが通常の `PATH` に含まれていない点に注意する。

## Gitと稼働イメージの差異

確認時点のMac mini上のリポジトリ:

- ブランチ: `main`
- `origin/main` と一致
- 最新コミット: `51a5a77 session`（2026-07-19 23:30:24 JST）
- 未コミット変更: `.DS_Store` のみ

本番コンテナは2026-07-18に起動しており、最新コミットはその翌日のため、現在の本番イメージには `51a5a77` が含まれていない可能性が高い。本番はソースをバインドマウントしていないため、リポジトリ更新だけでは反映されず、イメージの再ビルドとコンテナ更新が必要。

開発コンテナは作業ツリーをバインドマウントしているため、Mac mini上のファイル変更が直接反映される。

## 機密情報

`.env` から以下の値をコンテナへ注入している。値そのものはGit管理および本ドキュメントの対象外とする。

- `RAILS_MASTER_KEY`
- `GOOGLE_OAUTH_CLIENT_ID`
- `GOOGLE_OAUTH_CLIENT_SECRET`

## 未確認・要対応事項

- Cloudflare Tunnel越しのTurbo Streams / Solid Cable（WebSocket）動作
- Mac mini再起動後に `vps_rails`、`vps_rails_dev`、`cloudflared` が自動復帰すること
- 本番イメージと最新Gitコミットの一致確認、および必要に応じた再デプロイ
- Docker Composeレベルのヘルスチェック追加の要否

