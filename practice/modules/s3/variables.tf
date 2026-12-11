variable "bucket_name" {
  description = "バケット名"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "バケット名は小文字・数字・ハイフン・ドットで3〜63文字にしてください。"
  }
}

variable "force_destroy" {
  description = "中身ごと削除できるようにするか"
  type        = bool
  default     = false #削除時にtrueに変更すると削除される
}

variable "tags" {
  description = "バケットに付けるタグ"
  type        = map(string)
  default     = {}
}

variable "settings" {
  type = object({
    force_destroy = optional(bool, false)
    versioning    = optional(bool, false)
  })
  default = {}
}
