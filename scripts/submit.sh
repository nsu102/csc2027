#!/usr/bin/env bash
# 사용법: scripts/submit.sh <tag>      예) scripts/submit.sh v1.0.0
# 새 tag push = 제출 1회입니다. 팀당 하루 1회(00:00 KST 초기화)이고, 평가 중 오류가 나도 횟수에 포함됩니다.
set -euo pipefail

IMAGE=ghcr.io/nsu102/csc-server
REPO=nsu102/csc2027
TAG="${1:?usage: $0 <tag>  (e.g. v1.0.0)}"

cd "$(dirname "$0")/.."

if [[ ! "$TAG" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]]; then
  echo "tag 규칙 위반: 영문·숫자·_ . - 만, 128자 이하, 첫 글자는 영문·숫자·_" >&2; exit 1
fi
case "$TAG" in
  latest|aisc-registration) echo "$TAG 는 제출되지 않는 tag입니다." >&2; exit 1 ;;
esac
if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  echo "release $TAG 가 이미 있습니다. 같은 tag는 다시 제출되지 않으니 새 tag를 쓰세요." >&2; exit 1
fi

# release는 기본 branch(main)의 최신 commit에 tag를 겁니다. 제출 코드와 맞도록 push된 상태에서만 진행합니다.
git fetch -q origin main
if [[ -n "$(git status --porcelain)" ]]; then
  echo "commit하지 않은 변경이 있습니다." >&2; exit 1
fi
if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
  echo "HEAD가 origin/main과 다릅니다. main에 push한 뒤 제출하세요." >&2; exit 1
fi

read -r -p "${IMAGE}:${TAG} 를 제출합니다(오늘 제출 1회 사용). 계속할까요? [y/N] " ans
[[ "$ans" == [yY] ]] || { echo "취소했습니다."; exit 1; }

# 1) Actions에서 main HEAD를 빌드해 ${IMAGE}:latest로 push합니다(제출 아님).
head_sha="$(git rev-parse HEAD)"
since="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
gh workflow run build-image.yml --repo "$REPO" --ref main
run_id=""
for _ in $(seq 1 30); do
  run_id="$(gh run list --repo "$REPO" --workflow build-image.yml --event workflow_dispatch --limit 5 \
    --json databaseId,headSha,createdAt \
    --jq "[.[] | select(.headSha == \"$head_sha\" and .createdAt >= \"$since\")][0].databaseId // empty")"
  [[ -n "$run_id" ]] && break
  sleep 2
done
[[ -n "$run_id" ]] || { echo "Build image 실행을 찾지 못했습니다." >&2; exit 1; }
gh run watch "$run_id" --repo "$REPO" --exit-status

# 2) latest가 방금 빌드한 commit인지 확인한 뒤 새 tag를 붙여 push합니다. 이 push가 제출입니다.
# ghcr 연결이 가끔 끊겨(connection reset) 몇 번 다시 시도합니다.
retry() { for i in 1 2 3; do "$@" && return 0; echo "재시도 $i..." >&2; sleep 5; done; return 1; }
built_sha="$(retry docker buildx imagetools inspect "${IMAGE}:latest" \
  --format '{{ index .Image.Config.Labels "org.opencontainers.image.revision" }}')"
if [[ "$built_sha" != "$head_sha" ]]; then
  echo "${IMAGE}:latest 가 ${head_sha} 빌드가 아닙니다(${built_sha})." >&2; exit 1
fi
retry docker buildx imagetools create -t "${IMAGE}:${TAG}" "${IMAGE}:latest"

echo "release 생성을 기다립니다(보통 1분 안)..."
for _ in $(seq 1 30); do
  if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
    gh release view "$TAG" --repo "$REPO"
    exit 0
  fi
  sleep 10
done
echo "5분 안에 release가 생기지 않았습니다. Actions 탭의 'AI System Challenge submission' 실행 로그를 확인하세요." >&2
exit 1
