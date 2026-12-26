# Import d'une offre depuis un lien (option en plus)

**Route** : `POST /offer/from-url {url}` → `{title, text, source}`. Dans l'app : bouton **« Depuis un lien »**.
Fichier : `services/offer_service.py`.

## Pourquoi
Sur téléphone, copier-coller une longue offre est pénible. Un lien (LinkedIn, Indeed, site d'entreprise) est plus simple.

## Fonctions
- `check_public_url(url)` — **protection SSRF**. Sans elle, un utilisateur pourrait faire visiter au serveur `http://127.0.0.1/…` ou l'adresse des métadonnées cloud `169.254.169.254`. On n'accepte que http(s) et on résout le nom de domaine : toute adresse **non globale** (privée, loopback, link-local) est refusée.
- `normalize_linkedin(url)` : `…/jobs/collections/…?currentJobId=123` ou `…/jobs/view/titre-123` → `https://www.linkedin.com/jobs/view/123` (la version publique).
- `parse_offer(html)` : d'abord le **JSON-LD `JobPosting`** (standard schema.org, présent sur LinkedIn/Indeed/Welcome to the Jungle…) → titre + description propre. Sinon texte de `<main>`/`<article>` après retrait de nav, footer, scripts.
- `fetch_offer(url)` : suit les redirections **à la main (4 max) en revalidant chaque adresse**, limite 2 Mo, timeout 10 s, détecte les murs de connexion (HTTP 401/403/999, `authwall`, `/login`) et répond « copiez le texte ».

## Limites assumées (à dire au jury)
- **LinkedIn exige souvent une connexion** : l'import marche sur les pages publiques d'offres, sinon l'app l'explique et propose le copier-coller. On ne contourne pas l'authentification (conditions d'utilisation + éthique).
- Une attaque « DNS rebinding » très ciblée reste théoriquement possible (le nom est résolu deux fois) ; risque jugé acceptable ici.
- Perspective : recevoir un lien directement via le menu **Partager** d'Android.

## Tests
`tests/test_offer.py` : JSON-LD, HTML simple, 6 adresses interdites, normalisation LinkedIn, mur de connexion (transport HTTP simulé, sans réseau).
