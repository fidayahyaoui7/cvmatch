from app.services.match_service import compute_match
from app.services.skills_service import extract_by_dictionary

cv = "Étudiante ingénieure. Projets en Python et SQL."
offre = "Poste : Python, SQL, Docker et JavaScript."

print(compute_match(extract_by_dictionary(cv), extract_by_dictionary(offre)))