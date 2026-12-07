variable "bucket_name" {
  description = "練習用バケットの名前"
  type        = string
  default     = "practice-bucket-001"

  validation {
    condition = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    # can(...)  : 中の処理がエラーなら false、成功なら true を返す
    # regex(...) : 正規表現に一致するかチェック（一致しないとエラー）
    #   ^[a-z0-9]       先頭は小文字か数字
    #   [a-z0-9.-]{1,61} 途中は小文字・数字・ドット・ハイフンが1〜61文字
    #   [a-z0-9]$       最後も小文字か数字
    #   → 合計 3〜63 文字（S3 バケット名のルール）
    error_message = "バケット名は小文字・数字・ハイフン・ドットで3〜63文字にしてください。"
  }
}
