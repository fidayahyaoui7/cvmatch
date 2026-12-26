# F1 — Importation du CV (PDF)

**Route** : `POST /upload` (multipart, champ `file`) → `UploadResponse {cv_id, skills[], chars, degraded}`.
Fichiers : `main.py` (`upload_cv`), `services/pdf_service.py`.

## Pourquoi un `cv_id` ?
Le CV est envoyé **une seule fois** ; ensuite on le compare à autant d'offres qu'on veut en n'envoyant que l'identifiant. Moins de données sur le réseau mobile, moins d'exposition.

## Déroulé de `upload_cv`
1. Lit au plus **5 Mo + 1 octet** : on ne charge jamais un fichier géant en mémoire. Si > 5 Mo → **413**.
2. Vérifie la **signature `%PDF-`** (pas seulement le `content_type`, qu'un client peut falsifier) → sinon **400**.
3. `extract_text` : texte du PDF. Si < 80 caractères → CV scanné → **422** (message clair).
4. `extract_detailed` : compétences (voir doc 02).
5. Stocke le CV avec le texte **anonymisé** (email/téléphone/liens retirés) et ses compétences.

## `pdf_service.py`
- `is_pdf(data)` : vrai si les 5 premiers octets sont `%PDF-`.
- `clean_text(t)` : espaces insécables → espaces, recolle les mots coupés en fin de ligne (`dévelop-\npement`), réduit espaces et lignes vides multiples.
- `extract_text(pdf_bytes)` : `pdfplumber` sur **15 pages max** (protection contre les PDF piégés). Si le résultat est vide, repli sur PyMuPDF **s'il est installé**. Toute erreur de lecture est capturée → renvoie un texte vide plutôt que de planter.

## Cas d'erreur (testés dans `tests/test_api.py`)
| Cas | Code |
|---|---|
| fichier non PDF / faux PDF | 400 |
| > 5 Mo | 413 |
| PDF sans texte (scan) | 422 |

## Limite connue
Pas d'OCR : un CV scanné est refusé avec un message. (Perspective : Tesseract.)
