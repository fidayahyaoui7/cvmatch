# Application mobile (Flutter, Android)

## Principes de conception « simple et qui ne plante pas »
- **Barre de navigation en bas** (Accueil, Analyser, Historique, Profil), accessible au pouce ; résultat en 3 onglets.
- Thème clair / sombre ; les couleurs de score sont toujours accompagnées d'un texte ou d'une icône.
- **Overlay de chargement** (`LoadingOverlay`) : bloque l'écran pendant un traitement → pas de double appui, pas d'appels en double. Le fournisseur refuse aussi un 2e appel (`if (loading) return`).
- **Jamais d'exception non gérée** : chaque appel réseau est dans un `try/catch` ; `_msg()` traduit l'erreur en phrase claire (serveur injoignable, PDF trop gros, trop de requêtes, message du serveur).
- Contrôle de taille (5 Mo) avant l'envoi ; le PDF est envoyé par ses octets, ce qui marche sur Android comme sur le web.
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
| `theme.dart` | couleurs, formes, thème clair et sombre |
| `screens/root_shell.dart` | navigation principale |
| `screens/dashboard_screen.dart` | tableau de bord : dernier score, chiffres clés, évolution, compétences à apprendre |
| `screens/home_screen.dart` | onglet Analyser : CV, compétences (avec preuve), offre |
| `screens/result_screen.dart` | onglets Score / Manquantes / Conseils |
| `screens/history_screen.dart` | historique : recherche, tri, balayage pour supprimer |
| `screens/settings_screen.dart` | profil : apparence, adresse serveur, suppression des données |
| `widgets/` | jauge, barres, bandeau, overlay |

## Fonctions du `AnalysisProvider`
- `init()` : charge l'identifiant d'appareil et l'adresse du serveur.
- `pickCv()` : sélecteur PDF → contrôles → `POST /upload`.
- `removeSkill` / `addSkill` → `_saveSkills` : `PUT /cv/{id}/skills`, invalide l'ancien résultat.
- `importOfferFromUrl(url)` : remplit le champ offre.
- `analyze()` : valide (CV présent, offre ≥ 40 caractères) puis `/match` puis `/advice`.
- `refresh()` : `GET /stats`, `/history`, `/cv` ; restaure le dernier CV importé.
- `openHistory`, `deleteHistoryItem` : historique.
- `exportReport()` : télécharge le rapport PDF et l'enregistre sur le téléphone.
- `deleteMyData()` : `DELETE /me` et remise à zéro locale.
- `_msg`, `_start`, `_stop` : messages d'erreur et état de chargement.

## Options ajoutées
Tableau de bord, évolution des scores, compétences à apprendre en priorité, preuve de chaque compétence, explication du score, export PDF, mode sombre, restauration du CV, recherche et tri de l'historique, import par lien, copie du résumé.

## Pistes non faites
Partage Android → app (recevoir un lien depuis LinkedIn), anglais, OCR des CV scannés.
