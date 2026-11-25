# floci-terraform-lab

本物の AWS を使わず（＝お金をかけず）に、Terraform を **ローカルの AWS エミュレータ Floci** に対して
`plan → apply → テスト → destroy` する練習環境です。
同じパイプラインを **手元（make）** と **GitHub Actions** の両方で動かせます。

```
┌──────────── Windows ─────────────────────────────────────────────┐
│  Docker Desktop（WSL 2 エンジン）                                 │
│     └─ floci コンテナ  :4566  ← AWS API のふりをする               │
│                         ▲                                         │
│  WSL 2: AlmaLinux       │ http://localhost:4566                    │
│     ├─ terraform  ──────┤                                         │
│     ├─ aws cli    ──────┘                                         │
│     └─ make（ローカル CI）                                         │
└──────────────────────────────────────────────────────────────────┘
        │ git push
        ▼
  GitHub Actions: Floci をサービスコンテナで起動して同じ make を実行
```

作られるもの（`terraform/main.tf`）:

| リソース | 内容 |
|---|---|
| S3 バケット | バージョニング・AES256 暗号化・パブリックアクセスブロック |
| DynamoDB テーブル | オンデマンド課金、ハッシュキー `id` |
| IAM ロール + ポリシー | ECS タスクロール。`Resource = "*"` を使わない最小権限 |

> 一度に全部やらなくて大丈夫です。**今日は 1〜3 章まで**、で十分です。

---

## 1. 前提チェック（Windows 側）

PowerShell で:

```powershell
wsl -l -v
```

AlmaLinux の `VERSION` が **2** になっていれば OK。`1` の場合は:

```powershell
wsl --set-version <ディストリ名> 2
```

Docker Desktop の設定:

1. **Settings > General** で「Use the WSL 2 based engine」がオン
2. **Settings > Resources > WSL Integration** で **AlmaLinux のトグルをオン** → Apply & Restart

AlmaLinux のターミナルで確認:

```bash
docker version            # Client と Server の両方が表示されれば OK
docker compose version
```

---

## 2. AlmaLinux に道具を入れる

まずバージョンを確認（9 か 10 かで少し変わります）:

```bash
cat /etc/os-release | grep VERSION_ID
```

### 基本ツール

```bash
sudo dnf install -y make unzip git
```

### Terraform（HashiCorp 公式リポジトリ）

```bash
sudo dnf install -y yum-utils
sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo
sudo dnf install -y terraform
terraform version
```

> **AlmaLinux 10 で 404 エラーになる場合**: リポジトリ側に 10 用がまだ無い可能性があります。
> `/etc/yum.repos.d/hashicorp.repo` の `baseurl` にある `$releasever` を `9` に書き換えてから
> もう一度 `sudo dnf install -y terraform` を実行してください。

### AWS CLI v2（公式インストーラ）

```bash
cd /tmp
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip
unzip -q awscliv2.zip
sudo ./aws/install
aws --version
```

> AWS CLI に**本物の認証情報を設定する必要はありません**。このプロジェクトは `test` / `test` のダミーで動きます。

---

## 3. 動かしてみる

### プロジェクトを WSL 側に置く

Windows のダウンロードフォルダに zip を落とした場合:

```bash
cd ~
cp /mnt/c/Users/<Windowsのユーザー名>/Downloads/floci-terraform-lab.zip .
unzip floci-terraform-lab.zip
cd floci-terraform-lab
```

> `/mnt/c/...` 上で作業すると遅く、改行コードや権限でハマりやすいので、**WSL のホーム（`~`）配下**に置きます。

### 一歩ずつ

```bash
make            # コマンド一覧
make up         # Floci を起動
make wait       # 応答するまで待つ
make init       # terraform init（プロバイダのダウンロード）
make fmt        # 整形（最初に一度）
make plan       # 何が作られるか確認
make apply      # 作る
make test       # 作ったものが実際に動くか確認
make destroy    # 消す
make down       # Floci を止める
```

