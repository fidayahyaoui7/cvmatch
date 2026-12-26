"""Orchestration : CV + offre -> analyse stockee (avec cache) -> conseils."""
import hashlib
import json

from sqlalchemy.orm import Session

from app import config
from app.db import CV, Analysis, JobOffer
from app.services import advice_service, llm_service, match_service
from app.services.privacy import anonymize
from app.services.skills_service import order_by_position


class AnalysisError(Exception):
    def __init__(self, status, message):
        self.status, self.message = status, message


def offer_hash(text):
    return hashlib.sha256(" ".join(text.lower().split()).encode()).hexdigest()


def get_or_create_offer(db: Session, user_id, text, title="", source_url=None):
    h = offer_hash(text)
    offer = db.query(JobOffer).filter_by(user_id=user_id, text_hash=h).first()
    if offer is None:
        title = title or next((l.strip() for l in text.splitlines() if l.strip()), "Offre")
        offer = JobOffer(user_id=user_id, text=anonymize(text)[:config.MAX_OFFER_CHARS],
                         title=title[:200], text_hash=h, source_url=source_url)
        db.add(offer)
        db.flush()
    return offer


def run_match(db: Session, user_id, cv: CV, offer_text, title="", source_url=None):
    """Retourne (Analysis, resultat dict). Reutilise l'analyse si deja faite (cache)."""
    offer = get_or_create_offer(db, user_id, offer_text, title, source_url)
    cached = db.query(Analysis).filter_by(cv_id=cv.id, offer_id=offer.id).first()
    if cached:
        return cached, json.loads(cached.result_json)
    extracted = llm_service.extract_detailed(offer_text[:config.MAX_OFFER_CHARS])
    names = [s["name"] for s in extracted["skills"]]
    if not names:
        db.rollback()
        raise AnalysisError(422, "Aucune compétence technique reconnue dans cette offre. "
                                 "Collez le texte complet de l'offre.")
    required = order_by_position(offer_text, names)
    result = match_service.compute_match([s.name for s in cv.skills], required)
    result["degraded"] = extracted["degraded"]
    analysis = Analysis(user_id=user_id, cv_id=cv.id, offer_id=offer.id, score=result["score"],
                        result_json=json.dumps(result), degraded=extracted["degraded"])
    db.add(analysis)
    db.commit()
    result["analysis_id"] = analysis.id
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
