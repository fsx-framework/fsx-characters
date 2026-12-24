// SPDX-License-Identifier: Apache-2.0
// The characters: the chosen one in the column, all of them in the row.

import { post } from 'fsx-lib/lib/nui.js';
import { factsOf, nameOf, seatsOf } from '../lib/cards.js';
import { T } from '../lib/texts.js';
import { openForm } from './form.js';
import { icon } from './icons.js';
import { $, button, part, refused, request, S, say, showPane, sound } from './state.js';

const chosen = () => S.cards.find((c) => c.characterId === S.selected) ?? null;
const seats = () => seatsOf(S.cards, S.slots, S.locked);

function seat(one) {
  const picked = one.kind === 'card' ? one.card.characterId === S.selected : one.kind === 'new' && S.selected === null && one.slot === S.slot;
  const node = button(`seat seat-${one.kind}`, undefined, () => pick(one));
  node.setAttribute('role', 'option');
  node.setAttribute('aria-selected', String(picked));
  if (one.kind === 'card') {
    node.append(part('b', '', nameOf(one.card, S.settings.hidden)));
    if (one.card.job) node.append(part('small', '', one.card.job));
  } else {
    node.disabled = one.kind === 'locked';
    node.append(icon(one.kind === 'new' ? 'plus' : 'lock'), part('small', '', T(one.kind === 'new' ? 'select.new' : 'select.locked')));
  }
  return node;
}

function describe(card) {
  const name = card ? nameOf(card, S.settings.hidden) : T(S.cards.length ? 'select.new' : 'select.first');
  $('who').textContent = name;
  $('who').classList.toggle('long', name.length > 18);
  $('who-small').textContent = card || S.cards.length ? '' : T('select.empty');
  $('who-job').textContent = card?.job ?? '';
  $('facts').replaceChildren(...(card ? factsOf(card, S.rules, S.settings.hidden) : []).map(([label, value]) => {
    const row = part('div');
    row.append(part('dt', '', label), part('dd', '', value));
    return row;
  }));
  $('legacy').hidden = card?.legacy !== true;
  $('play').textContent = T(card ? 'select.play' : 'form.create');
  $('remove').hidden = !card || !S.settings.canDelete;
}

/** Draw the pane and the row. */
export function draw() {
  describe(chosen());
  $('roster').replaceChildren(...seats().map(seat));
  $('roster').querySelector('[aria-selected="true"]')?.scrollIntoView({ block: 'nearest', inline: 'nearest' });
}

/** Choose a character or a free slot. */
export function pick(one, silent = false) {
  if (S.busy || one.kind === 'locked') return;
  const again = one.kind === 'new' && S.selected === null && S.slot === one.slot;
  S.selected = one.kind === 'card' ? one.card.characterId : null;
  S.slot = one.kind === 'new' ? one.slot : null;
  say('');
  draw();
  if (!silent) sound('tick');
  post('show', { characterId: S.selected });
  if (again && !silent) openForm(null);
}

/** Take what the server sent and choose `selected`, or the first free slot. */
export function takeCards(cards, slots, selected) {
  S.cards = Array.isArray(cards) ? cards : [];
  if (Number.isInteger(slots)) S.slots = slots;
  const known = S.cards.some((c) => c.characterId === selected);
  S.selected = known ? selected : null;
  S.slot = known ? null : (seats().find((s) => s.kind === 'new')?.slot ?? null);
}

function start() {
  const card = chosen();
  if (!card) {
    if (S.slot !== null) openForm(null);
  } else if (request('play', { characterId: card.characterId })) {
    sound('open');
  }
}

// ------------------------------------------------------------ deleting

export function closeQuestion() {
  $('confirm').hidden = true;
}

function ask() {
  const card = chosen();
  if (!card || S.busy) return;
  $('confirm-title').textContent = T('delete.title', { name: card.displayName });
  $('confirm-name').value = '';
  $('confirm-yes').disabled = true;
  $('confirm').hidden = false;
  $('confirm-name').focus();
}

const matches = () => $('confirm-name').value.trim().toLowerCase() === (chosen()?.displayName ?? '\0').toLowerCase();

// ------------------------------------------------------------ keys and clicks

/** Keys of this pane. True when one was used. */
export function selectKey(event) {
  const list = seats().filter((s) => s.kind !== 'locked');
  const at = list.findIndex((s) => (s.kind === 'card' ? s.card.characterId === S.selected : S.selected === null && s.slot === S.slot));
  if (event.key === 'ArrowRight' || event.key === 'ArrowLeft') {
    const to = list[at + (event.key === 'ArrowRight' ? 1 : -1)];
    if (to) pick(to);
    return true;
  }
  if (event.key === 'Enter' && !(event.target instanceof HTMLButtonElement)) {
    start();
    return true;
  }
  return false;
}

/** A click into the scene chooses the character that stands there. */
export async function clickScene(event) {
  if (S.busy) return;
  const reply = await post('point', { x: event.clientX / innerWidth, y: event.clientY / innerHeight });
  const card = S.pane === 'character' && S.cards.find((c) => c.characterId === reply.characterId);
  if (card && card.characterId !== S.selected) pick({ kind: 'card', card });
}

export function openSelect() {
  showPane('character');
  draw();
}

export function initSelect() {
  $('roster').addEventListener('wheel', (event) => { $('roster').scrollLeft += event.deltaY; }, { passive: true });
  $('play').addEventListener('click', start);
  $('remove').addEventListener('click', ask);
  $('complete').addEventListener('click', () => openForm(chosen()));
  $('confirm-no').addEventListener('click', closeQuestion);
  $('confirm-name').addEventListener('input', () => { $('confirm-yes').disabled = !matches(); });
  $('confirm').querySelector('form').addEventListener('submit', (event) => {
    event.preventDefault();
    const card = chosen();
    if (!card || !matches()) return refused('NOT_CONFIRMED');
    const confirm = $('confirm-name').value;
    closeQuestion();
    return request('delete', { characterId: card.characterId, confirm });
  });
}
