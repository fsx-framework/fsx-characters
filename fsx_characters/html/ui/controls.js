// SPDX-License-Identifier: Apache-2.0
// The rows of the settings and the look screen: slider, switch and picks.
// Each calls `change(value)`.

import { rangeFill } from 'fsx-lib/lib/meter.js';
import { button, part } from './state.js';

export function slider({ label, value, min, max, step = 1, unit = '', shown = String, change }) {
  const row = part('label', 'set');
  const [out, input] = [part('output'), part('input', 'fsx-range')];
  Object.assign(input, { type: 'range', min, max, step });
  input.value = value;
  const show = () => {
    out.textContent = `${shown(input.value)}${unit}`;
    input.style.setProperty('--fill', String(rangeFill(Number(input.value), min, max)));
  };
  input.addEventListener('input', () => {
    show();
    change(Number(input.value));
  });
  show();
  row.append(part('span', '', label), out, input);
  return row;
}

export function toggle({ label, value, change }) {
  const [row, input] = [part('label', 'set'), part('input', 'switch')];
  input.type = 'checkbox';
  input.checked = value === true;
  input.addEventListener('change', () => change(input.checked));
  row.append(part('span', '', label), input);
  return row;
}

/** Buttons of which one is pressed. `options`: `{ value, label, colour }`. */
export function picks({ label, value, options, change }) {
  const [row, list] = [part('div', 'set set-wide'), part('div', 'picks')];
  list.setAttribute('role', 'group');
  list.setAttribute('aria-label', label);
  const buttons = options.map((o) => {
    const node = button(o.colour ? 'pick swatch' : 'pick', o.label, () => {
      for (const b of buttons) b.setAttribute('aria-pressed', String(b === node));
      change(o.value);
    });
    if (o.colour) {
      node.style.background = o.colour;
      node.setAttribute('aria-label', o.colour);
    }
    node.setAttribute('aria-pressed', String(o.value === value));
    return node;
  });
  list.append(...buttons);
  if (label) row.append(part('span', '', label));
  row.append(list);
  return row;
}
