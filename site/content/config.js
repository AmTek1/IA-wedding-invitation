// Réglages de l'invitation : les seules valeurs techniques à modifier.
// Les textes français sont dans index.html, les textes anglais dans content/en.js.

export const config = {
  // Date et heure de la cérémonie, avec le fuseau de Paris (heure d'hiver)
  eventDate: "2027-01-23T11:00:00+01:00",

  // Adresse du script Google qui enregistre les réponses dans le tableur.
  // À coller ici après l'installation (voir docs/RSVP_GOOGLE_SHEETS.md).
  rsvpEndpoint: "",

  // Adresse de contact, découpée pour compliquer la collecte par les robots
  contact: { user: "ia.charenton27", domain: "gmail.com" },

  // Langues proposées par le sélecteur ; la première est la langue de la page
  languages: ["fr", "en"],
};
