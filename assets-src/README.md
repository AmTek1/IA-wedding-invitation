# assets-src — fichiers sources

Images originales en haute définition, **non publiées** sur le site.
Les versions optimisées (AVIF/WebP, plusieurs tailles) seront générées à partir de ces fichiers dans `site/assets/img/`.

## À déposer ici

| Fichier suggéré | Contenu |
|---|---|
| `mairie-facade.png` | Aquarelle de la façade frontale de la mairie (hero) |
| `mairie-jardin.png` | Aquarelle de la vue large avec le jardin (section « Lieu », image de partage) |
| `ecusson.webp` | Écusson peint I & A (hero et pied de page), détouré par `tools/crest-alpha.swift` → `ecusson-*.avif` + repli `ecusson-240.png` |
| `programme-accueil.webp`, `programme-ceremonie.webp`, `programme-cocktail.webp` | Pictogrammes aquarelle de la frise du programme, détourés par `tools/illustration-alpha.swift` → `programme-*-280/520.avif` + repli `programme-*-280.png` |
| `salon-cocktail.webp` | Aquarelle du salon du cocktail (section « Lieu »), détourée par `tools/illustration-alpha.swift … --plein` (cœur de la scène gardé opaque) → `salon-cocktail-480/640/1000.avif` + repli `salon-cocktail-1000.jpg` |
| `dress-code.webp` | Aquarelle des deux enfants (bloc « Dress code » de la section « Lieu »), détourée par `tools/illustration-alpha.swift … --plein` → `dress-code-480/640/1000.avif` + repli `dress-code-1000.jpg` |

## Consignes

- Fichier d'origine, le plus grand possible (idéalement ≥ 2 000 px de large), sans recompression.
- PNG, JPEG ou TIFF acceptés.
- Noms en minuscules, sans espaces ni accents.
- Rappel : le dépôt est public, ne rien déposer de privé (photos personnelles non destinées au site, documents).
