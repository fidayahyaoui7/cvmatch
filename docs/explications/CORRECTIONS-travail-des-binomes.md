# Corrections et améliorations apportées au travail des binômes

## Partie IA (rôle C)
| Problème | Correction |
|---|---|
| `compute_match` renvoyait `missing` = liste de textes, sans `breakdown`/`required` : **l'app mobile aurait planté** (`SkillGap.fromJson`) | format du contrat (§7.8) : `missing` = objets, `breakdown` réel par domaine, `required` |
| Importance des compétences absente | `importance` selon la place dans l'offre ; score **pondéré** |
| `generate_advice` renvoyait un **texte libre**, alors que l'app attend `{advice:[{title,action,example,priority}]}` | sortie JSON validée (`_clean`), priorité forcée |
| Modèle d'embeddings chargé à l'import, un `encode` par compétence | chargement unique + lot + cache ; **repli lexical** si indisponible |
| Clé/URL/modèle LLM écrits en dur dans 2 fichiers, variable `GROQ_API_KEY` seule | `config.py` : `LLM_KEY`/`LLM_URL`/`LLM_MODEL` (+ compatibilité `GROQ_API_KEY`) |
| LLM en panne = échec silencieux (un `print`) | `degraded` remonté à l'app (bandeau), journalisation, 2 essais |
| Pas de niveau ni de preuve renvoyés | `level` + `evidence` par compétence (US2, US10) |
| Anonymisation limitée à email/téléphone ; **l'offre** était envoyée telle quelle au LLM | + liens LinkedIn/GitHub ; CV **et** offre anonymisés |
| Texte de l'offre appliqué à la taxonomie de 20 compétences | taxonomie de ~90 compétences en 6 domaines |
| Fichier `advice_service.py` avec BOM, `skills.json` avec BOM | fichiers réécrits en UTF-8 propre (lecture `utf-8-sig` conservée) |
| Prompt d'extraction : preuve vérifiée seulement sur le texte brut | preuve vérifiée sur le texte anonymisé effectivement envoyé |

## Partie mobile (rôle A)
| Problème | Correction |
|---|---|
| Adresse `10.0.2.2` figée : **inutilisable sur téléphone réel** | adresse configurable (Réglages, `--dart-define`) + test de connexion |
| Aucun contrôle côté téléphone (`f.path!` pouvait planter, fichiers > 5 Mo) | contrôles et messages |
| Messages d'erreur génériques | messages du serveur affichés quand clairs |
| Appels possibles en double (double appui) | overlay bloquant + garde dans le provider |
| Une seule page longue | 3 onglets Score / Manquantes / Conseils ; bandeau mode dégradé |
| `TextEditingController` dans la vue | déplacé dans le provider (survit aux rebuilds), libéré au `dispose` |
| `pubspec`/CI absents | `.github/workflows/ci.yml` (analyze + test) |
| La branche `feature/mobile-ui` n'était pas fusionnée | fusionnée dans `feature/backend-api` |

## Dépôt
`requirements.txt` incomplet (3 lignes) → complet. `.gitignore` : ajout de la base locale et des caches.
