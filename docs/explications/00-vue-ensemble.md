# 00 — Vue d'ensemble et lancement

## Architecture en 3 couches
```
Flutter (Android)  --HTTP/JSON-->  FastAPI (main.py)  -->  services/*  -->  SQLite/PostgreSQL
 affiche, n'a pas d'IA            valide + route         PDF, NLP, LLM        persistance
```
- **Mobile** : écrans + appels API. Aucune logique d'IA (léger, testable).
- **API (`app/main.py`)** : valide les entrées (Pydantic), applique limites de débit et d'identité, **délègue** aux services.
- **Services (`app/services/`)** : une responsabilité par fichier (principe SRP).

## Chaîne de traitement (une analyse)
1. `POST /upload` : PDF → `pdf_service.extract_text` → `llm_service.extract_detailed` → CV + compétences stockés.
2. `POST /match` : offre → extraction des compétences → tri par importance → `match_service.compute_match` → analyse stockée.
3. `POST /advice` : réutilise l'analyse (cache) → `advice_service.generate_advice` → conseils stockés.

## Carte des fichiers backend
| Fichier | Rôle |
|---|---|
| `config.py` | variables d'environnement (clé LLM, base, limites) |
| `schemas.py` | contrat d'API (modèles Pydantic) |
| `db.py` | 5 tables SQLAlchemy |
| `main.py` | routes HTTP |
| `services/pdf_service.py` | texte du PDF |
| `services/skills_service.py` | dictionnaire de compétences + preuve |
| `services/llm_service.py` | extraction par LLM vérifiée |
| `services/match_service.py` | score, manquantes, répartition |
| `services/advice_service.py` | conseils LLM |
| `services/offer_service.py` | offre depuis un lien |
| `services/analysis_service.py` | orchestration + cache |
| `services/report_service.py` | rapport PDF |
| `services/privacy.py` | anonymisation |
| `services/ratelimit.py` | limitation de débit |

## Lancer
**Sans Docker (développement)**
```
cd backend
python -m venv .venv && .venv\Scripts\activate
pip install -r requirements.txt
set LLM_KEY=votre_cle_groq          (facultatif : sans clé = mode dégradé)
uvicorn app.main:app --host 0.0.0.0 --port 8000
```
Documentation interactive : http://localhost:8000/docs

**Avec Docker (livrable "terminé")** : copier `.env.example` en `.env`, puis `docker compose up --build`.

**Mobile** : `cd mobile && flutter pub get && flutter run`.
- Émulateur : l'adresse par défaut `http://10.0.2.2:8000` fonctionne.
- Téléphone réel : lancer l'API avec `--host 0.0.0.0`, puis dans l'app **Réglages → adresse du serveur** = `http://IP-DU-PC:8000` (même Wi-Fi), ou `flutter run --dart-define=API_URL=http://IP:8000`.

## Mode dégradé (important pour la démo)
Si la clé LLM manque ou si le LLM est en panne, **rien ne plante** : extraction par dictionnaire seul, conseils génériques par règles, et l'API renvoie `degraded: true` → l'app affiche un bandeau orange.
