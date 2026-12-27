# CVMatch — Assistant intelligent de recrutement

Application Android (Flutter) + API Python (FastAPI) : importez votre CV (PDF), collez ou importez une offre (texte ou lien), obtenez un **score de correspondance** explicable, les **compétences manquantes** et des **conseils** personnalisés. Tableau de bord (évolution, compétences à apprendre), historique, rapport PDF, mode sombre.

## Démarrage rapide
```
cp .env.example .env        # y mettre LLM_KEY (facultatif : sans clé = mode dégradé)
docker compose up --build   # API sur http://localhost:8000 (docs : /docs)
cd mobile && flutter pub get && flutter run
```
Téléphone réel : dans l'app, **Réglages → adresse du serveur** = `http://IP-DU-PC:8000`.

## Documentation (pour la soutenance)
Tout est expliqué fonction par fonction dans [`docs/explications/`](docs/explications/) :
00 vue d'ensemble · 01 import CV · 02 extraction · 03 score · 04 conseils · 05 import par lien · 06 base/historique · 07 sécurité · 08 Docker/CI · 09 mobile · 10 tests · 11 questions du jury · **CORRECTIONS** (ce qui a été corrigé chez les binômes).

## Tests
`cd backend && pytest --cov=app -q`
