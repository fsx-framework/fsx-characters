// SPDX-License-Identifier: Apache-2.0
// The look screen of a server without an appearance script: one of the
// outfits. The client script shows the choice in the scene.

import { post } from 'fsx-lib/lib/nui.js';
import { nameOf } from '../lib/cards.js';
import { T } from '../lib/texts.js';
import { picks } from './controls.js';
import { $, request, S, setBusy, showPane, sound } from './state.js';

const L = { outfit: 1, outfits: [] };

function set(outfit) {
  L.outfit = outfit;
  sound('tick');
  post('choose', { outfit });
}

function draw() {
  const outfit = picks({
    label: T('look.outfits'), value: L.outfit, change: set,
    options: L.outfits.map((label, i) => ({ value: i + 1, label })),
  });
  $('rows').replaceChildren(...(L.outfits.length > 0 ? [outfit] : []));
}

export function openLook(message) {
  setBusy(null);
  Object.assign(L, { outfit: 1, outfits: Array.isArray(message.outfits) ? message.outfits : [] });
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
  $('look-done').addEventListener('click', () => request('look', { outfit: L.outfit }));
  $('look-back').addEventListener('click', () => { if (!S.busy) post('lookBack', {}); });
  initTurning();
}
