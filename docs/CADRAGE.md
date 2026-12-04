# Cadrage — Site d'invitation de mariage (IA-wedding-invitation)

## Contexte

Le dépôt `IA-wedding-invitation` est vide (README, `.gitattributes`, `docs/ANALYSE_REFERENCE.md`). L'analyse du site de référence (Ryme & Shehab) montre un site **statique, monofichier, sans dépendances**, bien pensé côté contenu (config + `data-bind`), thèmes (variables CSS) et i18n/RTL, mais pénalisé par **26 Mo d'images**, du code mort, un RSVP fragile et un fichier unique de 1 766 lignes. Le projet de référence **n'a pas de licence** : on réutilise des *techniques*, jamais du code, des textes ou des images.

Objectif de ce cadrage : poser des fondations **simples, maintenables, évolutives, compatibles GitHub Pages**, puis les faire valider avant toute ligne de code. Orientations validées par le PO le 4 décembre 2026 ; les décisions du §6 restent à arbitrer.

---

## 1. Architecture technique cible

**Principe directeur : « zéro build ».** Ce qui est dans le dépôt est exactement ce qui est publié. Pas de npm, pas de framework, pas de compilation. Un Product Owner peut ouvrir un fichier, modifier un texte, pousser : c'est en ligne.

| Couche | Choix | Pourquoi |
|---|---|---|
| Structure | HTML5 sémantique, **une page** | Simple ; la langue principale est écrite directement dans le HTML → lisible sans JS, bon SEO/aperçu de partage |
| Style | CSS natif découpé en 4 fichiers, **variables CSS** (jetons) pilotées par `<html lang>`, **propriétés logiques** (`margin-inline`…) | Une seule palette claire ; aucun style manipulé en JS |
| Comportement | JavaScript natif en **modules ES** (`<script type="module">`), un module par fonctionnalité | Lisible, isolé, sans outil |
| Contenu | `content/config.js` (faits : date ISO + fuseau, endpoint RSVP, contact) + `content/en.js` / `content/fr.js` (textes, clés `rsvp.title`) — modules ES plutôt que JSON : chargés sans `fetch` | Le texte ne vit jamais dans le JS |
| Médias | AVIF (480 / 640 / 819 px) + repli JPEG via `<picture>`/`srcset`, produits avec `sips` (macOS, sans installation) ; polices **woff2 auto-hébergées** (EB Garamond, Jost, Pinyon Script) | Budget < 1,5 Mo, pas d'appel à Google (RGPD) |
| RSVP | Service externe derrière une petite interface `submitRsvp(data)` (voir décision D4) | Changer de service = changer un seul module |
| Publication | GitHub Actions → GitHub Pages, publiant **uniquement le dossier `site/`** | `docs/` et `tools/` ne sont pas exposés en ligne |
| Qualité | Recette manuelle guidée + Lighthouse ; option CI légère (validation HTML, liens) plus tard | Pas de complexité tant qu'elle n'est pas utile |

**Flux i18n retenu** : la langue principale est la *source de vérité dans le HTML* (attributs `data-i18n="cle"`). Au premier changement de langue, le JS mémorise les textes d'origine puis applique le JSON de la langue choisie ; une clé manquante retombe sur le texte d'origine. Langue choisie par : `?lang=` > `localStorage` > langue du navigateur > langue principale. Dates/nombres via `Intl`.

**Évolution possible (non prévue en V1)** : passer à un générateur statique (Eleventy/Astro) si l'on veut une page pré-rendue par langue (`/fr/`, `/en/`). L'arborescence proposée rend cette migration directe (les JSON sont déjà prêts).

---

## 2. Arborescence du projet

