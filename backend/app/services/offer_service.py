"""Import d'une offre depuis un lien (LinkedIn, Indeed, site d'entreprise...)."""
import ipaddress
import json
import logging
import re
import socket
from urllib.parse import parse_qs, urlparse

import httpx
from bs4 import BeautifulSoup

from app import config

log = logging.getLogger("cvmatch.offer")
MAX_BYTES = 2 * 1024 * 1024
HEADERS = {"User-Agent": "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36",
           "Accept-Language": "fr,en;q=0.8"}


class OfferError(Exception):
    """Erreur affichable a l'utilisateur."""


def check_public_url(url):
    """Protection SSRF : http(s) uniquement, jamais d'adresse privee / locale."""
    p = urlparse(url)
    if p.scheme not in ("http", "https") or not p.hostname:
        raise OfferError("Lien invalide : il doit commencer par http:// ou https://")
    try:
        infos = socket.getaddrinfo(p.hostname, p.port or 443)
    except socket.gaierror:
        raise OfferError("Site introuvable : vérifiez le lien.")
    for info in infos:
        ip = ipaddress.ip_address(info[4][0])
        if not ip.is_global:
            raise OfferError("Ce lien n'est pas autorisé.")
    return url


def normalize_linkedin(url):
    """linkedin.com/jobs/collections/...?currentJobId=123 -> /jobs/view/123."""
    p = urlparse(url)
    if "linkedin.com" in (p.hostname or "") and "/jobs/" in p.path:
        job = parse_qs(p.query).get("currentJobId", [None])[0]
        if not job:
            m = re.search(r"-(\d{6,})/?$", p.path.rstrip("/")) or re.search(r"/view/(\d+)", p.path)
            job = m.group(1) if m else None
        if job:
            return f"https://www.linkedin.com/jobs/view/{job}"
    return url


def _html_to_text(html):
    soup = BeautifulSoup(html, "html.parser")
    for br in soup.find_all("br"):
        br.replace_with("\n")
    for li in soup.find_all("li"):
        li.insert_before("\n- ")
    return re.sub(r"\n{3,}", "\n\n", re.sub(r"[ \t]+", " ", soup.get_text())).strip()


def parse_offer(html):
    """Retourne (titre, texte). Priorite au JSON-LD JobPosting (schema.org)."""
    soup = BeautifulSoup(html, "html.parser")
    for tag in soup.find_all("script", type="application/ld+json"):
        try:
            data = json.loads(tag.string or "")
        except Exception:
            continue
        for item in (data if isinstance(data, list) else [data]):
            if isinstance(item, dict) and item.get("@type") == "JobPosting":
                title = str(item.get("title", ""))
                text = _html_to_text(str(item.get("description", "")))
                return title, f"{title}\n\n{text}".strip()
    for t in soup(["script", "style", "nav", "footer", "header", "noscript", "form"]):
        t.decompose()
    root = soup.find("main") or soup.find("article") or soup.body or soup
    title = (soup.title.string or "").strip() if soup.title and soup.title.string else ""
    text = re.sub(r"\n{3,}", "\n\n", re.sub(r"[ \t]+", " ", root.get_text("\n"))).strip()
    return title, text


def fetch_offer(url, client=None):
    """Telecharge et nettoie une offre. Leve OfferError avec un message clair."""
    url = normalize_linkedin(url.strip())
    own = client is None
    client = client or httpx.Client(timeout=10, headers=HEADERS, follow_redirects=False)
    try:
        current = url
        for _ in range(4):                               # redirections suivies a la main
            check_public_url(current)
            try:
                r = client.get(current)
            except httpx.HTTPError:
                raise OfferError("Impossible d'ouvrir ce lien (réseau ou site bloqué).")
            if r.is_redirect and r.headers.get("location"):
                current = str(httpx.URL(current).join(r.headers["location"]))
                if re.search(r"authwall|/login|/uas/", current):
                    raise OfferError("Ce site demande une connexion. Copiez le texte de l'offre et collez-le.")
                continue
            break
        else:
            raise OfferError("Trop de redirections.")
        if r.status_code in (401, 403, 999) or re.search(r"authwall|/login", str(r.url)):
            raise OfferError("Ce site refuse l'accès automatique (LinkedIn demande souvent une "
                             "connexion). Copiez le texte de l'offre et collez-le.")
        if r.status_code >= 400:
            raise OfferError(f"Le site a répondu avec une erreur ({r.status_code}).")
        if len(r.content) > MAX_BYTES:
            raise OfferError("Page trop volumineuse.")
        title, text = parse_offer(r.text)
    finally:
        if own:
            client.close()
    if len(text) < 80:
        raise OfferError("Aucune offre lisible sur cette page. Copiez-collez le texte.")
    return {"title": (title or text.splitlines()[0])[:200],
            "text": text[:config.MAX_OFFER_CHARS], "source": url}
