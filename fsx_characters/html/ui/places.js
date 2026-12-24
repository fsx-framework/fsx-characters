// SPDX-License-Identifier: Apache-2.0
// Where to appear: a list, and the camera over the highlighted place.

import { post } from 'fsx-lib/lib/nui.js';
import { T } from '../lib/texts.js';
import { icon } from './icons.js';
import { $, button, part, request, S, setBusy, showPane, sound } from './state.js';

const P = { list: [], at: 0, until: 0, clock: null };

function highlight(i) {
  if (!P.list[i] || S.busy) return;
  const moved = i !== P.at;
  P.at = i;
  [...$('place-list').children].forEach((node, n) => node.setAttribute('aria-selected', String(n === i)));
  $('place-list').children[i]?.scrollIntoView({ block: 'nearest' });
  if (!moved) return;
  sound('tick');
  post('place', { id: P.list[i].id });
}

function go() {
  const place = P.list[P.at];
  if (place && request('pick', { id: place.id })) sound('open');
}

function row(place, i) {
  const node = button('place', undefined, () => highlight(i));
  node.setAttribute('role', 'option');
  node.addEventListener('dblclick', go);
  node.append(icon(place.job ? 'job' : place.kind), part('span', '', place.label));
  const note = place.job ? 'places.job' : place.kind === 'script' && 'places.home';
  if (note) node.append(part('small', '', T(note)));
  return node;
}

function tick() {
  const seconds = Math.max(0, Math.ceil((P.until - performance.now()) / 1000));
  $('time-left').textContent = seconds <= 60 ? T('places.time', { seconds }) : '';
}

export function openPlaces(message) {
  setBusy(null);
  P.list = Array.isArray(message.places) ? message.places : [];
  P.at = 0;
  $('place-list').replaceChildren(...P.list.map(row));
  showPane('places');
  highlight(0);
  P.until = performance.now() + (Number(message.seconds) || 0) * 1000;
  clearInterval(P.clock);
  P.clock = setInterval(tick, 1000);
  tick();
}

export function closePlaces() {
  clearInterval(P.clock);
}

/** Keys of this pane. True when one was used. */
export function placesKey(event) {
  if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
    highlight(P.at + (event.key === 'ArrowDown' ? 1 : -1));
    return true;
  }
  if (event.key !== 'Enter') return false;
  go();
  return true;
}

export function initPlaces() {
  $('go').addEventListener('click', go);
  $('places-back').addEventListener('click', () => { if (!S.busy) post('placeBack', {}); });
}
