# F4 et F5 — Score de correspondance et compétences manquantes

**Route** : `POST /match {cv_id, offer_text}` → `MatchResponse`.
Fichiers : `services/match_service.py`, `services/analysis_service.py`.

## Idée
Comparer des **sens**, pas des mots : `spark` est « proche » de `pyspark`. On encode chaque compétence en vecteur (embedding, modèle `paraphrase-multilingual-MiniLM-L12-v2`, FR+EN) et on mesure la **similarité cosinus**.

## `match_service.py`
- `_get_model()` : charge le modèle **une seule fois**. S'il est indisponible (non installé, hors-ligne, `CVMATCH_EMBEDDINGS=off`) → `None` → **repli lexical**. L'app ne plante jamais.
- `preload()` : appelé au démarrage de l'API (`lifespan`) pour que la 1re requête ne paie pas le chargement.
- `_embed(model, words)` : encode **en lot** et met en **cache** chaque mot (avant : un `encode` par compétence, lent).
- `_similarities(required, cv_skills)` : matrice [requise × CV]. Repli : `difflib` pondéré (0,6 max) sauf égalité exacte = 1.
- `importance_of(rank, n)` : 1,0 pour la 1re compétence de l'offre, décroît linéairement jusqu'à 0,3 pour la dernière. *Hypothèse : une offre cite d'abord l'essentiel.*
- `compute_match(cv_skills, offer_skills)` (offre **déjà triée** par importance) :
  - compétence présente → couverture 1 ;
  - sinon `couverture = clamp((sim − 0,40) / (0,75 − 0,40), 0, 1)` : sous 0,40 = 0, au-dessus de 0,75 = 1 ;
  - **score = 100 × Σ(importance × couverture) / Σ importance** ;
  - `matched` si sim ≥ 0,60, sinon `missing` avec `importance`, `similarity`, `best_cv_match` (la compétence du CV la plus proche, pour dire « vous avez X, proche de Y ») ;
  - `breakdown` : même calcul **par domaine** (langages, devops…). Honnête : ce sont de vraies valeurs, pas des chiffres fixes.

## `analysis_service.py`
- `offer_hash(text)` : empreinte SHA-256 du texte normalisé → reconnaît une offre déjà analysée.
- `get_or_create_offer` : stocke l'offre (anonymisée) une fois.
- `run_match` : **cache** — même CV + même offre = résultat immédiat sans LLM. Sinon : extraction → tri → score → enregistrement. Si l'offre ne contient aucune compétence reconnue → **422** avec message utile (au lieu d'un faux score 0).

## Seuils (LOW=0,40 / HIGH=0,75 / MATCHED=0,60)
Définis en haut de `match_service.py`. À **calibrer** sur le jeu de 20 CV annotés (rôle IA). Critère du dossier : CV très proche > 80, CV sans rapport < 30.

## Exemple (testé)
CV : python, sql, docker, git. Offre : Python, SQL, Spark, Airflow, Docker → `matched = [python, sql, docker]`, `missing = [spark, airflow]`, score entre 0 et 100.
