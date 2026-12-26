from sentence_transformers import SentenceTransformer, util

model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")


def compute_match(cv_skills, offer_skills):
    matched, missing, total = [], [], 0
    for skill in offer_skills:
        if skill in cv_skills:
            sim, cover = 1.0, 1.0
        elif cv_skills:
            sim = float(util.cos_sim(model.encode(skill), model.encode(cv_skills)).max())
            cover = min(1.0, max(0.0, (sim - 0.40) / 0.35))
        else:
            sim, cover = 0.0, 0.0
        total += cover
        (matched if sim >= 0.60 else missing).append(skill)
    score = round(100 * total / len(offer_skills), 1) if offer_skills else 0
    return {"score": score, "matched": matched, "missing": missing}