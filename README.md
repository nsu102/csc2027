# csc2027

Samsung AI System Challenge 26/27 제출 저장소. 대회 안내: <https://aisystemchallenge.github.io/>

## 서버 규약 (평가 환경)

- `0.0.0.0:${PORT}`에 `GET /v1/models`, `POST /v1/completions` (`stream=true` SSE 필수)
- 환경변수: `MODEL_PATH=/model`, `SERVED_MODEL_NAME=submission`, `PORT=8000`
- A100 40GB 1장, **GPU 메모리 24GiB 상한**(weight 포함), 모델 Qwen3.5-9B BF16이 `/model`에 읽기 전용 마운트
- 인터넷 차단, `--cap-drop ALL`, 시작 후 15분 안에 `/v1/models`와 1토큰 생성이 성공해야 준비 완료
- 순위: 오류 0건 + 정확도(ROUGE-Lsum, Baseline 대비 평균 95%·개별 60%) + SLO(TTFT·TPOT) 충족 팀 중 QPS 순

## 제출

```bash
# 최초 1회: write:packages 권한으로 ghcr.io 로그인
gh auth refresh -h github.com -s write:packages
gh auth token | docker login ghcr.io -u nsu102 --password-stdin

# main에 push된 상태에서
scripts/submit.sh v1.0.0
```

- `submit.sh`는 GitHub Actions(`Build image`)로 main HEAD를 빌드해 `latest`로 push한 뒤(제출 아님), 그 이미지에 새 tag를 붙여 push합니다.
- 새 tag push가 곧 제출 1회입니다. **팀당 하루 1회**(00:00 KST 초기화), 평가 중 오류도 횟수에 포함됩니다.
- `latest`, `aisc-registration`은 제출되지 않고, 같은 tag를 다시 push해도 재제출되지 않습니다.
- 1차 제출 마감: 2027-01-02 23:59:59 KST
- 제출 절차 상세: <https://github.com/AISystemChallenge/submission-guide>

## 로컬 측정

GPU 서버에서 이미지를 띄우고 대회 클라이언트(<https://github.com/AISystemChallenge/2627>)로 측정합니다.

```bash
docker run --rm --gpus '"device=0"' --cap-drop ALL -p 8000:8000 \
  -v /path/to/Qwen3.5-9B:/model:ro ghcr.io/nsu102/csc-server:<tag>

python client/bench.py --base-url http://127.0.0.1:8000 --tokenizer /path/to/Qwen3.5-9B --out results/<run>
```
