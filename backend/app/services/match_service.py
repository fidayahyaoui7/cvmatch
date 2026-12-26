"""Score de correspondance : similarite semantique (embeddings) ponderee par l'importance."""
import difflib
import logging

from app import config
from app.services.skills_service import CATEGORY_OF

log = logging.getLogger("cvmatch.match")

LOW, HIGH, MATCHED = 0.40, 0.75, 0.60   # seuils de couverture (a calibrer)

_model = None
_tried = False
_cache = {}


def _get_model():
    """Charge le modele une seule fois. None => repli lexical (jamais de plantage)."""
    global _model, _tried
    if not config.embeddings_enabled():
        return None
    if not _tried:
        _tried = True
        try:
            from sentence_transformers import SentenceTransformer
            _model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
        except Exception as e:
            log.warning("Embeddings indisponibles, repli lexical : %s", type(e).__name__)
    return _model


def preload():
    """Appele au demarrage de l'API pour ne pas payer le chargement a la 1re requete."""
    _get_model()


def _embed(model, words):
    missing = [w for w in words if w not in _cache]
    if missing:
        for w, v in zip(missing, model.encode(missing, normalize_embeddings=True)):
            _cache[w] = v
    return [_cache[w] for w in words]


def _similarities(required, cv_skills):
    """matrice [competence requise][competence du CV] de similarites 0..1."""
    model = _get_model()
    if model is not None:
        try:
            req, cv = _embed(model, required), _embed(model, cv_skills)
            return [[max(0.0, float(sum(a * b for a, b in zip(r, c)))) for c in cv] for r in req]
        except Exception as e:
            log.warning("Echec embeddings, repli lexical : %s", type(e).__name__)
    return [[1.0 if r == c else difflib.SequenceMatcher(None, r, c).ratio() * 0.6
             for c in cv_skills] for r in required]


def _names(skills):
    return [s["name"] if isinstance(s, dict) else getattr(s, "name", s) for s in skills]


def importance_of(rank, n):
    """1.0 pour la 1re competence de l'offre, 0.3 pour la derniere."""
    return 1.0 if n <= 1 else round(1.0 - 0.7 * rank / (n - 1), 2)


def compute_match(cv_skills, offer_skills):
    """offer_skills doit etre ordonne par importance (place dans l'offre)."""
    cv, required = _names(cv_skills), list(dict.fromkeys(offer_skills))
    n = len(required)
    sims = _similarities(required, cv) if (cv and required) else [[] for _ in required]
    matched, missing, cat_w, cat_got = [], [], {}, {}
    total_w = got = 0.0
    for i, skill in enumerate(required):
        w = importance_of(i, n)
        row = sims[i]
        best = max(range(len(row)), key=row.__getitem__) if row else None
        sim = row[best] if best is not None else 0.0
        exact = skill in cv
        sim = 1.0 if exact else sim
        cover = 1.0 if exact else min(1.0, max(0.0, (sim - LOW) / (HIGH - LOW)))
        total_w += w
        got += w * cover
        cat = CATEGORY_OF.get(skill, "autres")
        cat_w[cat] = cat_w.get(cat, 0) + w
        cat_got[cat] = cat_got.get(cat, 0) + w * cover
        if sim >= MATCHED:
            matched.append(skill)
        else:
            missing.append({"name": skill, "importance": w, "similarity": round(sim, 2),
                            "best_cv_match": cv[best] if best is not None and sim > 0.2 else None})
    score = round(100 * got / total_w, 1) if total_w else 0.0
    breakdown = {c: round(100 * cat_got[c] / cat_w[c], 1) for c in cat_w}
    return {"score": score, "breakdown": breakdown, "matched": matched,
            "missing": missing, "required": required}
