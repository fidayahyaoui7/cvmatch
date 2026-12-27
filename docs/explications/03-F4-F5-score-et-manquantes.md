# F4 et F5 — Score de correspondance et compétences manquantes

**Route** : `POST /match {cv_id, offer_text, offer_title?}` → `MatchResponse`.
Fichiers : `services/match_service.py`, `services/analysis_service.py`, `data/relations.json`.

## Idée : un score explicable
Chaque point du score doit pouvoir être justifié. Pour chaque compétence demandée, on garde la meilleure preuve trouvée dans le CV :

| Cas | Exemple (CV → offre) | Couverture |
|---|---|---|
| exacte | python → python | 100 % |
| déduite (`implies`) | postgresql → sql, spring boot → java | 100 % |
| proche (`related`) | mysql → postgresql | 40 % (reste dans « manquantes ») |
| sans lien | java → javascript, sql → nosql | 0 % |

**Pourquoi des règles et pas seulement des embeddings ?** La similarité entre deux noms courts dit qu'ils parlent du même sujet, pas que l'un remplace l'autre (MySQL et PostgreSQL, Java et JavaScript). Les relations entre technologies connues sont donc écrites dans `data/relations.json`, vérifiables et modifiables.

**Où intervient le NLP ?** Pour les compétences **hors dictionnaire** (trouvées par le LLM) : embeddings multilingues `paraphrase-multilingual-MiniLM-L12-v2`, similarité cosinus ≥ 0,85 = synonyme (100 %), ≥ 0,65 = proche (40 %). Sans le modèle, seule l'égalité (ou l'inclusion des mots) compte.

## Poids et formule
- Exigence : poids 1,0 pour la première citée, puis légère décroissance jusqu'à 0,7.
- « Un plus / atout / apprécié » (détecté par `bonus_skills`) : poids 0,35.
- **score = 100 × Σ(poids × couverture) / Σ poids** ; `breakdown` = même calcul par domaine.

Le score mesure les **compétences techniques**, pas l'expérience ni les diplômes. L'app le dit, et signale un score « indicatif » quand l'offre contient moins de 3 compétences.

## Cache et historique (`analysis_service.py`)
- Même CV (mêmes compétences) + même offre = résultat immédiat.
- Compétences modifiées → **nouvelle** analyse ; l'ancienne reste dans l'historique.
- Analyse faite en mode dégradé → recalculée dès que le LLM est configuré.
- `ENGINE` : à augmenter si la formule change, pour ignorer les anciens caches.
- Offre sans aucune compétence reconnue → **422** avec un message utile (pas de faux score 0).

## Tableau de bord (`GET /stats`)
Nombre d'offres analysées, score moyen et meilleur score, 10 derniers scores, et les 5 compétences les plus souvent manquantes (chaque offre compte une fois).

## Limites
Les poids (1,0 / 0,7 / 0,35 / 40 %) sont des choix de conception, pas des valeurs apprises. Pour les valider : comparer les scores au classement d'un recruteur sur un jeu de CV annotés.
