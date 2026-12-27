"""API CVMatch (FastAPI). Les routes valident, delèguent aux services, et ne contiennent pas d'IA."""
import json
import logging
import os
import re
from collections import Counter
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, File, Header, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import Response
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app import config
from app.db import CV, Analysis, CVSkill, JobOffer, User, get_db, init_db
from app.schemas import (AdviceResponse, CvItem, HistoryDetail, HistoryItem, MatchRequest,
                         MatchResponse, OfferUrlRequest, OfferUrlResponse, Skill, SkillsUpdate,
                         MissingCount, StatsResponse, Trend, UploadResponse)
from app.services import analysis_service as svc
from app.services import llm_service, match_service, offer_service, pdf_service, report_service
from app.services.privacy import anonymize
from app.services.ratelimit import RateLimiter
from app.services.skills_service import TAXO

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
log = logging.getLogger("cvmatch")

general_limit = RateLimiter(int(os.environ.get("RATE_GENERAL", 120)))
heavy_limit = RateLimiter(int(os.environ.get("RATE_HEAVY", 20)))        # routes qui appellent le LLM / le reseau


@asynccontextmanager
async def lifespan(app):
    init_db()
    match_service.preload()          # charge le modele d'embeddings une seule fois
    yield


app = FastAPI(title="CVMatch API", version="1.0", lifespan=lifespan,
              dependencies=[Depends(general_limit)])
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

DEVICE_RE = re.compile(r"^[A-Za-z0-9-]{8,64}$")


def current_user(x_device_id: str = Header(default="anonymous-user"),
                 db: Session = Depends(get_db)) -> str:
    """Identifie l'utilisateur par l'identifiant (anonyme) de son telephone."""
    if not DEVICE_RE.match(x_device_id):
        raise HTTPException(400, "Identifiant d'appareil invalide")
    if db.get(User, x_device_id) is None:
        db.add(User(id=x_device_id))
        try:
            db.commit()
        except IntegrityError:          # cree au meme instant par une autre requete
            db.rollback()
    return x_device_id


def get_cv(db: Session, user: str, cv_id: str) -> CV:
    cv = db.get(CV, cv_id)
    if cv is None or cv.user_id != user:
        raise HTTPException(404, "CV introuvable")
    return cv


def to_skills(cv: CV):
    return [Skill(name=s.name, level=s.level, evidence=s.evidence) for s in cv.skills]


def iso(d):
    return d.isoformat(timespec="seconds")


@app.get("/health")
def health():
    return {"status": "ok", "llm": bool(config.llm_key()),
            "embeddings": match_service._get_model() is not None}


@app.post("/upload", response_model=UploadResponse, dependencies=[Depends(heavy_limit)])
def upload_cv(file: UploadFile = File(...), user: str = Depends(current_user),
              db: Session = Depends(get_db)):
    data = file.file.read(config.MAX_PDF_SIZE + 1)
    if len(data) > config.MAX_PDF_SIZE:
        raise HTTPException(413, "PDF trop volumineux (max 5 Mo)")
    if not pdf_service.is_pdf(data):
        raise HTTPException(400, "Le fichier doit être un PDF")
    text = pdf_service.extract_text(data)
    if len(text) < config.MIN_CV_CHARS:
        raise HTTPException(422, "PDF illisible : CV scanné ? (texte introuvable)")
    extracted = llm_service.extract_detailed(text)
    cv = CV(user_id=user, filename=(file.filename or "cv.pdf")[:255], text=anonymize(text),
            skills=[CVSkill(**s) for s in extracted["skills"]])
    db.add(cv)
    db.commit()
    return UploadResponse(cv_id=cv.id, skills=to_skills(cv), chars=len(text),
                          degraded=extracted["degraded"])


@app.get("/cv", response_model=list[CvItem])
def list_cvs(user: str = Depends(current_user), db: Session = Depends(get_db)):
    cvs = db.query(CV).filter_by(user_id=user).order_by(CV.created_at.desc()).all()
    return [CvItem(id=c.id, filename=c.filename, created_at=iso(c.created_at),
                   skills=to_skills(c)) for c in cvs]


@app.put("/cv/{cv_id}/skills", response_model=list[Skill])
def update_skills(cv_id: str, body: SkillsUpdate, user: str = Depends(current_user),
                  db: Session = Depends(get_db)):
    """US2 : l'utilisateur corrige/supprime/ajoute des competences detectees."""
    cv = get_cv(db, user, cv_id)
    old = {s.name: s for s in cv.skills}
    names = list(dict.fromkeys(llm_service.canonical(n) for n in body.skills if n.strip()))
    cv.skills = [CVSkill(name=n[:100], level=old[n].level if n in old else "confirmé",
                         evidence=old[n].evidence if n in old else None) for n in names]
    # L'historique est conserve : la prochaine analyse recalculera (empreinte des competences).
    db.commit()
    return to_skills(cv)


@app.delete("/cv/{cv_id}", status_code=204)
def delete_cv(cv_id: str, user: str = Depends(current_user), db: Session = Depends(get_db)):
    db.delete(get_cv(db, user, cv_id))
    db.commit()