```
IA-wedding-invitation/
├── site/                      ← seul dossier publié sur GitHub Pages
│   ├── index.html             page unique, texte en langue principale
│   ├── css/
│   │   ├── fonts.css          déclarations @font-face des polices auto-hébergées
│   │   ├── tokens.css         couleurs, polices, espacements, courbes
│   │   ├── base.css           reset, typo, accessibilité (focus), utilitaires
│   │   ├── components.css     boutons, cartes, séparateurs, sélecteur de langue
│   │   └── sections.css       hero, histoire, décompte, programme, infos, rsvp, pied
│   ├── js/
│   │   ├── main.js            point d'entrée : charge config, lance les modules
│   │   ├── i18n.js            sélecteur FR/EN, data-i18n, ?lang=, Intl
│   │   ├── countdown.js       décompte, états avant / jour J / après
│   │   ├── calendar.js        « Ajouter à mon agenda » (.ics + Google Agenda)
│   │   ├── motion.js          révélations au défilement, apparitions séquentielles, parallaxe légère
│   │   ├── rsvp.js            validation, anti-spam, états, envoi
│   │   └── timeline.js        frise du programme : filet déroulé au défilement, étapes révélées
│   ├── content/
│   │   ├── config.js          date, endpoint RSVP, langues
│   │   ├── en.js              textes anglais (le français est dans le HTML)
│   │   └── fr.js              textes français utilisés par le JS (messages du formulaire)
│   ├── assets/
│   │   ├── img/               aquarelles optimisées (AVIF + JPEG), blason.svg, sceau.svg, ruban.svg
│   │   ├── fonts/             woff2 + licences OFL
│   │   └── og/                image d'aperçu de partage 1200×630
│   ├── favicon.svg
│   └── styleguide.html        page de référence du style (noindex, non liée)
├── assets-src/                images sources haute définition (non publiées ; ou hors dépôt si lourdes)
├── tools/
│   ├── grade-watercolor.swift harmonisation colorimétrique des aquarelles (Core Image)
│   ├── paint-edges.swift      bords peints en lavis humide, dans l'image (PNG avec transparence)
│   ├── crest-alpha.swift      détourage de l'écusson peint (fond de papier → transparent)
│   ├── illustration-alpha.swift détourage des pictogrammes aquarelle du programme
│   ├── optimize-images.sh     versions web AVIF + JPEG avec sips
│   └── rsvp-apps-script.gs    script Google à coller dans le tableur des réponses
├── docs/
│   ├── ANALYSE_REFERENCE.md
│   ├── RSVP_GOOGLE_SHEETS.md  brancher le formulaire sur le tableur (pas à pas)
│   ├── CADRAGE.md             ce document, une fois validé
│   ├── CONTENU.md             guide « comment modifier un texte / une date / une photo »
│   └── RECETTE.md             checklist de tests avant publication
├── .github/workflows/pages.yml
├── .editorconfig
├── .gitignore
├── LICENSE                    MIT pour le code ; contenus/photos « tous droits réservés »
└── README.md
```

---

## 3. Inventaire des fonctionnalités

Légende : **M** = indispensable (V1), **S** = souhaitable, **C** = bonus. *Réf* = existe dans la référence, *Nouveau* = ajout.

