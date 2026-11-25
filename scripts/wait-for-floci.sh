#!/usr/bin/env bash
# Floci が HTTP で応答するまで待つ。
# （公式にヘルスチェック用のパスが明記されていないため、ポートが応答するかで判定する）
set -euo pipefail

ENDPOINT="${AWS_ENDPOINT_URL:-http://localhost:4566}"
TIMEOUT="${WAIT_TIMEOUT:-60}"

echo "Floci (${ENDPOINT}) の起動を待っています..."

for ((i = 1; i <= TIMEOUT; i++)); do
  code="$(curl -s -o /dev/null -w '%{http_code}' "${ENDPOINT}" || true)"
  if [[ "${code}" != "000" ]]; then
    echo "Floci が応答しました（HTTP ${code} / ${i} 秒）"
    exit 0
  fi
  sleep 1
done

echo "タイムアウト: ${TIMEOUT} 秒以内に Floci が応答しませんでした" >&2
echo "  docker compose ps / docker compose logs floci で状態を確認してください" >&2
exit 1
