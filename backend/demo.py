from app.services.llm_service import extract_skills
from app.services.match_service import compute_match

cv = "Étudiante ingénieure. Projets en Python et SQL, pipeline avec Airflow."
offre = "Data Engineer : Python, SQL, Spark, Airflow, Docker."

print(compute_match(extract_skills(cv), extract_skills(offre)))