import json
from types import SimpleNamespace

from app.services import llm_service
from app.services.match_service import compute_match
from app.services.privacy import anonymize
from app.services.skills_service import (extract_by_dictionary, extract_with_evidence,
                                         order_by_position)


def test_dictionnaire():
    assert extract_by_dictionary("Python, SQL et Docker") == ["python", "sql", "docker"]


def test_mot_entier():
    assert extract_by_dictionary("un fichier json") == []


def test_preuve_et_niveau():
    r = extract_with_evidence("Notions de Docker.\nExpert Python en production")
    by = {s["name"]: s for s in r}
    assert by["docker"]["level"] == "junior" and "Notions" in by["docker"]["evidence"]
    assert by["python"]["level"] == "expert"


def test_ordre_offre():
    assert order_by_position("Spark d'abord, puis Python", ["python", "spark"]) == ["spark", "python"]


def test_anonymisation():
    assert anonymize("test@mail.com +216 12 345 678") == "[EMAIL] [TEL]"
    assert "linkedin" not in anonymize("voir linkedin.com/in/jean-dupont")


def test_score():
    assert compute_match(["python"], ["python"])["score"] == 100
    r = compute_match([], ["spark"])
    assert r["missing"][0]["name"] == "spark" and r["score"] == 0


def test_score_borne_et_ponderation():
    r = compute_match(["python"], ["python", "spark", "aws"])
    assert 0 < r["score"] < 100
    assert r["matched"] == ["python"]
    assert [g["name"] for g in r["missing"]] == ["spark", "aws"]
    assert r["missing"][0]["importance"] > r["missing"][1]["importance"]


def _fake_llm(monkeypatch, content):
    message = SimpleNamespace(content=content)
    reply = SimpleNamespace(choices=[SimpleNamespace(message=message)])
    completions = SimpleNamespace(create=lambda **k: reply)
    client = SimpleNamespace(chat=SimpleNamespace(completions=completions))
    monkeypatch.setenv("GROQ_API_KEY", "test")
    monkeypatch.setattr(llm_service, "OpenAI", lambda **k: client)


def test_competence_inventee_rejetee(monkeypatch):
    _fake_llm(monkeypatch, json.dumps({"skills": [{"name": "kafka", "evidence": "expert Kafka"}]}))
    assert llm_service.extract_skills("Projet Python") == ["python"]


def test_competence_prouvee_acceptee(monkeypatch):
    _fake_llm(monkeypatch, json.dumps({"skills": [{"name": "Apache Kafka", "evidence": "projet Kafka"}]}))
    assert "apache kafka" in llm_service.extract_skills("Un projet Kafka ici")


def test_reponse_llm_mal_formee_ne_plante_pas(monkeypatch):
    _fake_llm(monkeypatch, "pas du json")
    r = llm_service.extract_detailed("Projet Python")
    assert r["degraded"] and [s["name"] for s in r["skills"]] == ["python"]


def test_sans_cle_mode_degrade():
    r = llm_service.extract_detailed("Projet Python")
    assert r["degraded"] is True
