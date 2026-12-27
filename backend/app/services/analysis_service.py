"""Orchestration : CV + offre -> analyse stockee (avec cache) -> conseils."""
import hashlib
import json

from sqlalchemy.orm import Session

from app import config
from app.db import CV, Analysis, JobOffer
from app.services import advice_service, llm_service, match_service
from app.services.privacy import anonymize
from app.services.skills_service import bonus_skills, order_by_position

ENGINE = 2          # a augmenter quand la formule change : les anciens caches sont alors ignores


class AnalysisError(Exception):
    def __init__(self, status, message):
        self.status, self.message = status, message


def offer_hash(text):
    return hashlib.sha256(" ".join(text.lower().split()).encode()).hexdigest()


def fingerprint(cv: CV):
    return hashlib.sha256("|".join(sorted(s.name for s in cv.skills)).encode()).hexdigest()[:16]


def get_or_create_offer(db: Session, user_id, text, title="", source_url=None):
    h = offer_hash(text)
    offer = db.query(JobOffer).filter_by(user_id=user_id, text_hash=h).first()
    if offer is None:
        title = " ".join(title.split()) or next(
            (l.strip() for l in text.splitlines() if l.strip()), "Offre")
        offer = JobOffer(user_id=user_id, text=anonymize(text)[:config.MAX_OFFER_CHARS],
                         title=anonymize(title)[:200], text_hash=h, source_url=source_url)
        db.add(offer)
        db.flush()
    return offer


def run_match(db: Session, user_id, cv: CV, offer_text, title="", source_url=None):
    """Retourne (Analysis, resultat dict). Reutilise l'analyse si rien n'a change (cache).

    Competences du CV modifiees => nouvelle ligne : l'ancienne reste dans l'historique.
    Analyse faite en mode degrade => recalculee des que le LLM est configure."""
    offer = get_or_create_offer(db, user_id, offer_text, title, source_url)
    fp = fingerprint(cv)
    previous = (db.query(Analysis).filter_by(cv_id=cv.id, offer_id=offer.id)
                .order_by(Analysis.created_at.desc()).all())
    same = None
    for a in previous:
        cached = json.loads(a.result_json)
        if cached.get("engine") == ENGINE and cached.get("cv_fp") == fp:
            if not (a.degraded and config.llm_key()):
                db.commit()
                return a, cached
            same = a
            break

    # Liberer la base AVANT l'appel au LLM (plusieurs secondes) : SQLite n'a qu'un seul verrou
    # d'ecriture, les autres requetes echoueraient avec "database is locked".
    db.commit()
    text = offer_text[:config.MAX_OFFER_CHARS]
    extracted = llm_service.extract_detailed(text)
    names = [s["name"] for s in extracted["skills"]]
    if not names:
        if not previous:
            db.delete(offer)                  # offre inexploitable : on ne la garde pas
            db.commit()
        raise AnalysisError(422, "Aucune compétence technique reconnue dans cette offre. "
                                 "Collez le texte complet de l'offre.")
    required = order_by_position(text, names)
    result = match_service.compute_match([s.name for s in cv.skills], required,
                                         bonus_skills(text, required))
    result.update(degraded=extracted["degraded"], engine=ENGINE, cv_fp=fp)
    analysis = same or Analysis(user_id=user_id, cv_id=cv.id, offer_id=offer.id)
    analysis.score, analysis.degraded = result["score"], extracted["degraded"]
    analysis.result_json, analysis.advice_json = json.dumps(result), None
    db.add(analysis)
    db.commit()
    return analysis, result


def run_advice(db: Session, analysis: Analysis, cv: CV):
    if analysis.advice_json:
        return json.loads(analysis.advice_json)
    result = json.loads(analysis.result_json)
    advice = advice_service.generate_advice(
        cv.text, analysis.offer.text, [g["name"] for g in result["missing"]])
    if not advice["degraded"]:                    # on ne met pas en cache un repli
        analysis.advice_json = json.dumps(advice)
        db.commit()
    return advice
