# Questions probables du jury (partie Backend / DevOps)

**Pourquoi FastAPI ?** Async natif, validation Pydantic, documentation `/docs` automatique, rapide à tester (`TestClient`), même langage que l'IA (Python).

**Pourquoi un `cv_id` et une base ?** Importer une fois, comparer à plusieurs offres ; historique ; suppression ciblée.

**Que se passe-t-il sans Internet / sans LLM ?** Mode dégradé : dictionnaire + conseils génériques ; l'app affiche un bandeau. Les embeddings sont locaux (modèle pré-téléchargé dans l'image).

**Comment évitez-vous que le LLM invente des compétences ?** Chaque compétence du LLM doit être **écrite dans le texte**, sinon elle est rejetée (test `test_competence_inventee_rejetee`). Les conseils ont une règle explicite « ne jamais ajouter ce qui n'existe pas ».

**Comment est calculé le score ?** Pour chaque compétence de l'offre : exacte ou déduite = 100 %, technologie proche = 40 %, absente = 0 ; moyenne pondérée (exigence > « un plus »). Voir doc 03.

**Où est l'IA ?** LLM pour extraire les compétences hors dictionnaire et rédiger les conseils ; embeddings multilingues pour comparer les compétences inconnues ; règles explicites pour que le score reste vérifiable.

**Et la protection des données ?** Anonymisation avant stockage et avant LLM, suppression à la demande, isolation par utilisateur, aucune clé dans le code. Limites assumées : pas de détection du nom (doc 07).

**Sécurité de l'import par lien ?** Anti-SSRF (adresses privées refusées, redirections revalidées), limite de taille, délai. LinkedIn exigeant souvent une connexion, on ne contourne pas : message + copier-coller.

**Comment testez-vous ?** 54 tests pytest (≈ 88 % de couverture), CI GitHub Actions avec seuil 60 %.

**Pourquoi PyTorch CPU dans Docker ?** Image bien plus légère ; pas de GPU sur le serveur.

**Pourquoi SQLite puis PostgreSQL ?** SQLite = zéro configuration pour développer/tester ; PostgreSQL pour la concurrence en production ; seul `DATABASE_URL` change grâce à SQLAlchemy.

**Limites et perspectives ?** OCR des CV scannés, détection du nom (NER), JWT, HTTPS via reverse proxy, partage Android → app, évaluation F1 sur 20 CV, taxonomie ESCO (300+).
