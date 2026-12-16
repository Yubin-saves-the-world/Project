"""Check local Qwen3 availability before starting the coach demo."""
import argparse
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from coach import ChatRequest, CoachFailure, LocalCoach


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--smoke', action='store_true', help='실제 짧은 한국어 답변 한 건 확인')
    args = parser.parse_args()
    client = LocalCoach()
    health = client.health()
    print(json.dumps(health, ensure_ascii=False, indent=2), flush=True)
    if health['status'] == 'model_missing':
        raise SystemExit(f"로컬 모델이 없습니다. ollama pull {health['model']} 실행 후 다시 시도하세요.")
    if health['status'] != 'ready':
        raise SystemExit('Ollama 앱 또는 ollama serve를 실행한 뒤 ollama list로 연결을 확인하세요.')
    if args.smoke:
        try:
            result = client.chat(ChatRequest(messages=[
                {'role': 'user', 'content': '운동 습관을 꾸준히 유지하는 팁을 짧게 알려주세요.'},
            ]))
        except CoachFailure as exc:
            raise SystemExit(f'{exc.code}: {exc.message}') from exc
        print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
