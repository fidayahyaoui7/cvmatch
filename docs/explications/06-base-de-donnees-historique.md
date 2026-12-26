# Base de données, historique, rapport PDF, suppression

## Modèle (`db.py`, SQLAlchemy 2)
`USER` 1—n `CV` 1—n `CV_SKILL` ; `USER` 1—n `JOB_OFFER` ; `ANALYSIS` relie un `CV` et une `JOB_OFFER` (score, résultat JSON, conseils JSON, `degraded`).
- Suppression en **cascade** (`delete-orphan`) : supprimer un CV supprime ses compétences et analyses.
- Le texte du CV est stocké **anonymisé**.
- `make_engine` : SQLite par défaut (`backend/data/cvmatch.db`), PostgreSQL via `DATABASE_URL` (docker-compose).
- `get_db` : une session par requête, toujours fermée.

## Identité sans compte
Le mobile génère un identifiant aléatoire (stocké sur le téléphone) envoyé dans l'en-tête `X-Device-Id`. `current_user` (main.py) le valide (regex) et crée l'utilisateur. **Un utilisateur ne peut jamais lire les données d'un autre** (testé : 404). Limite : pas de multi-appareils ; perspective : JWT.

## Routes
| Route | Rôle |
|---|---|
| `GET /cv`, `DELETE /cv/{id}` | liste / supprime un CV |
| `GET /history` | 50 dernières analyses (US7) |
| `GET /history/{id}` | détail (score + conseils) |
| `DELETE /history/{id}` | supprime une analyse |
| `GET /history/{id}/report.pdf` | rapport PDF (US8, `report_service.build_report`) |
| `DELETE /me` | supprime **toutes** les données de l'utilisateur (US9) |

`build_report` échappe tout texte (`escape`) avant de l'insérer dans le PDF.

## Mobile
Écran **Historique** (liste, tap = rouvrir, corbeille). Bouton « Copier le résumé » (presse-papiers). *L'export PDF existe côté API ; son téléchargement dans l'app est une amélioration future (nécessite un plugin de partage de fichiers).*
