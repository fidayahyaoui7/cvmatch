# Application mobile (Flutter, Android)

## Principes de conception « simple et qui ne plante pas »
- **Un seul écran de travail** (CV → offre → Analyser) ; résultat en 3 onglets.
- **Overlay de chargement** (`LoadingOverlay`) : bloque l'écran pendant un traitement → pas de double appui, pas d'appels en double. Le fournisseur refuse aussi un 2e appel (`if (loading) return`).
- **Jamais d'exception non gérée** : chaque appel réseau est dans un `try/catch` ; `_msg()` traduit l'erreur en phrase claire (serveur injoignable, PDF trop gros, trop de requêtes, message du serveur).
- Fichier lu **par son chemin** (pas chargé en mémoire) ; contrôle de taille (5 Mo) côté téléphone avant l'envoi.
- Délais d'attente (connexion 15 s, réception 90 s) : l'app ne reste jamais figée.
- Le score reste affiché même si les conseils échouent.
- Pas de stockage obligatoire : si `shared_preferences` échoue, l'app fonctionne quand même.

## Structure
| Fichier | Rôle |
|---|---|
| `main.dart` | thème, `ChangeNotifierProvider` |
| `services/api_service.dart` | appels HTTP (Dio), en-tête `X-Device-Id`, adresse du serveur configurable |
| `providers/analysis_provider.dart` | état + actions (une fonction par fonctionnalité) |
| `models/*.dart` | lecture du JSON (`MatchResult`, `SkillGap`, `AdviceItem`, `CvSkill`, `HistoryItem`) |
| `screens/home_screen.dart` | import CV, compétences, offre (coller / lien), Analyser |
| `screens/result_screen.dart` | onglets Score / Manquantes / Conseils |
| `screens/history_screen.dart` | historique |
| `screens/settings_screen.dart` | adresse serveur, test de connexion, suppression des données |
| `widgets/` | jauge, barres, bandeau, overlay |

## Fonctions du `AnalysisProvider`
- `init()` : charge l'identifiant d'appareil et l'adresse du serveur.
- `pickCv()` : sélecteur PDF → contrôles → `POST /upload`.
- `removeSkill` / `addSkill` → `_saveSkills` : `PUT /cv/{id}/skills`, invalide l'ancien résultat.
- `importOfferFromUrl(url)` : remplit le champ offre.
- `analyze()` : valide (CV présent, offre ≥ 40 caractères) puis `/match` puis `/advice`.
- `loadHistory`, `openHistory`, `deleteHistoryItem` : historique.
- `deleteMyData()` : `DELETE /me` et remise à zéro locale.
- `_msg`, `_start`, `_stop` : messages d'erreur et état de chargement.

## Options ajoutées
Coller depuis le presse-papiers, importer depuis un lien, modifier les compétences, historique, bandeau « mode dégradé », copier le résumé, réglages (serveur, suppression des données), onglets Manquantes (barre d'importance) et Conseils (priorité).

## Pistes non faites
Partage Android → app (recevoir un lien depuis LinkedIn), téléchargement du rapport PDF, mode sombre, anglais.
