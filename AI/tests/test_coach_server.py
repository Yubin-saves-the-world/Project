import importlib.util
from pathlib import Path

PATH = Path(__file__).resolve().parents[1] / 'coach_server/coach_server_app.py'


def load():
    spec = importlib.util.spec_from_file_location('coach_server_app', PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def test_reply_has_no_emoji(monkeypatch):
    server = load()
    monkeypatch.setattr(server, 'call_ollama', lambda *a, **k: {'message': {'content': '기록에 없어. 😴'}})
    request = server.ChatRequest(messages=[{'role': 'user', 'content': '오늘 뭐 했어?'}])
    assert server.chat(request)['reply'] == '기록에 없어.'
