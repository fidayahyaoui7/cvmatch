def compute_match(cv_skills, offer_skills):
    matched = [s for s in offer_skills if s in cv_skills]
    missing = [s for s in offer_skills if s not in cv_skills]
    score = round(100 * len(matched) / len(offer_skills), 1) if offer_skills else 0
    return {"score": score, "matched": matched, "missing": missing}