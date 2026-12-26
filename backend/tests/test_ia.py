import json
from types import SimpleNamespace

from app.services import llm_service
from app.services.match_service import compute_match
from app.services.privacy import anonymize
from app.services.skills_service import extract_by_dictionary


def test_dictionnaire():
    assert extract_by_dictionary("Python, SQL et Docker") == ["python", "sql", "docker"]


def test_mot_entier():
    assert extract_by_dictionary("un fichier json") == []


def test_anonymisation():
    assert anonymize("test@mail.com +216 12 345 678") == "[EMAIL] [TEL]"


def test_score():
    assert compute_match(["python"], ["python"])["score"] == 100
    assert compute_match([], ["spark"])["missing"] == ["spark"]


def test_competence_inventee_rejetee(monkeypatch):
    content = json.dumps({"skills": [{"name": "kafka", "evidence": "expert Kafka"}]})
    message = SimpleNamespace(content=content)
    reply = SimpleNamespace(choices=[SimpleNamespace(message=message)])
    completions = SimpleNamespace(create=lambda **k: reply)
    client = SimpleNamespace(chat=SimpleNamespace(completions=completions))
    monkeypatch.setenv("GROQ_API_KEY", "test")
    monkeypatch.setattr(llm_service, "OpenAI", lambda **k: client)
    assert llm_service.extract_skills("Projet Python") == ["python"]