| # | Fonctionnalité | Priorité | Origine |
|---|---|---|---|
| F1 | Hero : prénoms, date, lieu, apparition en cascade, indicateur de défilement | M | Réf |
| F2 | Section « Notre histoire » | S | Réf |
| F3 | Compte à rebours, avec états « jour J » et « après » (le site devient souvenir) | M | Réf, amélioré |
| F4 | Bouton « Ajouter à mon agenda » (.ics + Google Agenda) | M | Nouveau |
| F5 | Programme en frise (`<ol>`, `<time>`), apparition en cascade fonctionnelle | M | Réf, corrigé |
| F6 | Lieu(x) : adresse copiable, lien itinéraire (pas d'iframe Maps) | M | Réf, amélioré |
| F7 | Code vestimentaire | S | Réf |
| F8 | Infos pratiques : hébergement, transport, parking, enfants | S | Nouveau |
| F9 | FAQ (accordéon `<details>`, sans JS) | C | Nouveau |
| F10 | Liste de mariage / cagnotte (simple lien) | C | Nouveau |
| F11 | RSVP : validation visible, anti-spam, états envoi/succès/erreur, mention RGPD | M | Réf, refondu |
| F12 | Champs RSVP enrichis : adultes/enfants, régime alimentaire, message | S | Nouveau |
| F13 | Multilingue + sélecteur accessible, `?lang=` partageable | M si >1 langue | Réf, amélioré |
| F14 | Arabe / RTL | selon D1 | Réf |
| ~~F15~~ | ~~Thème jour/nuit~~ — abandonnée (D3) | — | — |
| F16 | Animations d'apparition + `prefers-reduced-motion` | M | Réf |
| ~~F17~~ | ~~Décor animé (canvas)~~ — abandonnée (mouvement permanent proscrit) | — | — |
| F18 | Aperçu de partage (Open Graph) soigné dans la langue principale | M | Réf, amélioré |
| F19 | Liens personnalisés par foyer (`?invite=XYZ` → « Chère famille Dupont », nb de places pré-rempli) | C | Nouveau |
| F20 | Pied de page : signature, contact (adresse dédiée), mentions | M | Réf |
| F21 | Mode hors ligne (PWA) | C | Nouveau |
| F22 | Galerie photos après le mariage | C | Nouveau |

---

## 4. Améliorations par rapport à la référence

**Performance** : poids total ≤ 1,5 Mo (contre ~26 Mo) ; images AVIF multi-tailles (repli JPEG), image du hero chargée en priorité ; dimensions `width/height` partout (pas de sauts de mise en page) ; polices auto-hébergées et réduites ; aucune animation permanente (pas de canvas).

**Robustesse / bugs corrigés** : pas de code mort ; cascade du programme réellement jouée ; `100svh` au lieu de `100vh` sur mobile ; `textContent`/`<template>` au lieu de `innerHTML`.

**RSVP** : messages d'erreur visibles et traduits, nombre d'invités borné, honeypot + délai minimal, plus d'`alert()`, plus de faux « succès » en mode `mailto:`, aucune adresse personnelle dans le code, mention RGPD.

**Accessibilité** : focus visible, contrastes AA, sélecteur de langue conforme (boutons radio), navigation clavier complète.

**i18n** : contenu lisible sans JS, `Intl` pour dates/chiffres/pluriels, propriétés CSS logiques (miroir RTL sans duplication), métadonnées `hreflang`.

**Maintenabilité** : fichiers séparés par responsabilité, guide `docs/CONTENU.md` pour modifier les textes sans coder, checklist de recette, licence explicite, seul `site/` publié.

**Expérience invité** : ajout à l'agenda, infos pratiques, FAQ, liens personnalisés (option), état « après le mariage ».

---

## 5. Plan de développement par lots

Chaque lot se termine par une **démo sur l'URL GitHub Pages** et une validation PO avant de passer au suivant.

| Lot | Contenu | Livrable / critère de fin |
|---|---|---|
| **0 — Socle** | Arborescence, README, LICENSE, `.editorconfig`, workflow Pages publiant `site/`, page « Bientôt », `docs/CADRAGE.md` | URL en ligne qui se met à jour à chaque push |
| **1 — Identité visuelle** | Planche d'ambiance (palette, 2–3 polices, ornements, style d'illustration) validée **avant** l'intégration ; jetons CSS | Page de « style guide » en ligne validée par le PO |
| **2 — Maquette statique** | Toutes les sections M/S en HTML/CSS, langue principale, contenu réel ou provisoire, mobile d'abord (360 / 768 / 1280 px) | Site complet lisible sans JS |
| **3 — Mouvement** | Apparition séquentielle du hero et des prénoms, révélations au défilement, transitions entre sections, parallaxe légère, mouvement réduit (voir « Principes de mouvement ») | Animations lentes et fluides sur mobile, aucun mouvement permanent |
| **4 — Décompte & agenda** | Décompte (avant / jour J / après), `.ics` + Google Agenda | Testé en changeant la date dans `config.js` |
| **5 — Anglais** | `i18n.js` + `en.js`, sélecteur FR/EN discret en haut à droite, `?lang=en` partageable | Bascule sans rechargement, relecture de la traduction |
| **6 — RSVP** | Service choisi (D4), formulaire, validation, anti-spam, RGPD, test de bout en bout | Réponse de test reçue dans le tableur/la boîte |
| **7 — Médias, partage, perf** | Visuels définitifs optimisés, image OG, favicon, Lighthouse | Lighthouse mobile ≥ 90 / 95 / 95 / 90, ≤ 1,5 Mo |
| **8 — Recette & lancement** | Checklist `docs/RECETTE.md` (navigateurs, clavier, contrastes, aucune donnée perso dans le code), relecture des textes, envoi d'un lien test à 2–3 proches | Feu vert pour l'envoi des invitations |
| **9 — Bonus (au choix)** | Liens personnalisés, FAQ, PWA, galerie post-mariage | À la carte |

