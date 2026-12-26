# F2 et F3 — Extraction des compétences (CV et offre)

Même pipeline pour le CV et l'offre. Approche **hybride** : dictionnaire (fiable, rapide) + LLM (comprend les compétences hors dictionnaire) avec **preuve obligatoire**.

## `skills_service.py` (dictionnaire)
- `TAXO` (`data/skills.json`) : ~90 compétences, nom canonique + alias FR/EN (`"kubernetes": ["kubernetes","k8s"]`).
- `CATEGORIES` (`data/categories.json`) : 6 domaines (langages, web et mobile, données et IA, bases de données, devops et cloud, méthodes). `CATEGORY_OF` : compétence → domaine. Sert à la répartition du score.
- `_pattern(alias)` : regex **mot entier** ; `js` n'est pas trouvé dans `json`, `c++` ne matche pas `c`.
- `_first_match(text, skill)` : première occurrence d'un alias.
- `_sentence(text, m)` : la phrase autour de l'occurrence = **preuve** (200 caractères max).
- `guess_level(evidence)` : `expert` si « expert/avancé/senior », `junior` si « notions/débutant/bases », sinon `confirmé`.
- `extract_by_dictionary(text)` : noms seulement. `extract_with_evidence(text)` : `{name, level, evidence}`.
- `order_by_position(text, skills)` : trie les compétences d'une **offre** selon leur place dans le texte (le plus tôt = le plus important). Utilisé pour l'importance (doc 03).

## `llm_service.py`
- `make_client()` : client compatible OpenAI (Groq, OpenAI, Ollama…) **ou `None` si aucune clé** ; timeout 25 s.
- `canonical(name)` : ramène `K8s`, `kubernetes`… au nom canonique.
- `extract_detailed(text)` :
  1. anonymise le texte ;
  2. dictionnaire d'abord ;
  3. sans clé → renvoie le résultat du dictionnaire avec `degraded=True` ;
  4. sinon LLM en JSON, **2 essais** (reprise automatique si réponse mal formée) ;
  5. **règle anti-invention** : une compétence du LLM n'est gardée que si sa phrase `evidence` existe **mot pour mot** dans le texte.
  6. toute exception → `degraded=True`, on garde le dictionnaire (jamais de plantage).
- `extract_skills(text)` : version simple (liste de noms), gardée pour compatibilité.

## Corriger les compétences détectées (US2)
`PUT /cv/{id}/skills` avec `{"skills": ["python","docker"]}` : remplace la liste (noms ramenés au canonique, doublons retirés, niveau/preuve conservés si déjà connus) et **supprime les analyses de ce CV** (anciens scores devenus faux). Dans l'app : × sur une puce pour retirer, « Ajouter » pour ajouter.

## Pourquoi pas que le LLM ?
Coût, latence, hallucinations. Le dictionnaire garantit un minimum fiable ; le LLM complète ; la preuve empêche l'invention.
