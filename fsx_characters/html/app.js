// SPDX-License-Identifier: Apache-2.0
// The page: takes the messages of the client script to the screens, and the
// keys to the one that is open.

import { pageAccent } from 'fsx-lib/theme.js';
import { listen, post } from 'fsx-lib/lib/nui.js';
import { rulesOf } from './lib/profile.js';
import { settingsOf } from './lib/settings.js';
import { setTexts, problemOf, T } from './lib/texts.js';
import { closeDrawer, initDrawer } from './ui/drawer.js';
import { closeForm, initForm } from './ui/form.js';
import { initLook, openLook } from './ui/look.js';
import { closePlaces, initPlaces, openPlaces, placesKey } from './ui/places.js';
import { clickScene, closeQuestion, draw, initSelect, openSelect, selectKey, takeCards } from './ui/select.js';
import { $, refused, S, say, setBusy, showPane } from './ui/state.js';

function applySettings(message) {
  S.settings = settingsOf(message);
  const { title, logo, size, opacity, accent } = S.settings;
  const root = document.documentElement;
  root.style.fontSize = `calc(clamp(14px, 100vh / 67.5, 24px) * ${size / 100})`;
  root.style.setProperty('--sheet', String(opacity / 100));
  pageAccent(accent);
  $('brand').hidden = !title && !logo;
  document.body.classList.toggle('has-brand', Boolean(title || logo));
  $('brand-title').textContent = title;
  $('logo').hidden = !logo;
  if (logo) $('logo').src = logo;
  if (S.pane === 'character') draw();
}

function applyTexts(message) {
  setTexts(message.texts, message.language);
  for (const node of document.querySelectorAll('[data-text]')) node.textContent = T(node.dataset.text);
  $('settings-open').setAttribute('aria-label', T('select.settings'));
  $('drawer-close').setAttribute('aria-label', T('drawer.close'));
}

function closeAll() {
  closePlaces();
  closeDrawer();
  closeQuestion();
  setBusy(null);
}

let greeting = null;

function welcome(name) {
  clearTimeout(greeting);
  const line = $('welcome');
  line.textContent = T('welcome', { name });
  line.hidden = S.settings.hidden;
  const { motion } = S.settings;
  line.animate([{ opacity: 0 }, { opacity: 1 }], { duration: motion ? 400 : 0 });
  greeting = setTimeout(() => { line.hidden = true; }, 4000);
}

const ON = Object.freeze({
  texts: applyTexts,
  settings: applySettings,
  waiting() {
    closeAll();
    showPane('waiting');
  },
  open(m) {
    closeAll();
    S.rules = rulesOf(m.form);
    S.locked = Number.isInteger(m.locked) ? m.locked : 0;
    takeCards(m.cards, m.slots, m.selected);
    openSelect();
    if (m.error) say(T('select.failed', { code: m.error }), true);
  },
  cards(m) {
    takeCards(m.cards, m.slots, m.selected);
    // The new character is made, but could not be loaded.
    if (S.made) closeForm();
    else if (S.pane === 'character') draw();
    S.made = false;
  },
  result(m) {
    if (m.ok) {
      S.made = m.kind === 'create';
      if (m.kind === 'profile') openSelect();
      if (m.kind === 'profile' || m.kind === 'delete') setBusy(null);
      return;
    }
    if (m.code === 'PENDING') say(problemOf('PENDING'));
    else refused(m.code);
  },
  look: openLook,
  places: openPlaces,
  close() {
    closeAll();
    showPane(null);
  },
  welcome: (m) => welcome(m.name),
});

function key(event) {
  if (event.repeat && !event.key.startsWith('Arrow')) return;
  const typing = event.composedPath()[0] instanceof HTMLInputElement;
  let used = false;
  if (event.key === 'Escape') {
    if (!$('confirm').hidden) closeQuestion();
    else if (!closeDrawer() && S.pane === 'form') closeForm();
    used = true;
  } else if (!typing && $('confirm').hidden && $('drawer').hidden) {
    if (S.pane === 'character') used = selectKey(event);
    else if (S.pane === 'places') used = placesKey(event);
  }
  if (used) event.preventDefault();
}

initSelect();
initForm();
initLook();
initPlaces();
initDrawer();
$('again').addEventListener('click', () => post('again', {}));
$('scene').addEventListener('click', (event) => { if (S.pane === 'character') clickScene(event); });
document.addEventListener('keydown', key);
listen((message) => ON[message.type]?.(message));
post('ready', {});
