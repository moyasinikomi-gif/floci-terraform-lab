# modules/s3

練習用の S3 バケットを1つ作るモジュール（部品）です。

## フォルダ構成

```
practice/            ← terraform はここで実行する（ルートモジュール）
└── modules/
    └── s3/          ← このモジュール（部品）
```

```
practice/            ← terraform はここで実行する（ルートモジュール）
└── modules/
    └── s3/          ← このモジュール（部品）
        └── variables.tf          ← このモジュールの変数ファイル
        └── output.tf          ← このモジュールの結果や他の設定ファイルへ渡すためのファイル

```

## 使い方

`practice/main.tf` から、次のように呼び出します。

```hcl
module "app_bucket" {
  source        = "./modules/s3"
  bucket_name   = "practice-bucket-001"
  force_destroy = true
  tags = {
    Environment = "Dev"
  }
}
```
| 入力 | 型 | 必須 | 説明 |
| --- | --- | --- | --- |
| bucket_name | string | ○ | バケット名（小文字・数字・ハイフン・ドット、3〜63文字） |
| force_destroy | bool | | 中身ごと削除するか（初期値 false） |
| tags | map(string) | | タグ（初期値 {}） |

| 出力 | 説明 |
| --- | --- |
| bucket_name | バケット名 |
| bucket_arn | バケットの ARN |

## 注意
- terraform コマンドは `practice/` で実行する。このフォルダで実行すると、値を渡す人がいないので `bucket_name` の入力を求められる。
- このフォルダで init すると lock ファイルができるが、バージョンを決めるのはルートなので不要（`.gitignore` で除外済み）。
