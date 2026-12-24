// SPDX-License-Identifier: Apache-2.0
// The look screen of a server without an appearance script: a body and one
// of the outfits. The client script shows the choice in the scene.

import { post } from 'fsx-lib/lib/nui.js';
import { nameOf } from '../lib/cards.js';
import { T } from '../lib/texts.js';
import { picks } from './controls.js';
import { $, request, S, setBusy, showPane, sound } from './state.js';

const L = { female: false, both: true, outfit: 1, outfits: { male: [], female: [] } };

function set(change) {
  Object.assign(L, change);
  sound('tick');
  post('choose', { female: L.female, outfit: L.outfit });
  if ('female' in change) draw();
}

function draw() {
  const body = picks({
    label: T('look.body'), value: L.female, change: (female) => set({ female, outfit: 1 }),
    options: [{ value: true, label: T('form.female') }, { value: false, label: T('form.male') }],
  });
  const labels = L.outfits[L.female ? 'female' : 'male'] ?? [];
  const outfit = picks({
    label: T('look.outfits'), value: L.outfit, change: (n) => set({ outfit: n }),
    options: labels.map((label, i) => ({ value: i + 1, label })),
  });
  $('rows').replaceChildren(...(L.both ? [body] : []), ...(labels.length > 0 ? [outfit] : []));
}

export function openLook(message) {
  setBusy(null);
  Object.assign(L, { female: message.female === true, both: message.both !== false, outfit: 1, outfits: message.outfits ?? {} });
  $('look-title').textContent = T('look.title', { name: nameOf({ displayName: message.name }, S.settings.hidden) });
  draw();
  showPane('look');
}

/** Drag turns the character, the wheel comes closer. */
function initTurning() {
  const scene = $('scene');
  let from = null;
  let owed = 0;
  scene.addEventListener('pointerdown', (event) => {
    if (S.pane !== 'look') return;
    from = event.clientX;
    scene.setPointerCapture(event.pointerId);
    scene.classList.add('turning');
  });
  scene.addEventListener('pointermove', (event) => {
    if (from === null) return;
    if (owed === 0) {
      requestAnimationFrame(() => {
        post('turn', { degrees: owed, steps: 0 });
        owed = 0;
      });
    }
    owed += ((event.clientX - from) / innerWidth) * 360 || 0.0001;
    from = event.clientX;
  });
  for (const type of ['pointerup', 'pointercancel']) {
    scene.addEventListener(type, () => {
      from = null;
      scene.classList.remove('turning');
    });
  }
  scene.addEventListener('wheel', (event) => {
    if (S.pane === 'look') post('turn', { degrees: 0, steps: event.deltaY < 0 ? 0.12 : -0.12 });
  }, { passive: true });
}

export function initLook() {
  $('look-done').addEventListener('click', () => request('look', { female: L.female, outfit: L.outfit }));
  $('look-back').addEventListener('click', () => { if (!S.busy) post('lookBack', {}); });
  initTurning();
}