`make test` の出力が全部 `OK` なら成功です。

### まとめて（ローカル CI）

```bash
make ci
```

`Floci 起動 → init → fmt チェック → validate → plan → apply → テスト → destroy → Floci 停止`
を一気に流します。GitHub Actions で動くのとまったく同じ流れです。

---

## 4. GitHub Actions で本物の CI にする

1. GitHub に**パブリック**リポジトリを作る（標準ランナーはパブリックなら無料）
2. push する:

   ```bash
   git init
   git add .
   git commit -m "Initial commit: Terraform on Floci"
   git branch -M main
   git remote add origin https://github.com/<ユーザー名>/floci-terraform-lab.git
   git push -u origin main
   ```

3. リポジトリの **Actions** タブで `terraform-ci` が走るのを確認

以降は push や Pull Request のたびに自動で `plan → apply → テスト → destroy` されます。
本物の AWS につながないので **Secrets の登録は不要**、コードに入っているのもダミー認証情報だけです。

> `make init` で生成される `terraform/.terraform.lock.hcl` は**コミットしてください**（プロバイダのバージョン固定）。

---

## 5. 安全のための仕掛け（読み飛ばし可）

- `providers.tf` で `access_key = "test"` を**明示**しているので、手元に本物の AWS 認証情報があっても使われません
- `variables.tf` の `validation` で、エンドポイントに localhost / floci 以外を指定できないようにしています
- `docker-compose.yml` では Docker ソケットを**渡していません**（Floci にホストの Docker 操作権限を与えない）。
  Lambda / ECS / RDS を試すときだけコメントを外してください

---

## 6. 慣れてきたら試すこと

| テーマ | やること |
|---|---|
| **IAM を本当に効かせる** | `docker-compose.yml` の `FLOCI_SERVICES_IAM_ENFORCEMENT_ENABLED: "true"` を有効化。ロールを引き受けて、許可していない操作が拒否されるか確かめる |
| リモートステート | Floci の S3 に tfstate、DynamoDB でロック（バケットとテーブルは `terraform init` 前に作る必要あり） |
| モジュール化 | S3 部分を `modules/s3_bucket` に切り出す |
| 静的解析 | `tflint` / `trivy config` を pipeline に追加 |
| Lambda / ECS | Docker ソケットをマウントして試す |

---

## 7. トラブルシューティング

| 症状 | 確認すること |
|---|---|
| `docker: command not found` | Docker Desktop の WSL Integration で AlmaLinux がオンになっているか |
| `Cannot connect to the Docker daemon` | Docker Desktop が起動しているか（タスクトレイ） |
| `make wait` がタイムアウト | `docker compose ps` / `docker compose logs floci` |
| `make fmt-check` で失敗 | `make fmt` を実行してからコミット |
| `$'\r': command not found` | スクリプトが CRLF になっている。`sed -i 's/\r$//' scripts/*.sh` |
| 本物の AWS に繋がろうとしている気がする | `providers.tf` の `endpoints` に、使うサービスが全部書かれているか |
| `destroy` でバケットが消えない | `force_destroy = true` が効いているか。だめなら `make down` で Floci ごとリセット |

---

## 参考資料

- Floci 公式: https://www.floci.io/ ／ ドキュメント: https://floci.io/floci/
- Floci × Terraform: https://floci.io/floci/getting-started/terraform/
- Floci 環境変数: https://floci.io/floci/configuration/environment-variables/
- Floci Docker 設定: https://floci.io/floci/configuration/docker/
- Docker Desktop WSL 2 バックエンド: https://docs.docker.com/desktop/features/wsl/
- Terraform インストール: https://developer.hashicorp.com/terraform/install
- AWS CLI v2 インストール: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
- GitHub Actions の課金: https://docs.github.com/en/billing/concepts/product-billing/github-actions
