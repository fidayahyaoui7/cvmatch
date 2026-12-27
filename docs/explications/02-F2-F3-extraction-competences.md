# F2 et F3 — Extraction des compétences (CV et offre)

Même pipeline pour le CV et l'offre. Approche **hybride** : dictionnaire (fiable, rapide) + LLM (comprend les compétences hors dictionnaire) avec **preuve obligatoire**.

## `skills_service.py` (dictionnaire)
- `TAXO` (`data/skills.json`) : ~90 compétences, nom canonique + alias FR/EN (`"kubernetes": ["kubernetes","k8s"]`).
- `CATEGORIES` (`data/categories.json`) : 6 domaines (langages, web et mobile, données et IA, bases de données, devops et cloud, méthodes). `CATEGORY_OF` : compétence → domaine. Sert à la répartition du score.
- `find_term` / `_pattern(alias)` : regex **mot entier** ; `js` n'est trouvé ni dans `json` ni dans `Node.js`. `Vue` et `Excel` exigent la majuscule (« en vue de » n'est pas un framework).
- `sentence(text, m)` : la phrase autour de l'occurrence = **preuve** (200 caractères max).
- `guess_level(evidence, term)` : niveau propre à chaque compétence (« Expert Python, notions de Docker ») ; « bases de données » n'est pas un niveau débutant.
- `extract_by_dictionary(text)` : noms seulement. `extract_with_evidence(text)` : `{name, level, evidence}`.
- `order_by_position(text, skills)` : ordre des compétences dans l'offre.
- `bonus_skills(text, skills)` : compétences citées seulement comme « un plus » (doc 03).

## `llm_service.py`
- `make_client()` : client compatible OpenAI (Groq, OpenAI, Ollama…) **ou `None` si aucune clé** ; timeout 25 s.
- `canonical(name)` : ramène `K8s`, `kubernetes`… au nom canonique.
- `extract_detailed(text)` :
  1. anonymise le texte ;
  2. dictionnaire d'abord ;
  3. sans clé → renvoie le résultat du dictionnaire avec `degraded=True` ;
  4. sinon LLM en JSON, **2 essais** (reprise automatique si réponse mal formée) ;
  5. **règle anti-invention** : une compétence du LLM n'est gardée que si son nom est **écrit dans le texte** ; la phrase-preuve est découpée par nous, jamais recopiée du LLM ;
  6. toute exception → `degraded=True`, on garde le dictionnaire (jamais de plantage).
- `extract_skills(text)` : version simple (liste de noms), gardée pour compatibilité.

## Corriger les compétences détectées (US2)
`PUT /cv/{id}/skills` avec `{"skills": ["python","docker"]}` : remplace la liste (noms ramenés au canonique, doublons retirés, niveau/preuve conservés si déjà connus) ; l'historique est conservé et la prochaine analyse est recalculée. Dans l'app : × sur une puce pour retirer, « Ajouter » pour ajouter.

## Pourquoi pas que le LLM ?
Coût, latence, hallucinations. Le dictionnaire garantit un minimum fiable ; le LLM complète ; la preuve empêche l'invention.
