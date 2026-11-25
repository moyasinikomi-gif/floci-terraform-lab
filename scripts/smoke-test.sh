#!/usr/bin/env bash
# terraform apply のあとに、作ったリソースが「期待どおりに動くか」を AWS CLI で確かめる。
# plan が通る = 正しい、ではないので、CI では「実際に使ってみる」工程を入れておく。
set -euo pipefail

: "${AWS_ENDPOINT_URL:?AWS_ENDPOINT_URL が未設定です（make 経由で実行してください）}"

TF_DIR="${TF_DIR:-terraform}"
tf_out() { terraform -chdir="${TF_DIR}" output -raw "$1"; }

BUCKET="$(tf_out bucket_name)"
TABLE="$(tf_out table_name)"
ROLE="$(tf_out role_name)"
POLICY_ARN="$(tf_out policy_arn)"

pass=0
fail=0

check() {
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "  OK  ${name}"
    pass=$((pass + 1))
  else
    echo "  NG  ${name}"
    fail=$((fail + 1))
  fi
}

# ---- 個別のチェック ---------------------------------------------------------

bucket_exists() {
  aws s3api head-bucket --bucket "${BUCKET}"
}

versioning_enabled() {
  [[ "$(aws s3api get-bucket-versioning --bucket "${BUCKET}" \
    --query Status --output text)" == "Enabled" ]]
}

encryption_aes256() {
  [[ "$(aws s3api get-bucket-encryption --bucket "${BUCKET}" \
    --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' \
    --output text)" == "AES256" ]]
}

public_access_blocked() {
  [[ "$(aws s3api get-public-access-block --bucket "${BUCKET}" \
    --query 'PublicAccessBlockConfiguration.RestrictPublicBuckets' \
    --output text)" == "True" ]]
}

s3_roundtrip() {
  local body="hello-floci-$$"
  echo "${body}" | aws s3 cp - "s3://${BUCKET}/data/smoke.txt"
  [[ "$(aws s3 cp "s3://${BUCKET}/data/smoke.txt" -)" == "${body}" ]]
}

dynamodb_roundtrip() {
  aws dynamodb put-item --table-name "${TABLE}" \
    --item '{"id": {"S": "smoke-1"}, "note": {"S": "ok"}}'
  [[ "$(aws dynamodb get-item --table-name "${TABLE}" \
    --key '{"id": {"S": "smoke-1"}}' \
    --query 'Item.note.S' --output text)" == "ok" ]]
}

role_exists() {
  aws iam get-role --role-name "${ROLE}"
}

policy_attached() {
  aws iam list-attached-role-policies --role-name "${ROLE}" \
    --query 'AttachedPolicies[].PolicyArn' --output text | grep -q "${POLICY_ARN}"
}

# ---- 実行 -------------------------------------------------------------------

echo "== S3 (${BUCKET})"
check "バケットが存在する" bucket_exists
check "バージョニングが有効" versioning_enabled
check "暗号化が AES256" encryption_aes256
check "パブリックアクセスがブロックされている" public_access_blocked
check "オブジェクトの書き込み・読み出し" s3_roundtrip

echo "== DynamoDB (${TABLE})"
check "アイテムの書き込み・読み出し" dynamodb_roundtrip

echo "== IAM (${ROLE})"
check "タスクロールが存在する" role_exists
check "ポリシーがアタッチされている" policy_attached

echo
echo "結果: ${pass} 件成功 / ${fail} 件失敗"
[[ "${fail}" -eq 0 ]]
