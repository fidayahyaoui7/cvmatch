# DevOps : Docker, docker-compose, CI

## `backend/Dockerfile`
- Base `python:3.11-slim`.
- **PyTorch CPU** installé d'abord (≈ 200 Mo au lieu de plusieurs Go de la version GPU).
- Le **modèle d'embeddings est téléchargé à la construction** : pas d'attente ni de réseau au démarrage.
- Utilisateur **non-root**, `HEALTHCHECK` sur `/health`.
- `.dockerignore` : exclut `.venv`, `tests`, `.env`, la base locale.

## `docker-compose.yml`
Deux services : `db` (PostgreSQL 16, volume persistant, healthcheck `pg_isready`) et `api` (démarre **après** que la base soit prête). Variables : `LLM_KEY` (vide = mode dégradé), `LLM_URL`, `LLM_MODEL`, `DB_PASSWORD`. Commande : `docker compose up --build`. « Terminé » = un collègue lance cette commande et l'app marche.

## `.github/workflows/ci.yml` (à chaque push / PR)
1. **backend** : installe torch CPU + dépendances, `pytest --cov=app --cov-fail-under=60` (seuil du dossier).
2. **docker** : `docker compose config -q` puis `docker build`.
3. **mobile** : `flutter pub get`, `flutter analyze`, `flutter test`.
Dans les tests, `CVMATCH_EMBEDDINGS=off` évite de télécharger le modèle (tests rapides et déterministes) ; l'API de test n'a pas de clé LLM (mode dégradé).

## Workflow Git
`main` ← `develop` ← `feature/...`, merge par pull request.

## Ce qui n'a pas pu être vérifié ici
La construction réelle de l'image Docker et le test sur téléphone physique (Docker Desktop était arrêté sur la machine d'analyse). À faire avant la soutenance : `docker compose up --build`.
