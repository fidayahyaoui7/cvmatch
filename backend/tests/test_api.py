import io

import pytest
from fastapi.testclient import TestClient
from reportlab.pdfgen import canvas

from app.main import app
from app.services import offer_service

H = {"X-Device-Id": "device-test-0001"}
OFFRE = "Data Engineer : Python, SQL, Spark, Airflow, Docker. Equipe data a Tunis, CDI."


def make_pdf(lines):
    buf = io.BytesIO()
    c = canvas.Canvas(buf)
    y = 800
    for line in lines:
        c.drawString(50, y, line)
        y -= 20
    c.save()
    return buf.getvalue()


CV_PDF = make_pdf(["Etudiante ingenieure en informatique a l'ENSI.",
                   "Projets en Python et SQL, pipeline de donnees.",
                   "Deploiement avec Docker et suivi Git sur GitHub.",
                   "Contact : test@mail.com +216 12 345 678"])


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as c:
        yield c


@pytest.fixture()
def cv_id(client):
    r = client.post("/upload", files={"file": ("cv.pdf", CV_PDF, "application/pdf")}, headers=H)
    assert r.status_code == 200, r.text
    return r.json()["cv_id"]


def test_health(client):
    assert client.get("/health").json()["status"] == "ok"


def test_rejette_non_pdf(client):
    r = client.post("/upload", files={"file": ("cv.txt", b"hello", "text/plain")}, headers=H)
    assert r.status_code == 400


def test_rejette_faux_pdf(client):
    r = client.post("/upload", files={"file": ("cv.pdf", b"pas un pdf" * 10, "application/pdf")}, headers=H)
    assert r.status_code == 400


def test_rejette_trop_gros(client):
    big = b"%PDF-" + b"0" * (5 * 1024 * 1024 + 10)
    r = client.post("/upload", files={"file": ("cv.pdf", big, "application/pdf")}, headers=H)
    assert r.status_code == 413


def test_pdf_scanne_illisible(client):
    r = client.post("/upload", files={"file": ("cv.pdf", make_pdf([]), "application/pdf")}, headers=H)
    assert r.status_code == 422


def test_upload(client, cv_id):
    r = client.get("/cv", headers=H).json()
    names = [s["name"] for s in r[0]["skills"]]
    assert {"python", "sql", "docker", "git"} <= set(names)


def test_texte_stocke_anonymise(client, cv_id):
    from app.db import CV, SessionLocal
    with SessionLocal() as db:
        text = db.get(CV, cv_id).text
    assert "test@mail.com" not in text and "[EMAIL]" in text


def test_match_et_cache(client, cv_id):
    r = client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H)
    assert r.status_code == 200, r.text
    d = r.json()
    assert 0 < d["score"] < 100
    assert set(d["matched"]) >= {"python", "sql", "docker"}
    assert {g["name"] for g in d["missing"]} == {"spark", "airflow"}
    assert d["degraded"] is True            # pas de cle LLM dans les tests
    again = client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H).json()
    assert again["analysis_id"] == d["analysis_id"]


def test_match_offre_trop_courte(client, cv_id):
    assert client.post("/match", json={"cv_id": cv_id, "offer_text": "court"}, headers=H).status_code == 422


def test_match_offre_sans_competence(client, cv_id):
    r = client.post("/match", json={"cv_id": cv_id, "offer_text": "Nous cherchons quelqu'un de motive et sympathique pour notre equipe."}, headers=H)
    assert r.status_code == 422


def test_cv_inconnu_et_isolation_utilisateurs(client, cv_id):
    assert client.post("/match", json={"cv_id": "nope", "offer_text": OFFRE}, headers=H).status_code == 404
    other = {"X-Device-Id": "autre-appareil-02"}
    assert client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=other).status_code == 404


def test_advice_mode_degrade(client, cv_id):
    r = client.post("/advice", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H)
    assert r.status_code == 200
    d = r.json()
    assert d["degraded"] is True and {"title", "action", "example", "priority"} <= set(d["advice"][0])


