# Baseline: 대회 예제(AISystemChallenge/2627 submissions/team_vllm) 기반 vLLM 서빙 이미지
# 모델은 이미지에 넣지 않습니다. 평가 시스템이 /model 에 읽기 전용으로 마운트합니다.
FROM vllm/vllm-openai:v0.34.0@sha256:20fdb089454afbb324efa4110a2c025ff7b27cc1a086e07aa580b18df8ad1ce1
COPY --link --chmod=755 entrypoint.sh /opt/submission/entrypoint.sh
ENTRYPOINT ["/opt/submission/entrypoint.sh"]
