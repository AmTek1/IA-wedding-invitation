# Brancher le formulaire de réponse sur Google Sheets

Durée : environ 10 minutes. À faire une seule fois, connecté avec le compte Google dédié au mariage.

## 1. Créer le tableur

1. Ouvrez <https://sheets.google.com> et créez un tableur vide.
2. Renommez-le, par exemple « Mariage — réponses ».

## 2. Coller le script

1. Dans le tableur : menu **Extensions → Apps Script**.
2. Un éditeur s'ouvre avec un fichier `Code.gs` contenant quelques lignes : **effacez tout**.
3. Copiez l'intégralité du fichier [`tools/rsvp-apps-script.gs`](../tools/rsvp-apps-script.gs) et collez-le à la place.
4. Cliquez sur l'icône **Enregistrer** (disquette).

## 3. Publier le script comme « application web »

1. En haut à droite : **Déployer → Nouveau déploiement**.
2. Cliquez sur la roue dentée à côté de « Sélectionner le type » → **Application Web**.
3. Réglages :
   - Description : `RSVP`
   - Exécuter en tant que : **Moi**
   - Qui peut accéder : **Tout le monde**
4. Cliquez sur **Déployer**.
5. Google demande d'**autoriser l'accès** : choisissez le compte du mariage. Un écran « Google n'a pas validé cette application » peut apparaître : c'est normal pour un script personnel. Cliquez sur **Paramètres avancés**, puis **Accéder à … (non sécurisé)**, puis **Autoriser**.
6. Copiez l'**URL de l'application Web** (elle se termine par `/exec`).

## 4. Me transmettre l'URL

Collez l'URL dans la conversation. Je la placerai dans `site/content/config.js` (`rsvpEndpoint`), puis nous testerons une réponse de bout en bout : elle doit apparaître dans l'onglet « Réponses » du tableur.

Vérification possible de votre côté : ouvrir l'URL dans un navigateur doit afficher `{"ok":true,"message":"Le formulaire de réponse est prêt."}`.

## Bon à savoir

- L'URL du script n'est pas secrète au sens strict (elle sera visible dans le code du site), mais elle permet seulement d'**ajouter** une ligne, jamais de lire le tableur.
- Si vous modifiez le script plus tard : **Déployer → Gérer les déploiements → modifier → Version : nouvelle version**. L'URL reste la même.
- Les réponses arrivent avec la date, le nom, la présence, le nombre d'adultes et d'enfants, le régime ou les allergies, le message et la langue utilisée.
- Pour être prévenu à chaque réponse : dans le tableur, **Outils → Règles de notification**.

## En cas de problème

**« Impossible d'ouvrir le fichier pour le moment » en ouvrant Apps Script.** Ce message apparaît presque toujours quand plusieurs comptes Google sont connectés dans le même navigateur : Apps Script s'ouvre avec le compte par défaut, qui n'a pas accès au tableur.

- **Solution simple :** ouvrez une fenêtre de navigation privée, connectez-vous **uniquement** avec le compte du mariage, ouvrez le tableur, puis **Extensions → Apps Script**.
- **Autre solution :** dans cette même fenêtre, allez sur <https://script.google.com>, cliquez sur **Nouveau projet** et collez le script. Dans la ligne `const SPREADSHEET_ID = "";`, placez entre les guillemets l'identifiant du tableur : la partie de son adresse située entre `/d/` et `/edit`. Enregistrez, puis reprenez à l'étape 3.
