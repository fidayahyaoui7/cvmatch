# Questions probables du jury (partie Backend / DevOps)

**Pourquoi FastAPI ?** Async natif, validation Pydantic, documentation `/docs` automatique, rapide à tester (`TestClient`), même langage que l'IA (Python).

**Pourquoi un `cv_id` et une base ?** Importer une fois, comparer à plusieurs offres ; historique ; suppression ciblée.

**Que se passe-t-il sans Internet / sans LLM ?** Mode dégradé : dictionnaire + conseils génériques ; l'app affiche un bandeau. Les embeddings sont locaux (modèle pré-téléchargé dans l'image).

**Comment évitez-vous que le LLM invente des compétences ?** Chaque compétence du LLM doit citer une phrase qui existe **mot pour mot** dans le texte (test `test_competence_inventee_rejetee`). Les conseils ont une règle explicite « ne jamais ajouter ce qui n'existe pas ».

**Comment est calculé le score ?** Similarité sémantique par compétence → couverture (0 à 1 entre les seuils 0,40 et 0,75) → moyenne pondérée par l'importance (place dans l'offre). Voir doc 03.

**Et la protection des données ?** Anonymisation avant stockage et avant LLM, suppression à la demande, isolation par utilisateur, aucune clé dans le code. Limites assumées : pas de détection du nom (doc 07).

**Sécurité de l'import par lien ?** Anti-SSRF (adresses privées refusées, redirections revalidées), limite de taille, délai. LinkedIn exigeant souvent une connexion, on ne contourne pas : message + copier-coller.

**Comment testez-vous ?** 40 tests pytest (≈ 82 % de couverture), CI GitHub Actions avec seuil 60 %.

**Pourquoi PyTorch CPU dans Docker ?** Image bien plus légère ; pas de GPU sur le serveur.

**Pourquoi SQLite puis PostgreSQL ?** SQLite = zéro configuration pour développer/tester ; PostgreSQL pour la concurrence en production ; seul `DATABASE_URL` change grâce à SQLAlchemy.

**Limites et perspectives ?** OCR des CV scannés, détection du nom (NER), JWT, HTTPS via reverse proxy, partage Android → app, export PDF dans l'app, évaluation F1 sur 20 CV, taxonomie ESCO (300+).
