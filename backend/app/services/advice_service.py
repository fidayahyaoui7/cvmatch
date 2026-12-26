"""F6 : recommandations par le LLM, a partir de faits (CV + offre + manques)."""
import json
import logging

from app import config
from app.services.llm_service import make_client
from app.services.privacy import anonymize

log = logging.getLogger("cvmatch.advice")

SYSTEM = """Tu es un coach carrière. Réponds en français.
Propose 3 à 5 recommandations CONCRÈTES pour CETTE offre.
Règles : mieux présenter UNIQUEMENT ce qui figure déjà dans le CV ; pour les compétences
manquantes, propose de se former et de réaliser un petit projet.
Interdit : suggérer d'écrire dans le CV une compétence, un projet, un chiffre ou une
certification que la personne n'a pas encore. Le champ "example" est soit une phrase
reformulant un élément RÉEL du CV, soit une idée de projet à réaliser (jamais une fausse expérience).
Réponds en JSON : {"advice":[{"title":"...","action":"...","example":"...","priority":"haute|moyenne|basse"}]}"""


def _fallback(missing):
    return [{"title": f"Apprendre {m}", "action": f"Suivre un cours court sur {m}.",
             "example": f"Projet personnel à réaliser avec {m}.", "priority": "moyenne"}
            for m in missing[:5]] or [{"title": "Profil déjà très proche",
                                        "action": "Mettez en avant vos projets les plus récents.",
                                        "example": "", "priority": "basse"}]


def _clean(items):
    out = []
    for a in items[:6]:
        if not isinstance(a, dict) or not a.get("title") or not a.get("action"):
            continue
        prio = str(a.get("priority", "moyenne")).lower()
        out.append({"title": str(a["title"])[:120], "action": str(a["action"])[:500],
                    "example": str(a.get("example", ""))[:400],
                    "priority": prio if prio in ("haute", "moyenne", "basse") else "moyenne"})
    return out


def generate_advice(cv_text, offer_text, missing):
    """missing = liste de noms de competences. Retourne {"advice": [...], "degraded": bool}."""
    client = make_client()
    if client is None:
        return {"advice": _fallback(missing), "degraded": True}
    user = (f"CV :\n{anonymize(cv_text)[:6000]}\n\nOffre :\n{anonymize(offer_text)[:4000]}\n\n"
            f"Compétences manquantes (NON acquises) : {', '.join(missing) or 'aucune'}")
    for attempt in (1, 2):
        try:
            r = client.chat.completions.create(
                model=config.llm_model(), temperature=0.2,
                response_format={"type": "json_object"},
                messages=[{"role": "system", "content": SYSTEM},
                          {"role": "user", "content": user}])
            items = _clean(json.loads(r.choices[0].message.content)["advice"])
            if items:
                return {"advice": items, "degraded": False}
        except Exception as e:
            log.warning("LLM conseils indisponible (essai %s) : %s", attempt, type(e).__name__)
    return {"advice": _fallback(missing), "degraded": True}
