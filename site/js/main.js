// Point d'entrée : lance chaque module de la page.

import { config } from "../content/config.js";
import { initI18n } from "./i18n.js";
import { initRsvp } from "./rsvp.js";
import { initTimeline } from "./timeline.js";
import { initReveal } from "./motion.js";

initI18n(config.languages);
initRsvp(config);
initTimeline();
initReveal();
