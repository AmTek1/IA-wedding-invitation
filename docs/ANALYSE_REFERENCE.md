# Analyse de rétro-ingénierie — site d'invitation de référence

> **Objet** : analyse complète du site d'invitation de mariage « Ryme & Shehab — Marrakech 2026 », utilisé comme **référence d'inspiration** pour concevoir une invitation originale dans le projet `IA-wedding-invitation`.
>
> **Source analysée** : copie locale `~/Documents/GitHub/ryme-shehab-invite/` (site en ligne : `https://shehio.github.io/ryme-shehab-invite/`).
> **Date de l'analyse** : 4 décembre 2026.
> **Méthode** : lecture intégrale du code source local (aucune visite du site en ligne, aucun appel aux services externes, aucune modification du projet original).
>
> **À l'attention d'une future session Claude Code** : ce document est autonome. Il décrit tous les mécanismes, valeurs (couleurs, polices, durées, points de rupture) et défauts du site de référence. Il n'est pas nécessaire de réexaminer le projet original. Les références `index.html:NNN` renvoient aux lignes du fichier original si une vérification ponctuelle est un jour utile.
> ⚠️ Le projet original **n'a pas de licence** (voir §10) : ne copier **ni code verbatim, ni images, ni textes**. Réimplémenter les *techniques* de façon originale.

---

## Sommaire

