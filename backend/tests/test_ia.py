import json
from types import SimpleNamespace

import pytest

from app.services import llm_service
from app.services.match_service import compute_match
from app.services.privacy import anonymize
from app.services.skills_service import (bonus_skills, extract_by_dictionary, extract_with_evidence,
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
    _fake_llm(monkeypatch, json.dumps({"skills": [{"name": "Snowflake"}]}))
    assert "snowflake" in llm_service.extract_skills("Un entrepot Snowflake\nen production")


def test_reponse_llm_mal_formee_ne_plante_pas(monkeypatch):
    _fake_llm(monkeypatch, "pas du json")
    r = llm_service.extract_detailed("Projet Python")
    assert r["degraded"] and [s["name"] for s in r["skills"]] == ["python"]


def test_sans_cle_mode_degrade():
    r = llm_service.extract_detailed("Projet Python")
    assert r["degraded"] is True


# ---------- regressions de fiabilite ----------
@pytest.mark.parametrize("text,expected", [
    ("Stage en vue de l'obtention du diplome, point de vue client", []),
    ("Framework Vue et JavaScript", ["javascript", "vue"]),
    ("Node.js", ["node.js"]),
    ("We want you to excel in teamwork", []),
])
def test_pas_de_faux_positifs(text, expected):
    assert extract_by_dictionary(text) == expected


def test_bases_de_donnees_n_est_pas_un_niveau():
    r = extract_with_evidence("Bases de donnees : PostgreSQL, MySQL")
    assert {s["level"] for s in r} == {"confirmé"}


def test_niveau_propre_a_chaque_competence():
    by = {s["name"]: s["level"] for s in extract_with_evidence("Expert Python, notions de Docker\nNotions : Git, Linux")}
    assert by == {"python": "expert", "docker": "junior", "git": "junior", "linux": "junior"}


def test_competence_deduite():
    r = compute_match(["postgresql", "spring boot"], ["sql", "java"])
    assert r["score"] == 100 and r["via"] == {"sql": "postgresql", "java": "spring boot"}


def test_competence_proche_partielle_et_expliquee():
    r = compute_match(["mysql"], ["postgresql"])
    assert r["score"] == 40 and r["missing"][0]["best_cv_match"] == "mysql"


def test_mots_qui_se_ressemblent_ne_comptent_pas():
    assert compute_match(["java"], ["javascript"])["score"] == 0
    assert compute_match(["sql"], ["nosql"])["score"] == 0


def test_bonus_de_l_offre():
    offer = "Competences requises : React, PostgreSQL.\nUn plus : Kubernetes, AWS.\n\nAtouts :\n- Figma\n\nGit obligatoire, Jira apprécié"
    found = extract_by_dictionary(offer)
    assert bonus_skills(offer, found) == {"kubernetes", "aws", "figma", "jira"}


def test_bonus_pese_moins():
    sans_bonus = compute_match(["python"], ["python", "aws"], bonus={"aws"})
    assert sans_bonus["score"] > compute_match(["python"], ["python", "aws"])["score"]
    assert sans_bonus["missing"][0]["bonus"] is True


def test_telephones_anonymises():
    out = anonymize("+33 6 12 34 56 78 / 06.12.34.56.78 / 22 333 444 / periode 2019-2023")
    assert out == "[TEL] / [TEL] / [TEL] / periode 2019-2023"
