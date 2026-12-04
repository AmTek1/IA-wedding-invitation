# I&A wedding invitation

Site web d'invitation de mariage — samedi 23 janvier 2027, mairie de Charenton-le-Pont.

Site **statique**, sans framework ni étape de compilation : ce qui est dans le dossier `site/` est exactement ce qui est publié sur GitHub Pages.

## Aperçu en local

Depuis la racine du projet :

```bash
python3 -m http.server 8000 --directory site
```

Puis ouvrir <http://localhost:8000>.

## Structure

| Dossier | Rôle | Publié ? |
|---|---|---|
| `site/` | Le site : HTML, CSS, JS, contenus, images optimisées | Oui |
| `assets-src/` | Images sources haute définition | Non |
| `docs/` | Cadrage, analyse de la référence, guides | Non |
| `.github/workflows/` | Publication automatique | — |

## Publication

Chaque `push` sur `main` publie le dossier `site/` sur GitHub Pages (workflow `.github/workflows/pages.yml`).

Prérequis, une seule fois : sur GitHub, *Settings → Pages → Build and deployment → Source : **GitHub Actions***.

- Dépôt : <https://github.com/AmTek1/IA-wedding-invitation>
- Adresse du site : <https://amtek1.github.io/IA-wedding-invitation/>

## Documentation

- [Cadrage du projet](docs/CADRAGE.md) : architecture, fonctionnalités, plan par lots, décisions.
- [Analyse du site de référence](docs/ANALYSE_REFERENCE.md).

## Licence

Code sous licence MIT. Textes, illustrations et photographies : tous droits réservés. Voir [LICENSE](LICENSE).
