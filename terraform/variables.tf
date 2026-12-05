variable "floci_endpoint" {
  description = "Floci のエンドポイント URL"
  type        = string
  default     = "http://localhost:4566"

  # 本物の AWS のエンドポイントを誤って指定できないようにするガード
  validation {
    condition     = can(regex("^http://(localhost|127\\.0\\.0\\.1|floci)(:[0-9]+)?/?$", var.floci_endpoint))
    error_message = "floci_endpoint にはローカルの Floci（localhost / 127.0.0.1 / floci）だけを指定できます。"
  }
}

variable "region" {
  description = "AWS リージョン（Floci 上の論理的なもの）"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "リソース名のプレフィックス"
  type        = string
  default     = "lab"
}

variable "env" {
  description = "環境名（devまたはprd）"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prd"], var.env)
    error_message = "env は dev か prd を指定してください。"
  }
}
