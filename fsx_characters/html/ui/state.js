// SPDX-License-Identifier: Apache-2.0
// What the page knows, its elements, and the parts every screen uses.

import { post } from 'fsx-lib/lib/nui.js';
import { settingsOf } from '../lib/settings.js';
import { play } from '../lib/sound.js';
import { rulesOf } from '../lib/profile.js';
import { problemOf, T } from '../lib/texts.js';

export const $ = (id) => document.getElementById(id);

export const S = {
  pane: null, // waiting, character, form, look or places
  settings: settingsOf(null),
  rules: rulesOf(null),
  cards: [],
  slots: 4,
  locked: 0,
  selected: null, // the character ID, or null for a free slot
  slot: null, // the free slot the form is for
  made: false, // a new character was made and is being loaded
  busy: null, // the request the server is working on
};

const PANES = ['waiting', 'character', 'form', 'look', 'places'];

/** Show one pane of the column; `null` hides the screen. */
export function showPane(name) {
  S.pane = name;
  const app = $('app');
  app.hidden = name === null;
  app.dataset.pane = name ?? '';
  for (const id of PANES) $(id).hidden = id !== name;
  $('roster').hidden = name !== 'character';
  const pane = name && $(name);
  if (pane && S.settings.motion && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
    pane.animate([{ opacity: 0, transform: 'translateX(-1rem)' }, { opacity: 1, transform: 'none' }], { duration: 220, easing: 'cubic-bezier(0.22, 1, 0.36, 1)' });
  }
}

export function sound(name) {
  play(name, S.settings.volume, window);
}

let quiet = null;

/** A line below the pane: `wrong` for a problem, which goes after a while. */
export function say(text, wrong = false) {
  clearTimeout(quiet);
  const line = $('say');
  line.classList.toggle('shown', Boolean(text));
  line.classList.toggle('wrong', wrong);
  if (text) line.textContent = text;
  if (text && wrong) quiet = setTimeout(() => line.classList.remove('shown'), 8000);
}

/** The server works on request `kind`; `null` when it is done. */
export function setBusy(kind) {
  S.busy = kind;
  document.body.classList.toggle('busy', kind !== null);
  say(kind ? T(`busy.${kind}`) : '');
}

/** Send request `kind` to the server, one at a time. */
export function request(kind, data) {
  if (S.busy) return false;
  setBusy(kind);
  post(kind, data);
  return true;
}

export function refused(code) {
  setBusy(null);
  say(problemOf(code), true);
  sound('refuse');
}

export function part(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

export function button(className, text, onClick) {
  const node = part('button', className, text);
  node.type = 'button';
  node.addEventListener('click', onClick);
  return node;
}
