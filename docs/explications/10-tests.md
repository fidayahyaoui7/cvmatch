# Tests et qualité

Lancer : `cd backend && pytest --cov=app -q`  (Flutter : `cd mobile && flutter test`).

| Fichier | Ce qui est vérifié |
|---|---|
| `tests/test_ia.py` | dictionnaire (mot entier), preuve et niveau, ordre dans l'offre, anonymisation, score borné et pondéré, **compétence inventée rejetée**, réponse LLM mal formée → pas de plantage, mode dégradé sans clé |
| `tests/test_offer.py` | JSON-LD, HTML simple, adresses interdites (SSRF), normalisation LinkedIn, mur de connexion |
| `tests/test_api.py` | santé, rejet non-PDF / faux PDF / trop gros / scanné, upload réel (PDF généré), texte anonymisé en base, match + cache, offre trop courte / sans compétence, isolation entre utilisateurs, conseils dégradés, modification des compétences, historique + PDF + suppression, import par lien, suppression du compte, limitation de débit |
| `tests/conftest.py` | base temporaire, pas de LLM, embeddings désactivés, limites relevées |
| `mobile/test/*.dart` | lecture des JSON (modèles) + construction des écrans Accueil et Résultat (onglets, bandeau dégradé) ; `flutter analyze` : 0 erreur |

État mesuré : **54 tests verts, couverture ≈ 88 %** (seuil du dossier : 60 %).

## Ce que les tests ne couvrent pas
- Le vrai modèle d'embeddings et le vrai LLM (réseau, non déterministe) → à vérifier manuellement avec une clé.
- La qualité d'extraction (F1) : il manque le **jeu de 20 CV annotés** du rôle IA (dossier §9.1). Le test `prf()` du dossier peut servir de base.