L'ordre 1 → 2 est volontaire : on fixe l'identité avant d'intégrer, sinon on intègre deux fois.

---

## 6. Décisions à prendre avant de commencer

Ma recommandation est indiquée pour chaque point ; il suffit de confirmer ou corriger.

| # | Décision | Options | Ma recommandation |
|---|---|---|---|
| **D1** | Langues et langue principale | FR seul / FR+EN / FR+EN+AR / autre | Selon vos invités. Chaque langue ajoute de la relecture ; l'arabe ajoute le RTL (≈ +1 lot partiel). Langue principale = celle de la majorité des invités |
| **D2** | Identité visuelle | Concept (ex. un lieu, une saison, un motif), palette, polices, visuels (photos du couple ? illustrations ? images générées par IA ?) | Partir d'un **concept narratif propre** (≠ « crépuscule marocain ») ; j'apporte 2–3 pistes d'ambiance au lot 1. Vérifier les droits de chaque visuel |
| **D3** | Thème jour/nuit | Double thème / thème unique (+ éventuellement mode sombre système) | Thème unique soigné en V1 si le concept ne s'y prête pas ; double thème seulement s'il porte le récit |
| **D4** | Service RSVP | Formspree/Web3Forms (e-mail) / **Google Apps Script → Google Sheets** / Supabase | **Google Sheets** : gratuit, réponses directement dans un tableur (comptage, régimes), aucune donnée dans le dépôt |
| **D5** | Champs du RSVP et date limite | Présence, adultes/enfants, régime, transport, message… | À définir avec le traiteur/l'organisation |
| **D6** | Liens personnalisés par foyer | Oui / Non | Non en V1, prévu en bonus (lot 9) ; l'architecture le permet |
| **D7** | Confidentialité | Dépôt public (obligatoire pour Pages gratuit sur compte personnel) ; indexation moteurs ; nom de domaine perso | Dépôt public **sans aucune donnée sensible**, `noindex` pour ne pas apparaître dans Google, URL github.io (domaine perso optionnel, ~10 €/an) |
| **D8** | Sections du site | Histoire, programme, lieu(x), dress code, infos pratiques, FAQ, liste de mariage | Valider la liste à partir de l'inventaire §3 |
| **D9** | Calendrier | Date du mariage, date d'envoi des invitations | Me donner la date d'envoi : elle fixe la date de fin du lot 8 et donc le périmètre V1 |
| **D10** | Adresse de contact | Adresse dédiée (ex. un Gmail « mariage ») | Oui, jamais d'adresse personnelle dans le code |
| **D11** | Outillage | Zéro build (proposé) / générateur statique | **Zéro build** en V1, migration possible ensuite |

### Journal des décisions