@app.post("/offer/from-url", response_model=OfferUrlResponse, dependencies=[Depends(heavy_limit)])
def offer_from_url(req: OfferUrlRequest, user: str = Depends(current_user)):
    """Import d'une offre depuis un lien (LinkedIn, Indeed, site entreprise...)."""
    try:
        return offer_service.fetch_offer(req.url)
    except offer_service.OfferError as e:
        raise HTTPException(422, str(e))


def match_payload(analysis: Analysis, result: dict):
    return MatchResponse(**{**result, "analysis_id": analysis.id, "offer_title": analysis.offer.title})


@app.post("/match", response_model=MatchResponse, dependencies=[Depends(heavy_limit)])
def match(req: MatchRequest, user: str = Depends(current_user), db: Session = Depends(get_db)):
    cv = get_cv(db, user, req.cv_id)
    if not cv.skills:
        raise HTTPException(422, "Aucune compétence dans ce CV : ajoutez-en d'abord.")
    try:
        analysis, result = svc.run_match(db, user, cv, req.offer_text, req.offer_title)
    except svc.AnalysisError as e:
        raise HTTPException(e.status, e.message)
    return match_payload(analysis, result)


@app.post("/advice", response_model=AdviceResponse, dependencies=[Depends(heavy_limit)])
def advice(req: MatchRequest, user: str = Depends(current_user), db: Session = Depends(get_db)):
    cv = get_cv(db, user, req.cv_id)
    try:
        analysis, _ = svc.run_match(db, user, cv, req.offer_text, req.offer_title)
    except svc.AnalysisError as e:
        raise HTTPException(e.status, e.message)
    return svc.run_advice(db, analysis, cv)


def get_analysis(db, user, analysis_id) -> Analysis:
    a = db.get(Analysis, analysis_id)
    if a is None or a.user_id != user:
        raise HTTPException(404, "Analyse introuvable")
    return a


@app.get("/stats", response_model=StatsResponse)
def stats(user: str = Depends(current_user), db: Session = Depends(get_db)):
    """Tableau de bord : chaque offre compte une fois (sa derniere analyse)."""
    rows = db.query(Analysis).filter_by(user_id=user).order_by(Analysis.created_at.desc()).all()
    latest = {}
    for a in rows:
        latest.setdefault(a.offer_id, a)
    items = list(latest.values())                       # de la plus recente a la plus ancienne
    gaps = Counter(g["name"] for a in items for g in json.loads(a.result_json)["missing"])
    scores = [a.score for a in items]
    return StatsResponse(
        offers=len(items),
        average=round(sum(scores) / len(scores), 1) if scores else 0,
        best=max(scores, default=0),
        trend=[Trend(id=a.id, score=a.score, offer_title=a.offer.title, created_at=iso(a.created_at))
               for a in reversed(items[:10])],
        top_missing=[MissingCount(name=n, count=c) for n, c in gaps.most_common(5)])


@app.get("/history", response_model=list[HistoryItem])
def history(user: str = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(Analysis).filter_by(user_id=user).order_by(Analysis.created_at.desc()).limit(50)
    return [HistoryItem(id=a.id, created_at=iso(a.created_at), score=a.score,
                        offer_title=a.offer.title, cv_filename=a.cv.filename) for a in rows]


def detail(a: Analysis) -> HistoryDetail:
    result = json.loads(a.result_json)
    return HistoryDetail(id=a.id, created_at=iso(a.created_at), cv_filename=a.cv.filename,
                         offer_title=a.offer.title, match=match_payload(a, result),
                         advice=json.loads(a.advice_json) if a.advice_json else None)


@app.get("/history/{analysis_id}", response_model=HistoryDetail)
def history_detail(analysis_id: str, user: str = Depends(current_user), db: Session = Depends(get_db)):
    return detail(get_analysis(db, user, analysis_id))


@app.delete("/history/{analysis_id}", status_code=204)
def history_delete(analysis_id: str, user: str = Depends(current_user), db: Session = Depends(get_db)):
    db.delete(get_analysis(db, user, analysis_id))
    db.commit()


@app.get("/history/{analysis_id}/report.pdf")
def report(analysis_id: str, user: str = Depends(current_user), db: Session = Depends(get_db)):
    a = get_analysis(db, user, analysis_id)
    d = detail(a)
    pdf = report_service.build_report(d.offer_title, d.cv_filename, d.match.model_dump(),
                                      d.advice.model_dump() if d.advice else None)
    return Response(pdf, media_type="application/pdf",
                    headers={"Content-Disposition": 'attachment; filename="rapport-cvmatch.pdf"'})


@app.delete("/me", status_code=204)
def delete_me(user: str = Depends(current_user), db: Session = Depends(get_db)):
    """US9 : supprime l'utilisateur et toutes ses donnees (CV, offres, analyses)."""
    for model in (Analysis, JobOffer):
        for row in db.query(model).filter_by(user_id=user).all():
            db.delete(row)
    for cv in db.query(CV).filter_by(user_id=user).all():
        db.delete(cv)
    db.query(User).filter_by(id=user).delete()
    db.commit()


@app.get("/skills")
def known_skills():
    """Liste des competences connues (aide a la saisie cote mobile)."""
    return sorted(TAXO)
