// SPDX-License-Identifier: Apache-2.0
// The player's own settings. The client script says which there are and
// keeps the choices; each change comes back as new settings.

import { post } from 'fsx-lib/lib/nui.js';
import { T } from '../lib/texts.js';
import { picks, slider, toggle } from './controls.js';
import { icon } from './icons.js';
import { $, part, S } from './state.js';

const COLOURS = ['#cb0219', '#e2622b', '#d9a521', '#3fa35b', '#1f9e9a', '#2f7fe0', '#7b5be0', '#d2559b', '#f5f5f6'];
let owed = null; // the last change of a slider, sent once per moment

async function ask(change) {
  const reply = await post('setting', change);
  if (reply.ok && change.all) draw(reply.view);
}

function later(key, value) {
  if (owed) clearTimeout(owed.timer);
  if (owed && owed.key !== key) ask({ key: owed.key, value: owed.value });
  owed = { key, value, timer: setTimeout(() => {
    owed = null;
    ask({ key, value });
  }, 40) };
}

const ROWS = Object.freeze({
  number: (def) => slider({ ...def, unit: def.unit === '%' ? '%' : def.unit ? ` ${def.unit}` : '', change: (v) => later(def.key, v) }),
  boolean: (def) => toggle({ ...def, change: (v) => ask({ key: def.key, value: v }) }),
  select: (def) => picks({ ...def, options: def.options ?? [], change: (v) => ask({ key: def.key, value: v }) }),
  colour: (def) => picks({
    ...def, change: (v) => ask({ key: def.key, value: v }),
    options: [...(def.auto ? [{ value: '', label: T('drawer.server') }] : []), ...COLOURS.map((c) => ({ value: c, colour: c }))],
  }),
});

function draw(view) {
  const groups = Array.isArray(view?.groups) ? view.groups : [];
  $('drawer-body').replaceChildren(...groups.flatMap((g) => {
    const rows = g.settings.filter((s) => ROWS[s.type]).map((s) => ROWS[s.type](s));
    return rows.length ? [part('h3', '', g.label), ...rows] : [];
  }));
}

export async function openDrawer() {
  const reply = await post('setting', {});
  if (!reply.ok || $('app').hidden) return;
  draw(reply.view);
  $('drawer').hidden = false;
  if (S.settings.motion) $('drawer').animate([{ transform: 'translateX(100%)' }, { transform: 'none' }], { duration: 220, easing: 'cubic-bezier(0.22, 1, 0.36, 1)' });
}

/** Close the settings. False when they were not open. */
export function closeDrawer() {
  if ($('drawer').hidden) return false;
  $('drawer').hidden = true;
  return true;
}

export function initDrawer() {
  $('settings-open').append(icon('gear'));
  $('drawer-close').append(icon('close'));
  $('settings-open').addEventListener('click', openDrawer);
  $('drawer-close').addEventListener('click', closeDrawer);
  $('drawer-reset').addEventListener('click', () => ask({ all: true }));
}
