# ローカルでも GitHub Actions でも、同じコマンドで同じパイプラインを動かすための Makefile
#
#   make help      … コマンド一覧
#   make ci        … Floci 起動 → パイプライン → Floci 停止（ローカルで CI を丸ごと再現）

SHELL := /bin/bash
TF    := terraform -chdir=terraform

# Floci 向けの接続設定（すでに環境変数があればそちらを優先）
export AWS_ENDPOINT_URL      ?= http://localhost:4566
export AWS_ACCESS_KEY_ID     ?= test
export AWS_SECRET_ACCESS_KEY ?= test
export AWS_DEFAULT_REGION    ?= us-east-1
export TF_IN_AUTOMATION      := 1

.DEFAULT_GOAL := help
.PHONY: help up wait down clean init fmt fmt-check validate plan apply test destroy pipeline ci

help: ## コマンド一覧を表示
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

# ---- Floci -------------------------------------------------------------------

up: ## Floci を起動
	docker compose up -d

wait: ## Floci が応答するまで待つ
	bash scripts/wait-for-floci.sh

down: ## Floci を停止（memory モードなので状態も消える）
	docker compose down -v

clean: ## Terraform のローカル状態と plan ファイルを削除
	rm -f terraform/terraform.tfstate terraform/terraform.tfstate.backup terraform/tfplan

# ---- Terraform ---------------------------------------------------------------

init: ## terraform init
	$(TF) init -input=false

fmt: ## コードを整形（コミット前に）
	$(TF) fmt -recursive

fmt-check: ## 整形されているか確認（CI 用）
	$(TF) fmt -check -recursive -diff

validate: ## 構文・参照のチェック
	$(TF) validate

plan: ## 変更内容を確認し tfplan に保存
	$(TF) plan -input=false -out=tfplan

apply: ## 保存した tfplan を適用
	$(TF) apply -input=false tfplan

test: ## 作ったリソースが実際に動くか確認
	bash scripts/smoke-test.sh

destroy: ## 全部消す
	$(TF) destroy -input=false -auto-approve

# ---- パイプライン -------------------------------------------------------------

pipeline: init fmt-check validate plan apply test destroy ## CI と同じ流れを実行（Floci は起動済み前提）

ci: clean up wait ## Floci 起動からパイプライン、停止までを丸ごと実行
	@$(MAKE) --no-print-directory pipeline; status=$$?; \
		$(MAKE) --no-print-directory down clean; \
		exit $$status

.PHONY: practice-check
practice-check: ## practice/のfmtとvalidateをチェック
	terraform -chdir=practice init -input=false -backend=false
	terraform -chdir=practice fmt -check -recursive
	terraform -chdir=practice validate
