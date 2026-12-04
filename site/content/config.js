// Réglages de l'invitation : les seules valeurs techniques à modifier.
// Les textes français sont dans index.html, les textes anglais dans content/en.js.

export const config = {
  // Date et heure de la cérémonie, avec le fuseau de Paris (heure d'hiver)
  eventDate: "2027-01-23T11:00:00+01:00",

  // Adresse du script Google qui enregistre les réponses dans le tableur.
  // Installation : voir docs/RSVP_GOOGLE_SHEETS.md.
  rsvpEndpoint: "https://script.google.com/macros/s/AKfycbxvtiYa6Akf1TxxdykemilqOT3MCKA03MjrOnZ-ei2MLTrBLOU3lI6RGLBHMmyXKxez/exec",

  // Langues proposées par le sélecteur ; la première est la langue de la page
  languages: ["fr", "en"],
};
