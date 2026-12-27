# CVMatch — Assistant intelligent de recrutement

Application Android (Flutter) + API Python (FastAPI) : importez votre CV (PDF), collez ou importez une offre (texte ou lien), obtenez un **score de correspondance** explicable, les **compétences manquantes** et des **conseils** personnalisés. Tableau de bord (évolution, compétences à apprendre), historique, rapport PDF, mode sombre.

## Démarrage rapide
```
cp .env.example .env        # y mettre LLM_KEY (facultatif : sans clé = mode dégradé)
docker compose up --build   # API sur http://localhost:8000 (docs : /docs)
cd mobile && flutter pub get && flutter run
```



