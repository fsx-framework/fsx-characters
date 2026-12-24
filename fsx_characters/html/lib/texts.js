// SPDX-License-Identifier: Apache-2.0
// The page's texts, from locales/<language>.json. The client script sends
// them once the page is ready.

let texts = {};
let language = 'en';

export function setTexts(all, lang) {
  texts = all !== null && typeof all === 'object' ? all : {};
  language = typeof lang === 'string' ? lang.replace('_', '-') : 'en';
}

/** Whether a text exists. */
export const hasText = (key) => typeof texts[key] === 'string';

/** The text of `key`, with `{name}` taken from `vars`; the key when missing. */
export function T(key, vars = {}) {
  const text = hasText(key) ? texts[key] : key;
  return text.replace(/\{(\w+)\}/g, (all, name) => (vars[name] === undefined ? all : String(vars[name])));
}

/** What an error code of the server means. */
export function problemOf(code) {
  return hasText(`error.${code}`) ? T(`error.${code}`) : T('error.other', { code });
}

/** A `YYYY-MM-DD` date the way the language writes it. */
export function dateText(isoDate) {
  const date = new Date(`${isoDate}T00:00:00Z`);
  if (Number.isNaN(date.getTime())) return '';
  const style = { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' };
  try {
    return date.toLocaleDateString(language, style);
  } catch {
    return date.toLocaleDateString('en', style);
  }
}
