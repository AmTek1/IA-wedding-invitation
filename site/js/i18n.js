// Sélecteur de langue FR / EN.
// Le français est écrit dans le HTML ; l'anglais vient de content/en.js.
// Choix de la langue : ?lang= dans l'adresse > choix mémorisé > langue du navigateur > français.

import { en } from "../content/en.js";
import { fr } from "../content/fr.js";

const DICTS = { fr, en };
const STORAGE_KEY = "ia-lang";
const DEFAULT_LANG = "fr";

let current = DEFAULT_LANG;
let supported = [DEFAULT_LANG];
const originalText = new Map(); // élément → texte français d'origine
const originalAttr = new Map(); // élément → { attribut: valeur d'origine }

/** Texte traduit pour une clé (utilisé par les autres modules). */
export function t(key) {
  return DICTS[current]?.[key] ?? DICTS[DEFAULT_LANG]?.[key] ?? key;
}

export function currentLang() {
  return current;
}

function readStored() {
  try {
    return localStorage.getItem(STORAGE_KEY);
  } catch {
    return null;
  }
}

function store(lang) {
  try {
    localStorage.setItem(STORAGE_KEY, lang);
  } catch {
    /* navigation privée : on ignore */
  }
}

function detect() {
  const fromUrl = new URLSearchParams(location.search).get("lang");
  if (supported.includes(fromUrl)) return fromUrl;
  const saved = readStored();
  if (supported.includes(saved)) return saved;
  for (const l of navigator.languages || [navigator.language]) {
    const short = (l || "").slice(0, 2).toLowerCase();
    if (supported.includes(short)) return short;
  }
  return DEFAULT_LANG;
}

function remember() {
  document.querySelectorAll("[data-i18n]").forEach((el) => {
    originalText.set(el, el.textContent);
  });
  document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
    const attrs = {};
    for (const pair of el.dataset.i18nAttr.split(",")) {
      const [attr] = pair.split(":").map((s) => s.trim());
      attrs[attr] = el.getAttribute(attr);
    }
    originalAttr.set(el, attrs);
  });
}

function apply(lang) {
  current = lang;
  const dict = lang === DEFAULT_LANG ? null : DICTS[lang];

  document.documentElement.lang = lang;
  document.title = t("page.title");

  originalText.forEach((text, el) => {
    el.textContent = dict?.[el.dataset.i18n] ?? text;
  });

  originalAttr.forEach((attrs, el) => {
    for (const pair of el.dataset.i18nAttr.split(",")) {
      const [attr, key] = pair.split(":").map((s) => s.trim());
      el.setAttribute(attr, dict?.[key] ?? attrs[attr]);
    }
  });

  document.querySelectorAll(".lang-switch [data-lang]").forEach((btn) => {
    btn.setAttribute("aria-pressed", String(btn.dataset.lang === lang));
  });

  // Garde l'adresse cohérente si elle contient déjà ?lang=
  const url = new URL(location.href);
  if (url.searchParams.has("lang")) {
    url.searchParams.set("lang", lang);
    history.replaceState(null, "", url);
  }

  document.dispatchEvent(new CustomEvent("langchange", { detail: { lang } }));
}

export function initI18n(languages) {
  supported = languages;
  remember();
  const lang = detect();
  if (lang !== DEFAULT_LANG) apply(lang);

  document.querySelectorAll(".lang-switch [data-lang]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const lang = btn.dataset.lang;
      if (lang === current) return;
      store(lang);
      apply(lang);
    });
  });
}
