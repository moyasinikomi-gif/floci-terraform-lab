# modules/s3

練習用の S3 バケットを1つ作るモジュール（部品）です。

## フォルダ構成

```
practice/                ← terraform はここで実行する（ルートモジュール）
└── modules/
    └── s3/              ← このモジュール（部品）
        ├── main.tf      ← 作るもの（S3 バケット）
        ├── variables.tf ← 入力：呼び出し元から受け取る値
        ├── outputs.tf   ← 出力：呼び出し元へ返す値
        └── versions.tf  ← 使うプロバイダの宣言

```

## 使い方

`practice/main.tf` から、次のように呼び出します。

```hcl
module "app_bucket" {
  source        = "./modules/s3"
  bucket_name   = "practice-bucket-001"
  settings = {
    force_destroy = false
    versioning    = false
  }
  tags = {
    Environment = "Dev"
  }
}
```
| 入力 | 型 | 必須 | 説明 |
| --- | --- | --- | --- |
| bucket_name | string | ○ | バケット名（小文字・数字・ハイフン・ドット、3〜63文字） |
| settings.force_destroy | bool | | 中身ごと削除するか（初期値 false） |
| settings.versioning | bool | | S3バケットのバージョニング（上書き・削除前の状態を残す機能）を有効にするか （初期値 false） |
| tags | map(string) | | タグ（初期値 {}） |
```
| 出力 | 説明 |
| --- | --- |
| bucket_name | バケット名 |
| bucket_arn | バケットの ARN |
```
## 注意
- terraform コマンドは `practice/` で実行する。このフォルダで実行すると、値を渡す人がいないので `bucket_name` の入力を求められる。
- このフォルダで init すると lock ファイルができるが、バージョンを決めるのはルートなので不要（`.gitignore` で除外済み）。