1. [Résumé exécutif](#1-résumé-exécutif)
2. [Architecture technique et arborescence](#2-architecture-technique-et-arborescence)
3. [Technologies et dépendances](#3-technologies-et-dépendances)
4. [Design et expérience utilisateur](#4-design-et-expérience-utilisateur)
5. [Animations et transitions](#5-animations-et-transitions)
6. [Fonctionnalités et mécanismes techniques](#6-fonctionnalités-et-mécanismes-techniques)
7. [Services externes](#7-services-externes)
8. [Bonnes pratiques identifiées](#8-bonnes-pratiques-identifiées)
9. [Limites, bugs et axes d'amélioration](#9-limites-bugs-et-axes-damélioration)
10. [Licence et droits d'auteur](#10-licence-et-droits-dauteur)
11. [Recommandations pour le nouveau site](#11-recommandations-pour-le-nouveau-site)
12. [Annexes](#12-annexes)

---

## 1. Résumé exécutif

| Aspect | Constat |
|---|---|
| Type | Site **statique monopage**, **monofichier** (`index.html` ≈ 76 Ko, 1 766 lignes : HTML + CSS + JS intégrés) |
| Stack | HTML5 / CSS3 / JavaScript natif (« vanilla »). **Aucun framework, aucune dépendance npm, aucune compilation** |
| Hébergement | GitHub Pages, déployé par GitHub Actions à chaque `push` sur `main` |
| Langues | Anglais (défaut), français, arabe (RTL complet) — traduction **côté client** |
| Thèmes | Jour (sable/terracotta) et nuit (bleu désert/or), mémorisés en `localStorage` |
| Fonctionnalités | Hero photo, histoire, compte à rebours, programme en frise, lieu + tenue, formulaire RSVP, pied de page |
| RSVP | POST JSON vers **Formspree** ; repli `mailto:` |
| Point fort | Contenu centralisé dans un objet `CONFIG` + attributs `data-bind` ; soin typographique ; RTL soigné |
| Point faible majeur | **Poids : ≈ 26 Mo d'images PNG** (deux fonds de 9 Mo chacun) |
| Licence | **Aucune** → tous droits réservés |

---

## 2. Architecture technique et arborescence

### 2.1 Arborescence complète

```
ryme-shehab-invite/
├── index.html                      76 Ko   Tout le site (HTML + <style> + <script>)
├── README.md                        1 Ko   Présentation, aperçu local, édition, déploiement
├── .gitignore                              .DS_Store, node_modules/, .vercel, .env, .env.local, *.log
├── .github/
│   └── workflows/
│       └── pages.yml                       Déploiement GitHub Pages
└── assets/                         ≈ 26 Mo
    ├── morning.png     2752×1536   9,1 Mo  Fond du hero (thème jour)
    ├── night.png       2752×1536   9,2 Mo  Fond du hero (thème nuit)
    ├── invite-poster.png 1024×1384 2,1 Mo  Image Open Graph (aperçu réseaux sociaux)
    ├── attire.png      1563×1006   1,8 Mo  Illustration tenue (jour)
    ├── attire-night.png 1562×1007  1,9 Mo  Illustration tenue (nuit)
    ├── seal.png        1024×1024   1,7 Mo  Sceau du pied de page
    ├── schedule-welcome.png  420×315  145 Ko  Vignette programme n°1
    ├── schedule-ammaria.png  420×351  201 Ko  Vignette programme n°2
    ├── schedule-mida.png     420×353  138 Ko  Vignette programme n°3
    ├── schedule-feast.png    420×306  147 Ko  Vignette programme n°4
    └── schedule-finale.png   420×306  125 Ko  Vignette programme n°5
```

Les vignettes du programme sont des PNG **à fond transparent** (indispensable pour l'effet de masque monochrome du thème nuit, §6.2).

> Le dépôt local contient un historique de 52 commits (dernier : 10 juillet 2026, « Post-wedding tidy-up »). L'analyse s'appuie sur l'état final du code ; l'historique n'a pas été étudié en détail.

### 2.2 Organisation interne de `index.html`

| Lignes | Bloc | Rôle |
|---|---|---|
| 1–19 | `<head>` | meta, favicon SVG inline (croissant de lune), Open Graph, Twitter Card, `canonical`, préconnexion + feuille Google Fonts |
| 21–26 | Commentaire | Bandeau « CUSTOMIZE YOUR INVITATION » → renvoie vers `CONFIG` |
| 28–1085 | `<style>` | Tout le CSS (jetons, thèmes, composants, sections, responsive, reduced-motion) |
| 1087–1238 | `<body>` | Squelette HTML avec texte anglais par défaut et attributs `data-bind` |
| 1248–1325 | `CONFIG` | Tout le contenu (anglais) + réglages |
| 1333–1430 | `TRANSLATIONS` | Surcharges `fr` et `ar` |
| 1436–1543 | i18n | Résolution de la langue, `bindAll()`, `renderSchedule()`, `applyLang()`, menu |
| 1548–1561 | Thème | Bascule jour/nuit |
| 1566–1598 | Compte à rebours | |
| 1603–1613 | Révélation au défilement | `IntersectionObserver` |
| 1618–1690 | Canvas céleste | Étoiles / poussière dorée |
| 1697–1708 | Mouvement céleste | Parallaxe de la lune (inopérant, cf. §9) |
| 1719–1762 | RSVP | Envoi Formspree / mailto |

### 2.3 Modèle d'architecture

```
┌────────────────────────── index.html ───────────────────────────┐
│  HTML (squelette + texte EN par défaut + data-bind="clé")       │
│  CSS  (variables par thème : html[data-theme], html[lang], dir) │
│  JS   CONFIG (EN) ──┐                                           │
│       TRANSLATIONS ─┴─► getString(clé) ─► bindAll() ─► DOM      │
│       modules IIFE : langue | thème | countdown | reveal |      │
│                      canvas | rsvp                              │
└─────────────────────────────────────────────────────────────────┘
          │ état persistant : localStorage (rs-lang, rs-theme, rs-rsvp-log)
          │ réseau : Google Fonts, Formspree (POST), lien Google Maps
```

- **Pilotage par les données** : le contenu vit dans `CONFIG` ; le HTML ne fait que déclarer des emplacements (`data-bind`).
- **Pilotage par les attributs** : l'état visuel est porté par `<html data-theme="day|night" lang="en|fr|ar" dir="ltr|rtl">`. Le CSS réagit à ces attributs ; le JS ne manipule presque jamais de styles directement.
- **Modules JS** : chaque fonctionnalité est une IIFE (`(function nom(){ … })();`) indépendante, sans variables globales partagées hormis `CONFIG`, `TRANSLATIONS`, `currentLang`.

---

## 3. Technologies et dépendances

### 3.1 Langages et API du navigateur

| Catégorie | Utilisé | Usage |
|---|---|---|
| HTML5 | sémantique `header/main/section/article/footer`, `<form>`, `<canvas>` | Structure |
| CSS | Custom properties, `clamp()`, `color-mix(in srgb, …)`, `mask`/`-webkit-mask`, `backdrop-filter`, CSS Grid (`auto-fit`, `minmax`), `aspect-ratio`, `inset`, `place-items`, `font-variant-numeric: tabular-nums`, `@keyframes`, `@media (prefers-reduced-motion)` | Mise en page, thèmes, effets |
| JS | ES2018+ : fonctions fléchées, gabarits, `async/await`, décomposition, `Object.fromEntries`, `??`-like via `!= null` | Logique |
| API Web | `IntersectionObserver`, Canvas 2D, `requestAnimationFrame`, `localStorage`, `URLSearchParams`, `FormData`, `fetch`, `matchMedia`, `getComputedStyle`, `navigator.language` | |

**Compatibilité implicite** : navigateurs récents (≈ 2023+) à cause de `color-mix()`. Pas de polyfill, pas de préfixes hormis `-webkit-backdrop-filter` et `-webkit-mask`.

### 3.2 Dépendances externes

| Dépendance | Type | Licence | Chargement |
|---|---|---|---|
| Google Fonts (6 familles, voir §4.3) | CSS + fichiers de police | SIL Open Font License | `<link>` vers `fonts.googleapis.com`, `display=swap`, `preconnect` |
| Formspree | API de formulaire SaaS | Conditions commerciales Formspree | `fetch` POST au moment de l'envoi |
| Google Maps | Lien sortant | — | `<a target="_blank" rel="noopener">` |
| GitHub Actions : `actions/checkout@v4`, `configure-pages@v5`, `upload-pages-artifact@v3`, `deploy-pages@v4` | CI/CD | MIT | Côté GitHub uniquement |

**Aucune** bibliothèque JS (ni jQuery, ni GSAP, ni framework), **aucun** gestionnaire de paquets, **aucun** outil de build.

---

## 4. Design et expérience utilisateur

### 4.1 Concept

Mariage marocain à Marrakech, narration **« du crépuscule à l'aube »**. Toute l'identité repose sur un **diptyque jour / nuit** : sable, miel et terracotta le jour ; bleu nuit du désert, violet profond et or de lanterne la nuit. Esthétique « faire-part de luxe » : italiques didones, écriture manuscrite, petites capitales très espacées, ornements fins (✦), cartes en verre dépoli.

### 4.2 Palette (jetons CSS)

Variables définies sur `html[data-theme="day"]` et `html[data-theme="night"]` (`index.html:82-119`) :

| Jeton | Rôle | Jour | Nuit |
|---|---|---|---|
| `--bg-0` | fond clair | `#FDE7C9` | `#0A0F1F` |
| `--bg-1` | fond moyen | `#F7C08A` | `#141B36` |
| `--bg-2` | fond profond | `#E4824F` | `#2A2255` |
| `--sky-a` | haut du dégradé de page | `#FFE1B3` | `#0A0F1F` |
| `--sky-b` | bas du dégradé de page | `#F4A261` | `#2A2255` |
| `--ink` | texte principal | `#2A1810` | `#F7EFD8` |
| `--ink-soft` | texte secondaire | `#5C3A21` | `#CDB890` |
| `--accent` | accent (titres, boutons, chiffres) | `#B85C2B` | `#F5C45E` |
| `--gold` | or (ombres) | `#C79658` | `#F5C45E` |
| `--card` | fond des cartes (translucide) | `rgba(255,248,236,.78)` | `rgba(20,27,54,.58)` |
| `--card-border` | bordure des cartes | `rgba(184,92,43,.22)` | `rgba(245,196,94,.26)` |
| `--divider` | filets | `rgba(42,24,16,.18)` | `rgba(245,239,216,.16)` |
| `--celestial` | dégradé du disque soleil/lune | radial `#FFF3C4→#FFC857→#E4824F` | radial `#F5E8C3→#E8D4A0→#C9AD75` |
| `--celestial-glow` | halo | `0 0 80px 30px rgba(255,200,87,.55)` | `0 0 100px 40px rgba(245,232,195,.35)` |
| `--star-opacity` | lu par le canvas | `0` | `1` |
| `--dust-opacity` | lu par le canvas | `0.65` | `0` |

Couleurs « en dur » hors jetons :
- Ligne de la frise : dégradé vertical `#F4A261 → #C65D32 (30 %) → #6A3F6A (60 %) → #1E1B4B`, opacité 0,55 (symbolise le passage du jour à la nuit).
- Étoiles du canvas : `#F7EFD8` ; poussière : `#C79658`.
- `theme-color` (barre du navigateur mobile) : `#F4A261`. Favicon : croissant `#F5C45E`.

Jetons globaux (`:root`) :
```
--ease:        cubic-bezier(0.22, 1, 0.36, 1)    /* sortie douce « expo-out » */
--ease-in-out: cubic-bezier(0.65, 0, 0.35, 1)
--shell-max:   1200px
--gutter:      clamp(1.5rem, 4vw, 3rem)          /* 1.25rem sous 640px */
```

### 4.3 Typographie

| Rôle | Police (Latin) | Police (arabe) | Style |
|---|---|---|---|
| `--font-display` (titres, histoire, chiffres) | Cormorant Garamond → Playfair Display → Georgia | Amiri | 300, souvent *italique* |
| Prénoms (`.couple`) | Playfair Display (substitut libre du Didot) | Amiri, non italique | 400 *italique*, `clamp(2.55rem, 8.25vw, 6rem)`, interligne 0,95 |
| `--font-script` (« & », signature) | Great Vibes | Amiri | 400 |
| `--font-body` (texte, étiquettes, boutons) | Josefin Sans | Markazi Text → Amiri | 300 ; étiquettes en MAJUSCULES, `letter-spacing` 0,3–0,5em, 0,66–0,82rem |

Graisses chargées : Cormorant 300/400/500/600 + italiques 300/400 ; Playfair 400/500 + italiques ; Great Vibes ; Josefin 200/300/400/500 ; Amiri 400/700 + italique ; Markazi 400/500/600.

Réglages typographiques remarquables :
- `body` : graisse 300, interligne 1,65, `letter-spacing: 0.015em`.
- Date du hero : `letter-spacing: 0.5em` + `text-indent: 0.5em` (compense l'espace final pour garder le centrage optique).
- Chiffres : `font-variant-numeric: tabular-nums` (les chiffres ne « sautent » pas pendant le décompte).
- **Arabe** : suppression de `letter-spacing` et `text-transform` (cassent les ligatures), interligne 1,85, tailles relevées de ~15–40 % sur les petits textes (les glyphes arabes paraissent plus petits à taille égale), aucun italique.

### 4.4 Composants visuels récurrents

| Composant | Description |
|---|---|
| Carte « verre dépoli » | fond `--card` + `backdrop-filter: blur(10px)` + bordure 1px `--card-border` + `border-radius: 6px` ; survol `translateY(-4px)` |
| Surtitre de section (`.section-eyebrow`) | petites capitales espacées couleur `--accent`, centré |
| Titre de section | display, 300, italique, `clamp(2.4rem, 5vw, 3.6rem)` |
| Séparateur | deux filets 1px (opacité 0,5) encadrant « ✦ » (pivoté à 45°), largeur max 280px |
| Bouton | pilule (`border-radius: 999px`), majuscules espacées ; plein `--accent`, survol → transparent + texte `--accent` + `translateY(-2px)` |
| Boutons flottants | ronds 58px (38px mobile), verre dépoli, en haut à droite (à gauche en RTL) |
| Pastille de langue | badge « EN/FR/AR » sur le bouton globe |

### 4.5 Parcours utilisateur

1. **Arrivée** : hero plein écran, photo de monument marocain (jour ou nuit), apparition en cascade du texte d'invitation → prénoms → date → lieu → indicateur « Scroll » qui oscille.
2. **Défilement** : chaque section apparaît en fondu léger.
3. **Émotion** → **information** → **action** : histoire, décompte (urgence douce), programme illustré, lieu + lien carte, code vestimentaire, puis formulaire RSVP avec date limite.
4. **Clôture** : sceau, signature manuscrite, date.
5. Contrôles permanents : langue et thème en haut de l'écran.

Le site est **centré, vertical, une seule colonne** de lecture (largeur utile 480–900px selon la section), très aéré (`padding` de section `clamp(5rem, 10vh, 8rem)`).

---

## 5. Animations et transitions

### 5.1 Chronologie d'entrée du hero (CSS pur)

Tous les éléments partent de `opacity: 0` et jouent `@keyframes fadeUp` (de `translateY(24px), opacity 0` à `translateY(0), opacity 1`) avec `animation-fill-mode: forwards` :

| Élément | Durée | Délai |
|---|---|---|
| Texte d'invitation (`.eyebrow`) | 1200 ms | 400 ms |
| Prénoms (`.couple`) | 1400 ms | 600 ms |
| Date | 1200 ms | 900 ms |
| Lieu | 1200 ms | 1100 ms |
| Bouton primaire (non utilisé) | 1200 ms | 1300 ms |
| Indicateur « Scroll » | 1200 ms (`scrollCueIn`) puis `bob` 2,4 s infini | 1600 ms / 2800 ms |

Courbe : `--ease` (`cubic-bezier(0.22, 1, 0.36, 1)`).

### 5.2 Révélation au défilement

- CSS : `.reveal { opacity:0; transform:translateY(16px); transition: 450ms var(--ease) }` → `.reveal.shown { opacity:1; transform:none }`.
- JS : un `IntersectionObserver` (`threshold: 0.05`, `rootMargin: '0px 0px 80px 0px'`, donc déclenchement légèrement **avant** l'entrée à l'écran) ajoute `.shown` puis cesse d'observer l'élément (animation jouée une seule fois).
- Cascade prévue pour le programme : `transition-delay: calc(var(--i) * 70ms)` avec `--i` = index de l'étape ; vignettes décalées de +80 ms avec légère rotation. **Inopérante** (cf. §9.2).

### 5.3 Animations continues

| Animation | Technique | Détail |
|---|---|---|
| Points de la frise | `@keyframes dotPulse` 3,2 s infini | halo `box-shadow` qui grandit 12px→24px ; décalage 0,4 s par étape (`nth-child`) |
| Indicateur « Scroll » | `@keyframes bob` 2,4 s | va-et-vient vertical de 8px ; filet vertical de 38px dessiné en `::before` |
| Ciel (canvas) | `requestAnimationFrame` | voir §6.6 |

### 5.4 Transitions de thème

| Élément | Propriété | Durée |
|---|---|---|
| Photos du hero (2 couches superposées) | `opacity` (fondu enchaîné), `filter` | 1200 ms `--ease-in-out` |
| Voile dégradé sur le hero (`::after`) | `background` | 1200 ms |
| Halo d'horizon (`.horizon`) | `background` | 1200 ms |
| `body` | `background` 1200 ms, `color` 800 ms | — |
| Cartes, boutons | `background`, `border-color` | 800 ms |

> En pratique, les **dégradés** ne s'interpolent pas en CSS : seuls les fondus d'opacité et les couleurs unies s'animent réellement. Le fond de page change donc instantanément.

### 5.5 Micro-interactions au survol

- Bouton thème : `rotate(25deg) scale(1.05)` ; bouton langue : `rotate(-12deg) scale(1.05)` (600 ms).
- Cases du décompte et cartes : `translateY(-4px)`.
- Vignettes du programme : `rotate(-1.2deg) translateY(-3px) scale(1.03)` (700 ms).
- Lien carte : opacité 0,7.

### 5.6 Mouvement réduit

`@media (prefers-reduced-motion: reduce)` ramène toutes les durées d'animation et de transition à `0.01ms` et une seule itération ; le JS n'anime pas le canvas si `matchMedia('(prefers-reduced-motion: reduce)')` est vrai.

---

## 6. Fonctionnalités et mécanismes techniques

### 6.1 Contenu piloté par la configuration (`CONFIG` + `data-bind`)

**Schéma de l'objet `CONFIG`** (clés, toutes des chaînes sauf mention) :

| Groupe | Clés |
|---|---|
| Couple | `partnerA`, `partnerB`, `coupleSeparator` (`'&'` ; espace en arabe) |
| Dates | `eventDateISO` (ex. `'2026-05-30T17:00:00+01:00'`, pilote le décompte), `displayDate` (hero), `venueDate` (forme longue) |
| Lieu | `venueName`, `venueAddress`, `mapsUrl`, `mapLabel` |
| Hero | `heroEyebrow`, `heroLocation`, `ctaRsvp` (inutilisé), `scrollCue` |
| Histoire | `storyEyebrow`, `storyTitle`, `storyText` |
| Programme | `scheduleEyebrow`, `scheduleTitle`, `schedule` (**tableau** d'objets `{ time, title, desc, thumb }`) |
| Décompte | `cdDaysLabel`, `cdHoursLabel`, `cdMinutesLabel`, `cdSecondsLabel`, `cdPassedText` |
| Détails | `detailsEyebrow`, `detailsTitle`, `venueHeading`, `attireHeading`, `attireBodyWomen`, `attireBodyMen` |
| RSVP | `rsvpEyebrow`, `rsvpTitle`, `rsvpDeadline`, `rsvpEndpoint` (URL Formspree), `rsvpEmail` (repli), `rsvpNameLabel`, `rsvpNamePlaceholder`, `rsvpAttendLabel`, `rsvpSelectPlaceholder`, `rsvpAttendYes`, `rsvpAttendNo`, `rsvpGuestsLabel`, `rsvpMessageLabel`, `rsvpMessagePlaceholder`, `rsvpSubmit`, `rsvpSuccess` |
| Pied | `footerLine` |
| Thème | `defaultTheme` (`'day'` \| `'night'`) |

**Liaison au DOM** :
- `data-bind="cle"` → `el.textContent = getString('cle')`.
- `data-bind-attr="placeholder:cle1,title:cle2"` → `el.setAttribute(attr, getString(cle))`.
- Cas spéciaux codés en dur : `#mapLink.href = CONFIG.mapsUrl`, signature du pied (`#footerSig`) et `document.title` reconstruits à partir des prénoms et du séparateur.
- Le programme est généré par `renderSchedule()` via un gabarit HTML injecté en `innerHTML`.

### 6.2 Thème jour / nuit

1. Au chargement : `data-theme` = valeur de `localStorage['rs-theme']`, sinon `CONFIG.defaultTheme` (`night`). Le HTML part déjà de `data-theme="night"`, ce qui évite un flash pour le cas par défaut.
2. Clic sur `#themeToggle` : bascule `day ↔ night`, enregistre dans `localStorage`.
3. Le CSS fait le reste :
   - variables de couleur redéfinies (§4.2) ;
   - icône soleil/lune alternée par `display` ;
   - photos du hero en fondu croisé ;
   - illustration de tenue : deux `<img>` (jour/nuit), une seule visible ;
   - **vignettes monochromes la nuit** : chaque étape contient un `<img>` (jour) **et** un `<span>` dont `background-color: var(--ink-soft)` est découpé par `mask-image: var(--thumb)` (la vignette PNG transparente sert de pochoir). La nuit, l'`<img>` est masqué et le `<span>` affiché → silhouette dorée qui suit automatiquement la palette ;
   - ombres portées dorées plus intenses la nuit.
4. Le canvas lit `--star-opacity` / `--dust-opacity` à chaque image pour savoir quoi dessiner.

Non géré : préférence système `prefers-color-scheme`.

### 6.3 Internationalisation (EN / FR / AR)

**Ordre de résolution de la langue** :
```
?lang=xx dans l'URL (et enregistrée)  >  localStorage['rs-lang']  >  navigator.language  >  'en'
```
Langues acceptées : `['en','fr','ar']`.

**Résolution d'une chaîne** : `TRANSLATIONS[langue][clé]` si défini, sinon `CONFIG[clé]` (anglais = langue de repli). Le programme est remplacé **en bloc** (tableau complet par langue).

**`applyLang(lang)`** : met à jour `<html lang>` et `<html dir>` (`rtl` pour l'arabe), enregistre le choix, relance `bindAll()` et `renderSchedule()`, met à jour la pastille et `aria-selected` du menu.

**Menu de langue** : bouton globe (`aria-haspopup="menu"`, `aria-expanded`) ; menu `role="menu"` avec `button[data-lang]` ; fermeture au clic extérieur et à `Échap`.

**Spécificités arabes** :
- prénoms en arabe, second prénom préfixé de « و » (« et ») et séparateur réduit à une espace ;
- chiffres arabes orientaux (`٣٠`, `١٧:٠٠`) saisis directement dans les traductions ;
- mise en miroir : boutons flottants à gauche, menu ouvert vers la droite, ligne de la frise à droite, alignements inversés ;
- polices Amiri / Markazi Text, pas d'italique, pas de majuscules/espacement.

Noms propres latins (lieu) conservés tels quels dans toutes les langues.

### 6.4 Compte à rebours

1. `target = new Date(CONFIG.eventDateISO).getTime()` — date ISO **avec décalage horaire explicite** (`+01:00`), donc correcte quel que soit le fuseau du visiteur.
2. `tick()` toutes les 1000 ms (`setInterval`) : `diff = target − Date.now()`
   - jours = `floor(diff / 86 400 000)`
   - heures = `floor(diff / 3 600 000) % 24`
   - minutes = `floor(diff / 60 000) % 60`
   - secondes = `floor(diff / 1000) % 60`
   - affichage sur 2 chiffres (`padStart(2,'0')`).
3. Si `diff ≤ 0` : ajout de la classe `.past` sur la section → la grille est masquée et un message localisé (`cdPassedText`) s'affiche ; l'intervalle est arrêté. L'intervalle n'est même pas créé si la date est déjà passée.

Présentation : grille de 4 cases égales (`repeat(4, minmax(0,1fr))`), y compris sur mobile.

### 6.5 Programme (frise chronologique)

- Grille par étape : `80px | 1.5rem | 1fr` → heure (alignée à droite) | point lumineux | corps.
- Corps : `minmax(110px,140px) | 1fr` → vignette | titre + description.
- Ligne verticale en `::before` du conteneur, positionnée par calcul (`left: calc(80px + 1.5rem)`), miroir en RTL.
- Mobile : colonnes `50px | 1rem | 1fr`, point centré sur la ligne, vignette 90–110px.
- 5 étapes horaires de 17:00 à 00:00 (accueil, deux entrées traditionnelles, dîner, final).

### 6.6 Ciel animé (canvas)

- `<canvas id="celestial">` en `position: fixed`, plein écran, `z-index: 0`, `pointer-events: none`, `aria-hidden`.
- Résolution adaptée à l'écran : `DPR = min(devicePixelRatio, 2)` ; recalculée sur `resize`.
- **160 étoiles** (dans les 85 % supérieurs de l'écran) : rayon 0,25–1,65 px, scintillement `alpha = 0.55 + 0.45·sin(t/900·vitesse + phase)`.
- **60 grains de poussière** : montent lentement (`vy` −0,1 à −0,4), dérive horizontale aléatoire, réapparaissent en bas quand ils sortent en haut ; alpha = `dustOpacity × 0.55`.
- Boucle `requestAnimationFrame` permanente ; ne démarre pas si mouvement réduit.
- Superposition : canvas (z 0) → halo d'horizon `.horizon` (z 1, ellipse radiale `color-mix(--accent 18%)` en bas d'écran) → contenu (z 2) → boutons (z 50).

### 6.7 Hero

- `min-height: 100vh`, contenu centré horizontalement, calé en haut (`place-items: start center`).
- Deux calques de fond (`.hero-bg-layer.morning` / `.night`) en `background-size: cover`, `background-position: center 30%`, légèrement agrandis (`scale(1.06)`), filtres différents (nuit : désaturée et assombrie `brightness(.8)`).
- Voile dégradé (`::after`) mélangeant `--sky-a` / `--sky-b` à 18 → 28 → 55 % pour garantir la lisibilité du texte sur la photo.
- Prénoms en `<h1>` : `<span class="name">` + `<span class="amp">` (« & » en Great Vibes couleur `--accent`, marges 0,4em).

### 6.8 Formulaire RSVP

Champs : `name` (texte, requis), `attending` (`select` : `''`/`yes`/`no`, requis), `guests` (nombre 1–10, défaut 1), `message` (texte libre optionnel). Attribut `novalidate` (validation native désactivée).

Flux à l'envoi :
1. `preventDefault()` ; `Object.fromEntries(new FormData(form))`.
2. Si `name` ou `attending` vide → abandon **silencieux** (aucun message).
3. Copie locale dans `localStorage['rs-rsvp-log']` (tableau + horodatage ISO), dans un `try/catch`.
4. Si `CONFIG.rsvpEndpoint` défini → `fetch(POST, JSON, headers Accept/Content-Type: application/json)` ; succès → formulaire masqué, message `.rsvp-success` affiché (animation `fadeUp`) ; échec → `alert()` invitant à écrire à l'adresse e-mail.
5. Sinon → `location.href = 'mailto:…?subject=…&body=…'` (texte encodé avec `encodeURIComponent`) puis message de succès.

### 6.9 Référencement et partage

- `<title>`, `meta description`, `canonical`, Open Graph (`og:type/title/description/url/image`), `twitter:card = summary_large_image` — tous **en anglais** et statiques.
- `document.title` est réécrit en JS selon la langue (invisible pour les aperçus de partage).
- Favicon SVG inline encodé en data-URI (aucun fichier).

### 6.10 Responsive

| Technique | Application |
|---|---|
| Typographie fluide `clamp()` | titres, prénoms, date, chiffres, marges |
| Grilles auto-adaptatives | cartes détails `repeat(auto-fit, minmax(300px,1fr))` |
| Point de rupture unique | `@media (max-width: 640px)` |
| `viewport` | `width=device-width, initial-scale=1, maximum-scale=5` (zoom autorisé) |

Sous 640px : gouttière 1,25rem ; sections 3,5rem de marge ; hero avec marge haute dépendant de la langue (`clamp(7rem,17vh,10rem)` en EN/FR pour dégager le dôme de la photo) ; boutons flottants 38px ; décompte compacté ; programme et cartes resserrés ; fond `center top` sans agrandissement.

### 6.11 Déploiement (GitHub Pages)

Fichier `.github/workflows/pages.yml` :
- Déclencheurs : `push` sur `main` + lancement manuel (`workflow_dispatch`).
- Permissions : `contents: read`, `pages: write`, `id-token: write`.
- `concurrency: { group: pages, cancel-in-progress: true }` (un nouveau push annule le déploiement en cours).
- Job unique `deploy` sur `ubuntu-latest`, environnement `github-pages` :
  `checkout@v4` → `configure-pages@v5` → `upload-pages-artifact@v3` (`path: '.'`, **tout le dépôt**) → `deploy-pages@v4`.
- Prérequis côté dépôt : *Settings → Pages → Build and deployment → Source : GitHub Actions*.
- Aperçu local : `python3 -m http.server 8000`.

---

## 7. Services externes

| Service | Rôle | Données transmises | Moment | Remarques |
|---|---|---|---|---|
| **Google Fonts** (`fonts.googleapis.com`, `fonts.gstatic.com`) | Polices | Adresse IP, user-agent, page d'origine du visiteur | À chaque visite | Problème RGPD potentiel (jurisprudence allemande LG München 2022) → préférer l'auto-hébergement |
| **Formspree** (`formspree.io/f/<id>`) | Réception du RSVP → e-mail | Nom, présence, nb d'invités, message, IP | À l'envoi du formulaire | Identifiant public dans le code ; quota mensuel limité en offre gratuite ; anti-spam configurable côté Formspree mais rien côté page |
| **Client de messagerie** (`mailto:`) | Repli RSVP | Contenu pré-rempli | Si pas d'endpoint | Dépend de l'appareil de l'invité ; aucune garantie d'envoi |
| **Google Maps** | Itinéraire | Aucune (simple lien) | Au clic | `rel="noopener"` présent |
| **GitHub Pages / Actions** | Hébergement, CI/CD | Journaux d'accès GitHub | — | HTTPS automatique |
| `localStorage` (navigateur de l'invité) | Préférences + copie des RSVP | `rs-lang`, `rs-theme`, `rs-rsvp-log` | — | Local à l'appareil, jamais transmis |

---

## 8. Bonnes pratiques identifiées

1. **Séparation contenu / présentation** : un seul objet de configuration, attributs `data-bind` déclaratifs ; modifier le texte ne nécessite pas de toucher au HTML.
2. **Thèmes par variables CSS** sur un attribut racine : un seul point de bascule, aucun style manipulé en JS.
3. **Repli de traduction** sur la langue de base : une traduction incomplète ne casse rien.
4. **Langue partageable par URL** (`?lang=fr`) et mémorisée.
5. **RTL traité sérieusement** : `dir="rtl"`, miroir de l'interface, polices dédiées, suppression des espacements/majuscules qui cassent l'arabe, tailles réajustées.
6. **Date de l'événement avec fuseau horaire explicite** ; état « après l'événement » prévu (le site devient un souvenir).
7. **Animations déclenchées par classe**, `IntersectionObserver` désabonné après usage (pas de calcul au défilement).
8. **Respect de `prefers-reduced-motion`** en CSS et en JS.
9. **Canvas « retina » plafonné** (`DPR ≤ 2`) pour limiter le coût.
10. **Masque CSS** pour recolorer des illustrations selon le thème sans dupliquer les fichiers.
11. **Chiffres tabulaires** pour un décompte stable.
12. **Typographie fluide** (`clamp`) et grilles `auto-fit` : peu de media queries.
13. **Accessibilité de base** : `aria-label`, `aria-hidden` sur le décoratif, `role="status"` sur le message de succès, `<label for>`, `autocomplete="name"`, fermeture du menu à Échap, zoom non bloqué.
14. **Déploiement continu** sans configuration serveur, avec `concurrency`.
15. **Code abondamment commenté**, sections balisées, bandeau d'instructions pour l'édition.
16. **Liens externes** en `rel="noopener"`.

---

## 9. Limites, bugs et axes d'amélioration

### 9.1 Performances (priorité haute)

| Problème | Impact | Correction |
|---|---|---|
| ≈ 26 Mo d'images PNG ; fonds de 9 Mo en 2752×1536 | Chargement de plusieurs secondes en 4G, consommation de données | AVIF/WebP, plusieurs tailles (`srcset`/`image-set()`), viser < 250 Ko par fond |
| Les **deux** variantes jour/nuit (fonds, tenue) sont toujours téléchargées | Poids doublé | Charger la variante du thème actif, précharger l'autre en différé |
| `seal.png` 1024² affiché en 90px ; vignettes 420px affichées en 140px | Gaspillage | Redimensionner à 2× la taille affichée |
| 6 familles de polices, ~25 fichiers | Requêtes et poids | 2–3 familles, sous-ensembles, `woff2` auto-hébergés, `preload` de la police du hero |
| Canvas : `getComputedStyle` appelé à chaque image (60×/s) ; boucle infinie même onglet caché ou à l'arrêt | CPU / batterie | Lire les valeurs au changement de thème ; arrêter la boucle si rien à dessiner ou si `document.hidden` |
| Pas de `width`/`height` sur les `<img>` | Décalages de mise en page (CLS) | Toujours indiquer les dimensions |

### 9.2 Bugs et code mort

| # | Constat | Conséquence |
|---|---|---|
| B1 | `.celestial-body` (disque soleil/lune avec masque en croissant) est entièrement stylé mais **absent du HTML** | Pas de lune ; la boucle `celestialMotion` (parallaxe + flottement) sort immédiatement |
| B2 | `renderSchedule()` génère les étapes avec `class="reveal shown"` | La cascade d'apparition (70 ms/étape) ne se joue jamais |
| B3 | Styles `.btn`, `.btn.primary` et clé `ctaRsvp` inutilisés | Code mort (bouton RSVP du hero retiré) |
| B4 | Transition CSS sur des dégradés (`body`, `.horizon`, voile du hero) | Changement brutal, pas de fondu |
| B5 | Envoi RSVP avec champ requis vide : retour silencieux | L'invité ne comprend pas pourquoi rien ne se passe |
| B6 | `guests` non validé côté JS (`novalidate`) | Valeurs aberrantes possibles (0, négatif, 99) |
| B7 | Mode `mailto:` : succès affiché même si l'invité n'envoie jamais l'e-mail | Faux positif |
| B8 | `aria-selected` sur des `menuitem` | Attribut ARIA invalide pour ce rôle |
| B9 | `--bg-0/1/2` et `--divider` définis mais peu ou pas utilisés | Jetons morts |
| B10 | `setInterval` du décompte continue onglet caché | Mineur |

### 9.3 Sécurité et vie privée

- `innerHTML` avec données de configuration (programme, signature) : sans risque tant que le contenu est écrit par le propriétaire, mais mauvaise pratique (un futur contenu dynamique deviendrait une faille XSS) → `textContent` / `createElement`.
- **Adresse e-mail personnelle en clair** dans le code et dans l'`alert()` → collecte par des robots de spam.
- Identifiant Formspree public sans protection côté page : envoi de faux RSVP possible (pas de champ piège, pas de captcha, pas de limitation).
- Aucune mention d'information sur les données personnelles collectées (RGPD pour des invités en Europe).
- Pas de `Content-Security-Policy` (impossible en en-tête sur GitHub Pages, possible en `<meta>`).

### 9.4 Responsive et compatibilité

- `100vh` sur mobile (barre d'adresse dynamique) → préférer `100svh`/`100dvh`.
- `background-attachment: fixed` ignoré par iOS Safari.
- Un seul point de rupture ; nombreuses surcharges par langue (`html[lang="ar"] …`, `html[lang="en"] .hero`) → CSS fragile.
- `color-mix()` sans repli → couleurs manquantes sur navigateurs anciens.
- Propriétés physiques (`left`/`right`, `margin-left`, `text-align: right`) dupliquées pour le RTL → les **propriétés logiques** (`inset-inline-start`, `margin-inline-start`, `text-align: end`) supprimeraient ces doublons.

### 9.5 Internationalisation et référencement

- Traduction uniquement côté client : moteurs de recherche et aperçus de partage voient seulement l'anglais ; pas de `hreflang`.
- Dates et nombres traduits à la main au lieu de l'API `Intl`.
- Sans JavaScript, le programme est vide et la langue reste l'anglais (pas de `<noscript>`).

### 9.6 Accessibilité

- Bouton de thème sans `aria-pressed` ni libellé dynamique.
- Menu de langue sans navigation aux flèches ni gestion du focus.
- `outline: none` au focus des champs (remplacé par une bordure, mais pas d'indicateur pour les autres contrôles).
- Contrastes à vérifier sur les textes `--ink-soft` posés sur la photo du hero.

### 9.7 Maintenabilité

- Fichier unique de 1 766 lignes ; pas de tests ; pas de linter/formatter ; pas de licence.

---

## 10. Licence et droits d'auteur

| Élément | Statut | Réutilisation |
|---|---|---|
| Code (`index.html`, workflow) | **Aucun fichier `LICENSE`** → droit d'auteur par défaut, tous droits réservés (Convention de Berne). Les CGU de GitHub autorisent seulement la consultation et le fork *sur GitHub* | ❌ Pas de copie verbatim. ✅ Réécriture originale des techniques (idées et méthodes ne sont pas protégées) |
| Photos et illustrations (`assets/`) | Créations du couple ou de tiers, statut inconnu | ❌ Interdit |
| Textes (invitation, histoire, programme, traductions) | Œuvres du couple | ❌ Interdit |
| Données personnelles (prénoms, e-mail, identifiant Formspree, lien Maps, lieu) | Données personnelles | ❌ Interdit, et à ne jamais réutiliser |
| Polices Google (Cormorant Garamond, Playfair Display, Great Vibes, Josefin Sans, Amiri, Markazi Text) | SIL Open Font License 1.1 | ✅ Libre, auto-hébergement autorisé |
| Techniques web (variables CSS, `data-bind`, `IntersectionObserver`, canvas, masques…) | Pratiques standard | ✅ Libre |
| Actions GitHub officielles | MIT | ✅ Libre |

**Conduite à tenir** : s'inspirer de la *structure*, de l'*ambiance* et des *mécanismes*, mais produire son propre code, ses propres textes, sa propre palette et ses propres visuels. Pour copier du code tel quel, demander l'autorisation écrite de l'auteur (par exemple via une *issue* sur le dépôt `shehio/ryme-shehab-invite`). Ajouter une licence explicite au nouveau projet (MIT pour le code ; contenus et photos en « tous droits réservés »).

---

## 11. Recommandations pour le nouveau site

### 11.1 Principes

1. Garder l'esprit **statique, sans serveur, gratuit** (GitHub Pages).
2. **Débutant d'abord** : HTML/CSS/JS natifs, découpés en fichiers, modules ES (`<script type="module">`), sans compilation. Astro reste une évolution possible (pages statiques par langue, optimisation d'images intégrée) une fois les bases acquises.
3. **Contenu dans des fichiers de données** (JSON), jamais dans le code.
4. **Amélioration progressive** : tout le contenu de la langue principale est lisible sans JavaScript.
5. **Budget de performance** : page complète < 1,5 Mo, hero visible < 2 s en 4G.
6. **Identité visuelle propre** (palette, polices, illustrations) : ne pas reproduire celle de la référence.

### 11.2 Arborescence cible proposée

```
IA-wedding-invitation/
├── index.html
├── css/
│   ├── tokens.css        variables : couleurs (2 thèmes), polices, espacements, courbes
│   ├── base.css          reset, typographie, utilitaires
│   ├── components.css    boutons, cartes, séparateurs, menu
│   └── sections.css      hero, histoire, décompte, programme, infos, rsvp, pied
├── js/
│   ├── main.js           point d'entrée, importe les modules
│   ├── i18n.js           chargement JSON, data-i18n, Intl, dir
│   ├── theme.js          préférence > système > horaire, View Transitions
│   ├── countdown.js      décompte + bouton « ajouter à l'agenda » (.ics)
│   ├── reveal.js         IntersectionObserver
│   ├── sky.js            canvas optimisé (optionnel)
│   └── rsvp.js           validation, honeypot, envoi, états
├── content/
│   ├── config.json       date ISO, lieu, URL carte, endpoint, réglages
│   ├── fr.json           langue principale
│   ├── en.json
│   └── ar.json           (si pertinent)
├── assets/
│   ├── img/              AVIF + WebP, 2–3 tailles chacune
│   └── fonts/            woff2 auto-hébergés (OFL)
├── docs/
│   └── ANALYSE_REFERENCE.md
├── .github/workflows/pages.yml
├── LICENSE
└── README.md
```

### 11.3 Tableau de correspondance : fonctionnalité → implémentation améliorée

| Fonctionnalité | Référence | Recommandation |
|---|---|---|
| Contenu | `CONFIG` JS + `data-bind` | JSON par langue + attribut `data-i18n="section.cle"` (clés hiérarchiques) ; contenu de la langue principale aussi écrit dans le HTML |
| Langues | Client, `?lang=` | Conserver `?lang=` + `localStorage` + `navigator.languages` ; `Intl.DateTimeFormat`/`NumberFormat` pour dates et chiffres ; `hreflang` ; à terme une page statique par langue (`/fr/`, `/en/`) |
| RTL | Surcharges `left/right` | Propriétés CSS logiques (`margin-inline`, `inset-inline-start`, `text-align: start`) → miroir automatique |
| Thème | `localStorage` > défaut | `localStorage` > `prefers-color-scheme` > option : thème selon l'heure au lieu du mariage (`Intl` + fuseau IANA) ; petit script **bloquant dans le `<head>`** pour éviter le flash ; `aria-pressed` ; fondu global via `document.startViewTransition()` |
| Fond du hero | 2 PNG 9 Mo | `<picture>` AVIF/WebP avec `srcset`, `fetchpriority="high"` pour le thème actif, autre variante chargée après `load` |
| Dégradés animés | Non animés | `@property --sky-a { syntax: '<color>' … }` pour rendre les couleurs interpolables, ou fondu de deux calques |
| Apparition au défilement | IO + classes | Idem, en corrigeant la cascade ; option CSS pure `animation-timeline: view()` avec repli |
| Ciel animé | rAF permanent | Lire les variables une fois ; pause si `document.hidden` ou thème sans particules ; nombre de particules proportionnel à la surface |
| Décompte | `setInterval` | Idem + pause onglet caché + libellés via `Intl.PluralRules` (« 1 jour » / « 2 jours ») + bouton **Ajouter à l'agenda** (fichier `.ics` généré en JS + lien Google Agenda) + état « jour J » et « après » |
| Programme | `innerHTML` | `<template>` HTML cloné + `textContent` ; `<ol>` sémantique ; `<time datetime="…">` |
| RSVP | Formspree, validation minimale | Voir §11.4 |
| Carte | Lien Google Maps | Lien + adresse copiable ; éviter l'`<iframe>` Maps (poids, cookies) ou la charger au clic |
| Polices | Google Fonts, 6 familles | 2–3 familles auto-hébergées, `font-display: swap`, `preload` |
| SEO / partage | OG anglais | OG dans la langue principale, image OG 1200×630 optimisée (< 300 Ko) |
| Accessibilité | Correcte | Menu langue en groupe de boutons radio ou `<select>` stylé, focus visible, contrastes AA, `lang` sur les fragments multilingues |
| Hors ligne | — | Option PWA (manifest + service worker simple) |

### 11.4 RSVP recommandé

Options, de la plus simple à la plus complète :

| Option | Effort | Avantages | Inconvénients |
|---|---|---|---|
| Formspree / Web3Forms | Très faible | Réponses par e-mail, tableau de bord | Quotas gratuits, données chez un tiers |
| Google Apps Script → Google Sheets | Faible à moyen | Gratuit, réponses dans un tableur (comptage, régimes) | Script à déployer, CORS à gérer (POST `text/plain` ou formulaire) |
| Supabase (Postgres) | Moyen | Liens personnalisés par invité, nombre de places limité, modification de la réponse | Règles de sécurité (RLS) à maîtriser |

Exigences quel que soit le choix :
- Validation côté client avec messages visibles et localisés (`required`, `min`/`max`, `setCustomValidity`) **et** côté service.
- **Champ piège** (honeypot) caché + délai minimal avant envoi ; captcha respectueux (Cloudflare Turnstile) si spam.
- États d'interface : envoi en cours (bouton désactivé), succès, erreur intégrée à la page (pas d'`alert()`).
- **Aucune adresse e-mail personnelle dans le code** ; adresse dédiée au mariage si un repli est nécessaire.
- Mention d'information RGPD : données collectées, finalité, durée de conservation, contact.
- Champs utiles possibles : présence, nombre d'adultes/enfants, régime alimentaire, besoin de transport/hébergement, message.

### 11.5 Ordre de réalisation conseillé

1. Maquette HTML/CSS statique dans la langue principale (toutes les sections, contenu réel).
2. Jetons CSS et thème jour/nuit (avec script anti-flash).
3. Responsive mobile d'abord (tester 360px, 768px, 1280px).
4. Animations d'entrée et apparition au défilement (+ `prefers-reduced-motion`).
5. Compte à rebours + ajout à l'agenda.
6. Multilingue (JSON + `Intl`), puis RTL si l'arabe est conservé.
7. RSVP (service choisi, validation, anti-spam, RGPD).
8. Optimisation des images et polices, mesure Lighthouse (objectif ≥ 90 partout).
9. Workflow GitHub Pages, licence, README.

### 11.6 Critères d'acceptation suggérés

- Lighthouse mobile : Performance ≥ 90, Accessibilité ≥ 95, Bonnes pratiques ≥ 95, SEO ≥ 90.
- Poids total ≤ 1,5 Mo au premier chargement ; aucune image > 300 Ko.
- Aucun flash de mauvais thème au chargement.
- Contenu complet lisible sans JavaScript (langue principale).
- Navigation complète au clavier ; contrastes WCAG AA dans les deux thèmes.
- Aucune donnée personnelle (e-mail, téléphone) dans le code source public.
- Aucun élément (code, texte, image) copié du site de référence.

---

## 12. Annexes

### 12.1 Points de rupture et dimensions clés

| Élément | Bureau | Mobile (≤ 640px) |
|---|---|---|
| Gouttière | `clamp(1.5rem, 4vw, 3rem)` | `1.25rem` |
| Marge verticale de section | `clamp(5rem, 10vh, 8rem)` | `3.5rem` |
| Largeur max du contenu | 1200px (shell) ; 760px (histoire, programme) ; 900px (cartes) ; 480px (formulaire) ; 720px (décompte) | idem |
| Boutons flottants | 58px, icônes 28px, écart 12px | 38px, icônes 18px, écart 8px |
| Prénoms | `clamp(2.55rem, 8.25vw, 6rem)` | `clamp(1.65rem, 6.9vw, 2.55rem)` |
| Titre de section | `clamp(2.4rem, 5vw, 3.6rem)` | `clamp(1.9rem, 7vw, 2.4rem)` |
| Chiffres du décompte | `clamp(2.4rem, 6vw, 4rem)` | `1.8rem` |
| Colonnes du programme | `80px · 1.5rem · 1fr` | `50px · 1rem · 1fr` |
| Vignettes | 110–140px | 90–110px |

### 12.2 Clés `localStorage`

| Clé | Contenu |
|---|---|
| `rs-lang` | `'en'` \| `'fr'` \| `'ar'` |
| `rs-theme` | `'day'` \| `'night'` |
| `rs-rsvp-log` | Tableau JSON des réponses envoyées depuis cet appareil `{ name, attending, guests, message, ts }` |

### 12.3 Ordre d'empilement (z-index)

| Couche | z-index |
|---|---|
| Canvas céleste | 0 |
| Halo d'horizon | 1 |
| `header`, `main`, `footer` | 2 |
| Contenu du hero (au-dessus des calques photo) | 3 |
| Boutons langue / thème | 50 |

### 12.4 Pseudo-code des mécanismes (à réimplémenter librement)

**Résolution de chaîne traduite**
```
fonction t(clé):
    si traductions[langueCourante] contient clé → renvoyer cette valeur
    sinon → renvoyer valeurs_de_base[clé]
```

**Liaison au DOM**
```
pour chaque élément ayant data-i18n:
    élément.textContent ← t(élément.data-i18n)
pour chaque élément ayant data-i18n-attr = "attr:clé, …":
    élément.setAttribute(attr, t(clé))
```

**Choix initial de la langue**
```
langue ← paramètre URL "lang" si supporté (et l'enregistrer)
      sinon valeur enregistrée si supportée
      sinon première langue du navigateur supportée
      sinon langue par défaut
```

**Décompte**
```
cible ← Date(ISO avec fuseau)
toutes les secondes:
    reste ← cible − maintenant
    si reste ≤ 0 → afficher l'état « passé », arrêter
    j ← ent(reste / 86 400 000) ; h ← ent(reste / 3 600 000) mod 24
    m ← ent(reste / 60 000) mod 60 ; s ← ent(reste / 1000) mod 60
```

**Recolorisation d'une illustration par masque CSS**
```
élément.background-color ← couleur du thème
élément.mask-image       ← url(illustration_transparente.png)
élément.mask-size        ← contain ; mask-repeat ← no-repeat ; mask-position ← center
```

**Script anti-flash de thème (à placer dans <head>, avant le CSS)**
```
thème ← enregistré ?? (préfère sombre ? "night" : "day")
<html>.data-theme ← thème
```

### 12.5 Glossaire

| Terme | Définition |
|---|---|
| Site statique | Fichiers servis tels quels, sans calcul côté serveur |
| IIFE | Fonction exécutée immédiatement, isole ses variables |
| Variable CSS (custom property) | `--nom: valeur`, réutilisable via `var(--nom)`, redéfinissable selon le contexte |
| `clamp(min, idéal, max)` | Valeur fluide bornée |
| RTL | *Right-to-left*, sens d'écriture de l'arabe |
| `IntersectionObserver` | API signalant quand un élément entre/sort de l'écran |
| `requestAnimationFrame` | Appel synchronisé avec le rafraîchissement de l'écran (≈ 60/s) |
| DPR | *Device pixel ratio*, densité de pixels de l'écran |
| Honeypot | Champ invisible qui piège les robots de spam |
| Open Graph | Balises `og:*` décrivant l'aperçu d'un lien partagé |
| FOUC / flash | Affichage bref d'un mauvais style avant application du bon |
| CLS | *Cumulative Layout Shift*, décalages visuels pendant le chargement |
| OFL | SIL Open Font License, licence libre des polices |
