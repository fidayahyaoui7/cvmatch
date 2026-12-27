"""Score de correspondance explicable.

Pour chaque competence demandee par l'offre, on cherche la meilleure preuve dans le CV :
  1. exacte   : la meme competence                          -> couverture 1
  2. deduite  : une competence du CV l'implique             -> couverture 1   (postgresql => sql)
  3. proche   : technologie voisine, ne la remplace pas     -> couverture 0.4 (mysql ~ postgresql)
  4. NLP      : competence HORS dictionnaire seulement, similarite d'embeddings
Score = 100 x somme(importance x couverture) / somme(importance)."""
import json
import logging

from app import config
from app.services.skills_service import CATEGORY_OF, DATA, TAXO

log = logging.getLogger("cvmatch.match")

_REL = json.loads((DATA / "relations.json").read_text(encoding="utf-8-sig"))
IMPLIES = _REL["implies"]
RELATED = [set(group) for group in _REL["related"]]

PARTIAL = 0.4                        # credit d'une competence proche
SYNONYM, CLOSE = 0.85, 0.65          # seuils de similarite cosinus (hors dictionnaire)
BONUS_WEIGHT = 0.35                  # poids d'un "serait un plus"

_model = None
_tried = False
_cache = {}


def _get_model():
    """Charge le modele une seule fois. None => repli sans NLP (jamais de plantage)."""
    global _model, _tried
    if not config.embeddings_enabled():
        return None
    if not _tried:
        _tried = True
        try:
            from sentence_transformers import SentenceTransformer
            _model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
        except Exception as e:
            log.warning("Embeddings indisponibles : %s", type(e).__name__)
    return _model


def preload():
    """Appele au demarrage de l'API pour ne pas payer le chargement a la 1re requete."""
    _get_model()


def _cosine(a, b):
    model = _get_model()
    if model is None:
        return 0.0
    try:
        missing = [w for w in (a, b) if w not in _cache]
        if missing:
            for w, v in zip(missing, model.encode(missing, normalize_embeddings=True)):
                _cache[w] = v
        return max(0.0, min(1.0, float(sum(x * y for x, y in zip(_cache[a], _cache[b])))))
    except Exception as e:
        log.warning("Echec embeddings : %s", type(e).__name__)
        return 0.0


def compare(required, cv_skill):
    """Retourne (couverture 0..1, type de lien) entre une competence demandee et une du CV."""
    if required == cv_skill:
        return 1.0, "exact"
    if required in IMPLIES.get(cv_skill, []):
        return 1.0, "implied"
    if any(required in g and cv_skill in g for g in RELATED):
        return PARTIAL, "related"
    if required in TAXO and cv_skill in TAXO:        # deux technos connues et non liees
        return 0.0, None
    a, b = set(required.split()), set(cv_skill.split())
    if a <= b:                                       # "azure devops" couvre "azure"
        return 1.0, "implied"
    sim = _cosine(required, cv_skill)
    if sim >= SYNONYM:
        return 1.0, "implied"
    if sim >= CLOSE:
        return PARTIAL, "related"
    return 0.0, None


def _names(skills):
    return [s["name"] if isinstance(s, dict) else getattr(s, "name", s) for s in skills]


def importances(required, bonus=()):
    """Exigences : 1.0 puis legere decroissance (0.7) selon la place. Bonus : 0.35."""
    musts = [s for s in required if s not in bonus]
    step = 0.3 / (len(musts) - 1) if len(musts) > 1 else 0.0
    out = {s: round(1.0 - step * i, 2) for i, s in enumerate(musts)}
    out.update({s: BONUS_WEIGHT for s in required if s in bonus})
    return out


def compute_match(cv_skills, offer_skills, bonus=()):
    """offer_skills est ordonne par place dans l'offre ; bonus = celles qui sont "un plus"."""
    cv, required = _names(cv_skills), list(dict.fromkeys(offer_skills))
    weights = importances(required, bonus)
    matched, missing, via, cat_w, cat_got = [], [], {}, {}, {}
    total_w = got = 0.0
    for skill in required:
        w = weights[skill]
        cover, kind, best = 0.0, None, None
        for owned in cv:
            c, k = compare(skill, owned)
            if c > cover or (c == cover and k == "exact"):
                cover, kind, best = c, k, owned
        total_w += w
        got += w * cover
        cat = CATEGORY_OF.get(skill, "autres")
        cat_w[cat] = cat_w.get(cat, 0) + w
        cat_got[cat] = cat_got.get(cat, 0) + w * cover
        if cover >= 1.0:
            matched.append(skill)
            if kind == "implied":
                via[skill] = best
        else:
            missing.append({"name": skill, "importance": w, "similarity": round(cover, 2),
                            "best_cv_match": best, "bonus": skill in bonus})
    missing.sort(key=lambda g: (g["bonus"], -g["importance"]))
    score = round(100 * got / total_w, 1) if total_w else 0.0
    breakdown = {c: round(100 * cat_got[c] / cat_w[c], 1) for c in cat_w}
    return {"score": score, "breakdown": breakdown, "matched": matched, "missing": missing,
            "required": required, "via": via, "bonus": [s for s in required if s in bonus]}
