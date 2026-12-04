/**
 * Réception des réponses de l'invitation dans un tableur Google Sheets.
 * À coller dans le tableur : Extensions → Apps Script (voir docs/RSVP_GOOGLE_SHEETS.md).
 *
 * Chaque réponse ajoute une ligne à l'onglet « Réponses ».
 */

const SHEET_NAME = "Réponses";

// Laisser vide si le script a été ouvert depuis le tableur (Extensions → Apps Script).
// Si le script a été créé à part, sur script.google.com : coller ici l'identifiant
// du tableur, c'est-à-dire la partie de son adresse entre « /d/ » et « /edit ».
const SPREADSHEET_ID = "";
const HEADERS = [
  "Date", "Nom", "Présence", "Adultes", "Enfants",
  "Régime / allergies", "Message", "Langue",
];

function doPost(e) {
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(10000);
    const data = JSON.parse((e && e.postData && e.postData.contents) || "{}");

    // Champ piège rempli par un robot : on ignore sans le dire.
    if (data.website) return json({ ok: true });

    const name = clean(data.name, 120);
    const attending = data.attending === "oui" ? "Oui" : data.attending === "non" ? "Non" : "";
    if (!name || !attending) return json({ ok: false, error: "missing" });

    const sheet = getSheet();
    sheet.appendRow([
      new Date(),
      name,
      attending,
      attending === "Oui" ? toCount(data.adults) : 0,
      attending === "Oui" ? toCount(data.children) : 0,
      clean(data.diet, 200),
      clean(data.message, 1000),
      clean(data.lang, 5),
    ]);
    return json({ ok: true });
  } catch (err) {
    return json({ ok: false, error: "server" });
  } finally {
    lock.releaseLock();
  }
}

/** Ouvrir l'adresse du script dans un navigateur affiche ce message : utile pour tester. */
function doGet() {
  return json({ ok: true, message: "Le formulaire de réponse est prêt." });
}

function getSheet() {
  const book = SPREADSHEET_ID
    ? SpreadsheetApp.openById(SPREADSHEET_ID)
    : SpreadsheetApp.getActiveSpreadsheet();
  let sheet = book.getSheetByName(SHEET_NAME);
  if (!sheet) {
    sheet = book.insertSheet(SHEET_NAME);
    sheet.appendRow(HEADERS);
    sheet.setFrozenRows(1);
  }
  return sheet;
}

/** Texte nettoyé, tronqué, et neutralisé s'il ressemble à une formule de tableur. */
function clean(value, max) {
  let text = String(value == null ? "" : value).trim().slice(0, max);
  if (/^[=+\-@]/.test(text)) text = "'" + text;
  return text;
}

function toCount(value) {
  const n = Math.floor(Number(value));
  return Number.isFinite(n) && n >= 0 && n <= 20 ? n : 0;
}

function json(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}
