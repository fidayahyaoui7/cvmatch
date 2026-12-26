"""Extraction des competences : dictionnaire + LLM, avec preuve obligatoire."""
import json
import logging

from openai import OpenAI

from app import config
from app.services.privacy import anonymize
from app.services.skills_service import (TAXO, extract_with_evidence,
                                         guess_level)

log = logging.getLogger("cvmatch.llm")

PROMPT = """Extrais les compétences techniques du texte. Réponds en JSON :
{"skills":[{"name":"...","evidence":"phrase exacte du texte"}]}
N'invente rien."""


def make_client():
    """Client LLM (compatible OpenAI : Groq, OpenAI, Ollama...). None si pas de cle."""
    key = config.llm_key()
    if not key:
        return None
    return OpenAI(base_url=config.llm_url(), api_key=key, timeout=25, max_retries=1)


def canonical(name):
    name = name.lower().strip()
    for skill, aliases in TAXO.items():
        if name == skill or name in aliases:
            return skill
    return name


def extract_detailed(text):
    """Retourne {"skills": [{name, level, evidence}], "degraded": bool}.

    degraded=True quand le LLM n'a pas pu etre utilise : on garde alors le
    resultat du dictionnaire (mode degrade, signale a l'utilisateur)."""
    text = anonymize(text)
    found = {s["name"]: s for s in extract_with_evidence(text)}
    degraded = False
    client = make_client()
    if client is None:
        return {"skills": list(found.values()), "degraded": True}
    for attempt in (1, 2):                       # reprise automatique (reponse mal formee)
        try:
            answer = client.chat.completions.create(
                model=config.llm_model(),
                temperature=0,
                response_format={"type": "json_object"},
                messages=[{"role": "system", "content": PROMPT},
                          {"role": "user", "content": text[:12000]}],
            )
            items = json.loads(answer.choices[0].message.content)["skills"]
            low = text.lower()
            for s in items:
                name, proof = canonical(str(s["name"])), str(s.get("evidence", ""))
                # la preuve doit vraiment exister dans le texte
                if proof and proof.lower() in low and name not in found:
                    found[name] = {"name": name, "level": guess_level(proof),
                                   "evidence": proof[:200]}
            degraded = False
            break
        except Exception as e:
            degraded = True
            log.warning("LLM indisponible (essai %s) : %s", attempt, type(e).__name__)
    return {"skills": list(found.values()), "degraded": degraded}


def extract_skills(text):
    """Version simple : liste de noms de competences."""
    return [s["name"] for s in extract_detailed(text)["skills"]]
