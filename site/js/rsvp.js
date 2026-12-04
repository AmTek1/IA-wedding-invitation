// Formulaire de réponse : validation visible, champ piège, envoi vers Google Sheets.
// L'envoi utilise un corps « text/plain » : c'est une requête simple, sans
// pré-vérification CORS, que le script Google accepte.

import { t } from "./i18n.js";

const LIMITS = { adultsMin: 1, childrenMin: 0, max: 20 };

export function initRsvp(config) {
  const form = document.getElementById("rsvp-form");
  if (!form) return;

  const whenYes = document.getElementById("rsvp-when-yes");
  const status = document.getElementById("rsvp-status");
  const submit = form.querySelector('[type="submit"]');
  const thanks = document.getElementById("rsvp-thanks");
  let statusKey = null;

  const setStatus = (key) => {
    statusKey = key;
    status.textContent = key ? t(key) : "";
  };
  document.addEventListener("langchange", () => setStatus(statusKey));

  // Les champs « nombre de personnes » et « régime » n'ont de sens que si l'invité vient.
  const attendingValue = () => form.elements.attending.value;
  const syncWhenYes = () => {
    whenYes.hidden = attendingValue() === "non";
  };
  form.addEventListener("change", (e) => {
    if (e.target.name === "attending") syncWhenYes();
  });

  // Efface l'erreur d'un champ dès qu'on le corrige.
  form.addEventListener("input", (e) => {
    const field = e.target.closest(".field");
    if (!field) return;
    field.querySelectorAll("[aria-invalid]").forEach((i) => i.removeAttribute("aria-invalid"));
    field.querySelectorAll(":scope > .field__error").forEach((p) => (p.hidden = true));
    if (e.target.type === "number") document.getElementById("rsvp-count-error").hidden = true;
  });

  function showError(errorId, inputs) {
    document.getElementById(errorId).hidden = false;
    inputs.forEach((i) => i.setAttribute("aria-invalid", "true"));
    return inputs[0];
  }

  function validate() {
    form.querySelectorAll(".field__error").forEach((p) => (p.hidden = true));
    form.querySelectorAll("[aria-invalid]").forEach((i) => i.removeAttribute("aria-invalid"));

    const firstInvalid = [];
    const name = form.elements.name;
    if (!name.value.trim()) {
      firstInvalid.push(showError("rsvp-name-error", [name]));
    }

    const radios = [...form.querySelectorAll('input[name="attending"]')];
    if (!attendingValue()) {
      firstInvalid.push(showError("rsvp-attending-error", radios));
    }

    if (attendingValue() === "oui") {
      const adults = form.elements.adults;
      const children = form.elements.children;
      const a = Number(adults.value);
      const c = Number(children.value || 0);
      const okA = Number.isInteger(a) && a >= LIMITS.adultsMin && a <= LIMITS.max;
      const okC = Number.isInteger(c) && c >= LIMITS.childrenMin && c <= LIMITS.max;
      if (!okA || !okC) {
        const bad = [!okA && adults, !okC && children].filter(Boolean);
        firstInvalid.push(showError("rsvp-count-error", bad));
      }
    }

    if (firstInvalid.length) {
      firstInvalid[0].focus();
      return false;
    }
    return true;
  }

  function showThanks(attending) {
    form.hidden = true;
    document.getElementById("rsvp-thanks-yes").hidden = attending !== "oui";
    document.getElementById("rsvp-thanks-no").hidden = attending === "oui";
    thanks.hidden = false;
    thanks.focus();
  }

  form.addEventListener("submit", async (e) => {
    e.preventDefault();
    setStatus(null);
    if (!validate()) return;

    const data = Object.fromEntries(new FormData(form));
    const attending = data.attending;

    // Champ piège rempli : c'est un robot. On fait comme si tout allait bien.
    if (data.website) {
      showThanks(attending);
      return;
    }

    if (!config.rsvpEndpoint) {
      setStatus("rsvp.errorClosed");
      return;
    }

    const payload = {
      name: data.name.trim(),
      attending,
      adults: attending === "oui" ? Number(data.adults) : 0,
      children: attending === "oui" ? Number(data.children || 0) : 0,
      diet: attending === "oui" ? (data.diet || "").trim() : "",
      message: (data.message || "").trim(),
      lang: document.documentElement.lang,
      website: data.website || "",
    };

    submit.setAttribute("aria-busy", "true");
    setStatus("rsvp.sending");

    try {
      const response = await fetch(config.rsvpEndpoint, {
        method: "POST",
        body: JSON.stringify(payload), // envoyé en text/plain
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok || result.ok !== true) throw new Error("Réponse inattendue");
      setStatus(null);
      showThanks(attending);
    } catch {
      setStatus("rsvp.errorSend");
    } finally {
      submit.removeAttribute("aria-busy");
    }
  });

  syncWhenYes();
}
