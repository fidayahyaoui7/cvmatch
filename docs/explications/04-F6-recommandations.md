# F6 — Recommandations (LLM)

**Route** : `POST /advice {cv_id, offer_text}` → `{advice:[{title, action, example, priority}], degraded}`.
Fichier : `services/advice_service.py`.

## Principe (RAG simplifié)
On ne demande pas au LLM des conseils généraux : on lui donne **des faits** — CV anonymisé, offre, liste calculée des compétences manquantes. Il rédige à partir de là.

## Règle éthique (prompt `SYSTEM`)
Interdit de suggérer d'écrire dans le CV une compétence, un projet, un chiffre ou une certification que la personne n'a pas. Les conseils = mieux présenter ce qui existe + se former / faire un petit projet pour ce qui manque. Le champ `example` est une reformulation d'un élément réel **ou** une idée de projet.

## Fonctions
- `generate_advice(cv_text, offer_text, missing)` : sans clé → repli. Sinon 2 essais ; réponse JSON validée.
- `_clean(items)` : ne garde que les éléments bien formés (titre + action), tronque les textes, **force** `priority ∈ {haute, moyenne, basse}`, max 6 conseils. Une réponse bizarre du LLM ne casse donc pas l'app.
- `_fallback(missing)` : conseils génériques par règle (« Apprendre X ») ou message « profil déjà très proche ».

## Cache
`analysis_service.run_advice` stocke les conseils dans l'analyse. On **ne met pas en cache un repli** : si le LLM revient, le prochain appel donnera de vrais conseils.

## Le CV et l'offre sont anonymisés avant l'envoi au LLM (voir doc 07).