| Date | # | Décision | Conséquences |
|---|---|---|---|
| 2026-12-04 | D1 | **Français (principal) + anglais** | Pas de RTL : F14 abandonnée, polices arabes inutiles ; `content/en.js` seul |
| 2026-12-04 | D3 | **Un seul thème clair**, pas de mode sombre | `theme-boot.js`, `theme.js`, `decor.js` (canvas) retirés ; F15 et F17 abandonnées ; `reveal.js` devient `motion.js` |
| 2026-12-04 | D4 | **Google Apps Script → Google Sheets** | Lot 6 : script Google à déployer, envoi en POST `text/plain` (contourne CORS) |
| 2026-12-04 | D7 | **Lien privé, non indexé** | `<meta name="robots" content="noindex, nofollow">` (pas de `robots.txt` bloquant : il empêcherait les moteurs de lire la consigne noindex) ; dépôt public sans donnée sensible |
| 2026-12-04 | — | **Monogramme : initiales I & A** (I à gauche) | Blason et sceau dessinés en SVG, initiales posées en HTML (Pinyon Script) |
| 2026-12-04 | — | **Lot 1 validé** : polices, palette, blason I & A, sceau, ruban, aquarelles harmonisées | Page de référence `site/styleguide.html` ; passage au lot 2 |
| 2026-12-04 | D1 bis | ~~Bilingue sur la même page~~ → **annulé** : retour au **sélecteur de langue FR/EN en haut à droite** | `i18n.js` et `en.js` rétablis |
| 2026-12-04 | D8 | **Sections V1** : ouverture, hero, décompte + agenda, programme (mairie 11 h, arrivée 10 h 30 ; cocktail 13 h), lieu + accès (métro 8 Charenton – Écoles, parking Place de Valois), RSVP, pied de page | Pas d'histoire, dress code, hébergement, liste de mariage, FAQ |
| 2026-12-04 | D5 | **RSVP par foyer** : nom (obligatoire), présence (obligatoire), adultes, enfants, régime/allergies, message ; remerciement à l'écran ; date limite 20 déc. 2026 (à confirmer) | Pas de plafond d'invités, pas d'e-mail de confirmation |
| 2026-12-04 | D6 | **Pas de liens personnalisés** | Tout le monde est invité à tout |
| 2026-12-04 | D10 | **Contact et compte Google : l'adresse dédiée au mariage** (voir questionnaire) | Affichée sur le site ; tableur RSVP sur ce compte |
| 2026-12-04 | — | **Diffusion par WhatsApp et SMS**, aperçu = aquarelle de la façade | Image Open Graph 1200 × 630 JPEG < 300 Ko, URL absolue |
| 2026-12-04 | D9 bis | **Envoi avancé au sam. 5 déc. 2026** ; date limite RSVP **20 déc.** confirmée ; mention RGPD d'une ligne validée ; lieu du cocktail à confirmer | Périmètre du 5 réduit à l'essentiel, le reste après l'envoi |
| 2026-12-04 | D9 | **Envoi des invitations mi-décembre (cible mar. 15 déc. 2026)** | Rétroplanning serré ; périmètre V1 réduit à l'essentiel, enrichissements après l'envoi |
| 2026-12-04 | D2 | **Concept « Parisian Old Money — Winter Wedding »** (voir ci-dessous) | Piste « Aquarelle & papeterie » validée : aquarelles hivernales de la mairie, prénoms calligraphiés, écran d'ouverture automatique, blason-monogramme |

### Faits de l'événement