def test_modifier_competences(client, cv_id):
    client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H)
    r = client.put(f"/cv/{cv_id}/skills", json={"skills": ["python", "Spark", "pyspark"]}, headers=H)
    assert [s["name"] for s in r.json()] == ["python", "spark"]
    d = client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H).json()
    assert "spark" in d["matched"]          # ancien score invalide, recalcule


def test_historique_et_rapport_pdf(client, cv_id):
    a = client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H).json()["analysis_id"]
    assert any(i["id"] == a for i in client.get("/history", headers=H).json())
    assert client.get(f"/history/{a}", headers=H).json()["match"]["score"] > 0
    pdf = client.get(f"/history/{a}/report.pdf", headers=H)
    assert pdf.status_code == 200 and pdf.content.startswith(b"%PDF")
    assert client.delete(f"/history/{a}", headers=H).status_code == 204
    assert client.get(f"/history/{a}", headers=H).status_code == 404


def test_offre_depuis_lien(client, monkeypatch):
    monkeypatch.setattr(offer_service, "fetch_offer",
                        lambda url: {"title": "Poste", "text": OFFRE, "source": url})
    r = client.post("/offer/from-url", json={"url": "https://example.com/job"}, headers=H)
    assert r.status_code == 200 and r.json()["text"] == OFFRE


def test_offre_lien_prive_refuse(client):
    r = client.post("/offer/from-url", json={"url": "http://127.0.0.1:8000/health"}, headers=H)
    assert r.status_code == 422


def test_suppression_compte(client, cv_id):
    client.post("/match", json={"cv_id": cv_id, "offer_text": OFFRE}, headers=H)
    assert client.delete("/me", headers=H).status_code == 204
    assert client.get("/cv", headers=H).json() == []
    assert client.get("/history", headers=H).json() == []


def test_limitation_debit(client):
    from app.main import heavy_limit
    saved = heavy_limit.max
    heavy_limit.max = 0
    try:
        r = client.post("/offer/from-url", json={"url": "https://example.com"}, headers=H)
        assert r.status_code == 429
    finally:
        heavy_limit.max = saved


def test_modifier_competences_garde_l_historique(client, cv_id):
    h = {"cv_id": cv_id, "offer_text": OFFRE, "offer_title": "Data Engineer chez X"}
    first = client.post("/match", json=h, headers=H).json()
    assert first["offer_title"]
    client.put(f"/cv/{cv_id}/skills", json={"skills": ["python", "sql", "spark"]}, headers=H)
    second = client.post("/match", json=h, headers=H).json()
    assert second["analysis_id"] != first["analysis_id"]
    assert client.get(f"/history/{first['analysis_id']}", headers=H).status_code == 200


def test_statistiques(client, cv_id):
    who = {"X-Device-Id": "device-stats-001"}
    assert client.get("/stats", headers=who).json()["offers"] == 0
    cv = client.post("/upload", files={"file": ("cv.pdf", CV_PDF, "application/pdf")}, headers=who).json()["cv_id"]
    for offre in (OFFRE, "Poste backend : Python, Spark, Kubernetes. CDI a Tunis, equipe produit."):
        assert client.post("/match", json={"cv_id": cv, "offer_text": offre}, headers=who).status_code == 200
    d = client.get("/stats", headers=who).json()
    assert d["offers"] == 2 and len(d["trend"]) == 2 and d["best"] >= d["average"] > 0
    assert d["top_missing"][0] == {"name": "spark", "count": 2}


def test_base_non_verrouillee_pendant_l_appel_llm(client, cv_id, monkeypatch):
    from app.db import SessionLocal, User
    from app.services import llm_service

    def llm_lent(text):
        with SessionLocal() as other:          # une autre requete doit pouvoir ecrire
            other.add(User(id="pendant-llm-0001"))
            other.commit()
        return {"skills": [{"name": "python"}], "degraded": False}

    monkeypatch.setattr(llm_service, "extract_detailed", llm_lent)
    offre = "Offre inedite : developpeur Python pour une equipe produit a Sfax."
    assert client.post("/match", json={"cv_id": cv_id, "offer_text": offre}, headers=H).status_code == 200
