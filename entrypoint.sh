#!/usr/bin/env bash
set -euo pipefail

# 평가 환경의 GPU 메모리 상한은 24GiB(weight 포함)입니다. --gpu-memory-utilization은 전체 메모리 대비
# 비율이므로, 시작 시점의 남은 메모리(1GiB 여유)와 23GiB 중 작은 값을 기준으로 다시 계산합니다.
GPU_UTIL=$(python3 -c "
import torch
free, total = torch.cuda.mem_get_info()
budget = min(free - 2**30, 23 * 2**30)
print(f'{budget / total:.3f}')")
echo "[entrypoint] gpu-memory-utilization=${GPU_UTIL}" >&2

exec vllm serve "${MODEL_PATH:-/model}" \
  --served-model-name "${SERVED_MODEL_NAME:-submission}" \
  --host 0.0.0.0 --port "${PORT:-8000}" \
  --max-model-len 262144 \
  --gpu-memory-utilization "$GPU_UTIL" \
  "$@"
