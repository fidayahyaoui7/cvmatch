# Sécurité et confidentialité

| Mesure | Où | Pourquoi |
|---|---|---|
| Clés hors du code | `config.py`, `.env` (ignoré par git), `.env.example` | une clé commitée est compromise |
| Limite 5 Mo + signature `%PDF-` + 15 pages | `main.upload_cv`, `pdf_service` | fichiers piégés / DoS |
| Limitation de débit par IP | `ratelimit.RateLimiter` : 120 req/min global, 20/min pour les routes coûteuses (LLM, réseau) | coût LLM, abus |
| Anti-SSRF | `offer_service.check_public_url` | l'API ne doit pas servir à scanner le réseau interne |
| Isolation par utilisateur | `get_cv`, `get_analysis` | 404 si la ressource n'est pas à soi |
| Anonymisation | `privacy.anonymize` : email, téléphone (international, France, Tunisie), liens LinkedIn/GitHub/GitLab | minimisation des données personnelles |
| Pas de texte brut conservé | `upload_cv` stocke `anonymize(text)` | RGPD |
| Suppression des données | `DELETE /me` | droit à l'effacement (US9) |
| Conteneur non-root | `Dockerfile` (`USER cvmatch`) | limite les dégâts d'une faille |
| Validation d'entrée | `schemas.py` (longueurs min/max) | réponses 422 claires |

## Honnêteté (limites)
- L'anonymisation retire email/téléphone/liens **mais pas le nom** (détecter un nom exige du NER). À présenter comme perspective.
- CORS ouvert (`*`) : acceptable pour une API consommée par une app mobile ; à restreindre si un site web est ajouté.
- HTTP en clair en développement (`usesCleartextTraffic`) ; **en production : HTTPS** via un reverse proxy (Caddy/Nginx).
- Pas d'authentification forte (identifiant d'appareil) ; JWT en perspective.
- Le texte envoyé au LLM part chez le fournisseur (Groq). Alternative confidentielle : LLM local (Ollama) via `LLM_URL=http://localhost:11434/v1`.
