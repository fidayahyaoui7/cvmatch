import json

import httpx
import pytest

from app.services import offer_service as o

JSONLD = """<html><head><script type="application/ld+json">%s</script></head><body>x</body></html>""" % json.dumps(
    {"@type": "JobPosting", "title": "Data Engineer",
     "description": "<p>Nous cherchons un profil <b>Python</b>, SQL et Spark pour notre equipe data.</p><ul><li>Airflow</li></ul>"})


def test_jsonld():
    title, text = o.parse_offer(JSONLD)
    assert title == "Data Engineer" and "Spark" in text and "- Airflow" in text


def test_page_html_simple():
    title, text = o.parse_offer("<html><title>Poste</title><body><nav>menu</nav><main>Python et SQL requis</main></body></html>")
    assert "menu" not in text and "Python" in text


@pytest.mark.parametrize("url", ["http://127.0.0.1/x", "http://localhost:8000", "http://169.254.169.254/",
                                 "ftp://example.com", "http://10.0.0.5/a", "javascript:alert(1)"])
def test_ssrf_bloque(url):
    with pytest.raises(o.OfferError):
        o.check_public_url(url)


def test_linkedin_normalise():
    u = "https://www.linkedin.com/jobs/collections/recommended/?currentJobId=4012345678"
    assert o.normalize_linkedin(u) == "https://www.linkedin.com/jobs/view/4012345678"
    assert o.normalize_linkedin("https://www.linkedin.com/jobs/view/data-engineer-at-x-3999999999/") \
        .endswith("/view/3999999999")


def test_fetch_ok(monkeypatch):
    monkeypatch.setattr(o, "check_public_url", lambda u: u)
    client = httpx.Client(transport=httpx.MockTransport(lambda r: httpx.Response(200, text=JSONLD)))
    r = o.fetch_offer("https://example.com/job", client=client)
    assert r["title"] == "Data Engineer" and "Python" in r["text"]


def test_fetch_linkedin_authwall(monkeypatch):
    monkeypatch.setattr(o, "check_public_url", lambda u: u)
    client = httpx.Client(transport=httpx.MockTransport(lambda r: httpx.Response(999)))
    with pytest.raises(o.OfferError, match="Copiez"):
        o.fetch_offer("https://www.linkedin.com/jobs/view/123456789", client=client)