- Mariage civil : **samedi 23 janvier 2027 à 11 h**, mairie de Charenton-le-Pont (Val-de-Marne). Dans `config.js` : `"2027-01-23T11:00:00+01:00"` (heure d'hiver de Paris).

### Direction artistique (D2)

Concept : **« Parisian Old Money — Winter Wedding »**. Élégance parisienne classique, intemporelle, romantique et raffinée ; codes du luxe discret (*quiet luxury*) et de la papeterie de mariage haut de gamme.

- Élégance naturelle, sophistication sans ostentation.
- Atmosphère romantique, intimiste, hivernale.
- Références : hôtels particuliers, architecture haussmannienne, grandes maisons françaises.
- Mise en page éditoriale (magazine de luxe, faire-part sur mesure).
- Intemporel plutôt que tendance ; équilibre classicisme / modernité.

**Palette indicative** (thème unique, clair) :

| Couleur | Hex | Usage conseillé |
|---|---|---|
| Ivoire / blanc cassé | `#F7F4ED` | Fond |
| Champagne | `#D6C6AC` | Filets, ornements, fonds de bloc — **jamais pour du texte** (contraste trop faible) |
| Taupe | `#A49A8B` | Petites capitales décoratives en grande taille uniquement ; le texte courant demande une teinte plus foncée pour atteindre le contraste AA |
| Taupe foncé *(ajout proposé)* | `#6F665A` | Texte secondaire (contraste 5,1:1 sur ivoire, AA) |
| Vert olive profond | `#535B49` | Accent : monogramme, boutons, liens (contraste 6,5:1 sur ivoire, AA) |
| Anthracite | `#252522` | Texte principal, prénoms |

**Typographie** : serifs inspirées de la haute couture et de l'édition de luxe (pistes : Cormorant Garamond, Bodoni Moda, Playfair Display, EB Garamond) ; une sans serif discrète pour les informations pratiques (Jost ou Inter) ; une calligraphie possible en touche ponctuelle (signature, détail), jamais au détriment de la lisibilité. Polices libres (OFL), auto-hébergées. Les **prénoms** sont l'élément central de la composition.

**Composition et éléments graphiques** : mise en page aérée, beaucoup de blanc ; hiérarchie typographique soignée ; compositions symétriques ou éditoriales ; filets fins, séparateurs élégants, ornements discrets ; **monogramme personnalisé** à partir des initiales (retenu) ; en option : photographies noir et blanc ou désaturées, fines illustrations architecturales parisiennes, texture subtile de papier de création ; boutons sobres, parfaitement intégrés.

**Principes de mouvement** : l'expérience doit donner l'impression de découvrir progressivement un faire-part haut de gamme. Animations lentes, fluides, naturelles : apparition progressive des prénoms, apparition séquentielle des éléments typographiques, fondus et révélations au défilement, transitions douces entre les sections, parallaxe très légère. Animations jouées une seule fois, uniquement sur `opacity` et `transform` (performances), désactivées si `prefers-reduced-motion`.

**À éviter** : design générique de « template de mariage » ; accumulation de cartes, encadrés et boutons arrondis ; couleurs saturées ; effets dorés excessifs ; esthétique bohème ou champêtre ; illustrations florales envahissantes ; surcharge graphique ; effets visuels coûteux en performances ; animations spectaculaires, particules, mouvements permanents.

**Originalité par rapport à la référence** : les polices citées sont libres (OFL), donc utilisables même si la référence en emploie certaines (Cormorant Garamond, Playfair Display). L'originalité tient à l'ensemble : palette, compositions, monogramme, textes, visuels. On évite en revanche la calligraphie « Great Vibes », le sceau en simple image de pied de page (un sceau d'ouverture interactif à nos initiales est une autre idée), les cartes en verre dépoli et le ciel animé.

### Piste retenue : « Aquarelle & papeterie » (validée le 2026-12-04)

Après trois déclinaisons graphiques jugées trop sobres, le PO oriente vers une direction **plus artistique**, inspirée d'une papeterie de mariage haut de gamme : illustration architecturale à l'aquarelle, carton letterpress, calligraphie, blason-monogramme au trait fin, sceau de cire, ruban de soie sauge, calque (vellum). La photo d'inspiration n'est **pas** reproduite.

- **Illustrations fournies par le PO** : deux aquarelles de la mairie de Charenton-le-Pont — vue large avec jardin et branches en cadre (format portrait) ; façade frontale avec l'inscription « Mairie de Charenton-le-Pont » (format portrait).
- **Usage pressenti** : façade frontale = hero (fondue dans le papier) ; vue large = section « Lieu » et image de partage.
- **Versions hivernales reçues** (2026-12-04) : `assets-src/mairie-facade.png` et `assets-src/mairie-jardin.png`, 3000 × 3749 px (ratio 4:5), PNG ≈ 15 et 14 Mo. Neige légère, branches nues, conifères givrés.
- **À traiter** : harmonisation colorimétrique légère avec la palette (ciel un peu saturé) ; ressemblance avec le bâtiment réel à vérifier ; conditions d'usage de l'outil de génération si images IA.
- **Éléments graphiques dessinés en SVG** : blason-monogramme avec laurier, sceau de cire, ruban, filets.
- **Couleurs complémentaires proposées** : sauge `#9AA58A` (ruban, lavis), gris ciel d'hiver `#C9D0D2` (lavis) — décoratives uniquement.
- **Prénoms calligraphiés** (validé) : grands prénoms manuscrits légèrement inclinés, informations en capitales serif espacées.
- **Écran d'ouverture automatique** (validé) : enveloppe, ruban et sceau ; à l'arrivée le calque se soulève seul en 2–3 s, lien « passer », joué une fois par visite, simple fondu si `prefers-reduced-motion`.

### Lot 1 — notes techniques

- **AVIF limité à 1023 px de côté** : au-delà, `sips` produit un AVIF découpé en tuiles (« grid ») que Chrome décode mais n'affiche pas. Les aquarelles (portrait 4:5) sont donc servies jusqu'à 819 × 1023 px, suffisant pour une aquarelle, y compris sur écran haute densité. Un seul JPEG de repli (819 px, ≈ 250 Ko).
- **Harmonisation** : désaturation ciblée des bleus (−38 %), légère désaturation globale (−6 %), réchauffement très léger. Réglages dans `tools/grade-watercolor.swift`. Harmonisation et blason **validés par le PO le 2026-12-04** ; version « avant » supprimée.
- **Poids** : polices ≈ 124 Ko ; aquarelle du hero 57–135 Ko selon l'écran.
- **Aperçu local** : macOS refuse à un serveur lancé depuis l'application l'accès au dossier Documents ; l'aperçu se fait sur une copie du site hors de Documents, ou par le Terminal de l'utilisateur.

### Calendrier (D9, révisé le 2026-12-04)

Envoi des invitations avancé au **samedi 5 décembre 2026** (initialement mi-décembre). Date limite de réponse : **dimanche 20 décembre 2026** (confirmée). Le site reste modifiable après l'envoi sans changer le lien : seuls l'invitation, le formulaire de réponse et l'aperçu WhatsApp doivent être parfaits le 5.

| Dates | Étape |
|---|---|
| ven. 4 déc. | Lots 0 et 1 terminés ; lot 2 (page complète FR + EN) et lot 6 (RSVP) |
| sam. 5 déc., matin | Mise en place du tableur Google par le PO (≈ 10 min guidées), test de bout en bout, aperçu WhatsApp, recette rapide |
| **sam. 5 déc.** | **Envoi des invitations** |
| 6 → 20 déc. | Enrichissements sans renvoyer le lien : lieu du cocktail, écran d'ouverture animé, décompte + agenda, finitions |
| dim. 20 déc. 2026 | Date limite de réponse |
| sam. 23 janv. 2027 | Mariage ; le site passe en mode « souvenir » |

**Périmètre au 5 décembre (indispensable)** : hero (aquarelle, blason, prénoms), programme (mairie 11 h, arrivée 10 h 30 ; cocktail 13 h, lieu « communiqué prochainement »), lieu et accès, RSVP fonctionnel, sélecteur FR/EN, pied de page, aperçu WhatsApp/SMS.
**Livré si le temps le permet, sinon après l'envoi** : écran d'ouverture animé, décompte, ajout à l'agenda, animations de défilement.

**Points ouverts** : lieu du cocktail (à confirmer, ajout après l'envoi) ; nom de domaine (en réflexion — GitHub Pages redirige l'adresse github.io vers un domaine personnalisé ajouté plus tard, à vérifier au moment de l'ajout).

**RGPD** : une ligne discrète sous le bouton d'envoi du formulaire, sans case à cocher — « Vos réponses servent uniquement à l'organisation du mariage et seront supprimées ensuite. » (validé le 2026-12-04).

---

## Vérification (pour chaque lot)

- Aperçu local : `python3 -m http.server 8000 --directory site` puis ouverture dans le navigateur intégré (mobile 375 px et bureau).
- Après push : contrôle de l'URL GitHub Pages et de l'onglet Actions.
- Lots 3+ : test `prefers-reduced-motion`, navigation clavier, Lighthouse mobile.
- Avant lancement : checklist `docs/RECETTE.md`, recherche dans le dépôt de toute adresse e-mail/téléphone personnelle.
