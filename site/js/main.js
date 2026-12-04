// Point d'entrée : lance chaque module de la page.

import { config } from "../content/config.js";
import { initI18n } from "./i18n.js";
import { initRsvp } from "./rsvp.js";

// Adresse de contact reconstituée ici pour ne pas l'écrire en clair dans le HTML.
function initContact({ user, domain }) {
  const address = `${user}@${domain}`;
  document.querySelectorAll("[data-contact]").forEach((link) => {
    link.href = `mailto:${address}`;
    link.textContent = address;
  });
}

initI18n(config.languages);
initContact(config.contact);
initRsvp(config);
