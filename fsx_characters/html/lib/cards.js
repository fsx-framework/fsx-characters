// SPDX-License-Identifier: Apache-2.0
// What the screen says about the characters. Pure.

import { ageFrom } from './profile.js';
import { dateText, T } from './texts.js';

/** "12 min" or "3 h 05 min"; "Not yet" for a new character. */
export function playtimeText(seconds) {
  const minutes = Math.floor((seconds > 0 ? seconds : 0) / 60);
  if (minutes === 0) return T('time.new');
  if (minutes < 60) return T('time.minutes', { m: minutes });
  return T('time.hours', { h: Math.floor(minutes / 60), m: String(minutes % 60).padStart(2, '0') });
}

/** "Today", "Yesterday", "5 days ago", or the date after a month. */
export function lastPlayedText(seconds, now = new Date()) {
  const then = new Date(seconds * 1000);
  const day = (d) => Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000;
  const days = day(now) - day(then);
  if (days <= 0) return T('time.today');
  if (days === 1) return T('time.yesterday');
  if (days <= 30) return T('time.days', { n: days });
  const two = (n) => String(n).padStart(2, '0');
  return dateText(`${then.getFullYear()}-${two(then.getMonth() + 1)}-${two(then.getDate())}`);
}

/** The name to show; only its first letters while names are hidden. */
export function nameOf(card, hidden) {
  const name = String(card.displayName ?? '');
  return hidden ? name.split(/\s+/).filter(Boolean).map((part) => `${[...part][0]}.`).join(' ') : name;
}

/** The facts of a character as `[label, value]`, as far as they are known. */
export function factsOf(card, rules, hidden) {
  const out = [];
  if (card.birthDate && !hidden) {
    const age = ageFrom(card.birthDate, rules);
    out.push([T('card.born'), dateText(card.birthDate)]);
    if (age !== null) out.push([T('card.age'), String(age)]);
  }
  if (card.nationality) out.push([T('card.nationality'), card.nationality]);
  if (card.heightCm) out.push([T('card.height'), `${card.heightCm} cm`]);
  if (Number.isFinite(card.playtimeSeconds)) out.push([T('card.playtime'), playtimeText(card.playtimeSeconds)]);
  if (Number.isFinite(card.lastPlayed)) out.push([T('card.last'), lastPlayedText(card.lastPlayed)]);
  for (const n of Array.isArray(card.numbers) && !hidden ? card.numbers : []) out.push([n.label, n.value]);
  return out;
}

/**
 * The row below: every slot in order as `{ kind, slot, card }`. A character
 * in a slot above the player's own ones stays and counts as one of them;
 * locked slots come last.
 */
export function seatsOf(cards, slots, locked = 0) {
  const bySlot = new Map(cards.map((c) => [c.slot, c]));
  const last = Math.max(slots, ...bySlot.keys());
  const out = [];
  let free = slots - cards.length;
  for (let slot = 1; slot <= last; slot += 1) {
    const card = bySlot.get(slot);
    if (card) out.push({ kind: 'card', slot, card });
    else if (slot <= slots && free > 0) { out.push({ kind: 'new', slot }); free -= 1; }
  }
  for (let i = 1; i <= Math.min(locked, 16 - last); i += 1) out.push({ kind: 'locked', slot: last + i });
  return out;
}
