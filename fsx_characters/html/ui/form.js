// SPDX-License-Identifier: Apache-2.0
// The identity form, for a new character or one that has none yet. The
// person in the scene follows the gender.

import 'fsx-lib/components/date-field.js';
import 'fsx-lib/components/search-select.js';
import 'fsx-lib/components/select.js';
import { post } from 'fsx-lib/lib/nui.js';
import { rangeFill } from 'fsx-lib/lib/meter.js';
import { ageFrom, birthRange, checkProfile, GENDERS } from '../lib/profile.js';
import { T } from '../lib/texts.js';
import { openSelect } from './select.js';
import { $, request, S, say, showPane, sound } from './state.js';

let owner = null; // the character that gets an identity, or null for a new one
let touched = new Set(); // fields whose problem may show
let nationality = null;

function values() {
  return {
    firstName: $('first').value, lastName: $('last').value, birthDate: $('birth').value, gender: $('gender').value,
    nationality, heightCm: Number($('height').value),
  };
}

function problemText(code) {
  const { minAge, maxAge, heightMin, heightMax } = S.rules;
  if (code === 'height') return T('problem.height', { min: heightMin, max: heightMax });
  return T(`problem.${code}`, { min: minAge, max: maxAge });
}

function check() {
  const { problems = {} } = checkProfile(values(), S.rules);
  for (const line of $('form').querySelectorAll('.problem')) {
    const code = touched.has(line.dataset.for) ? problems[line.dataset.for] : undefined;
    line.textContent = code ? problemText(code) : '';
    line.closest('.field').classList.toggle('wrong', Boolean(code));
  }
}

function numbers() {
  const age = ageFrom($('birth').value, S.rules);
  $('age').textContent = age === null ? '' : T('form.age', { n: age });
  const height = $('height');
  $('height-out').textContent = `${height.value} cm`;
  height.style.setProperty('--fill', String(rangeFill(Number(height.value), S.rules.heightMin, S.rules.heightMax)));
}

/** Open the form; `card` is a character without an identity, or null. */
export function openForm(card) {
  if (S.busy) return;
  owner = card;
  touched = new Set();
  const { rules } = S;
  const range = birthRange(rules);
  const [first = '', ...rest] = (card?.displayName ?? '').split(' ');
  $('first').value = first;
  $('last').value = rest.join(' ');
  for (const [name, value] of Object.entries({ min: range.min, max: range.max, value: range.start })) $('birth').setAttribute(name, value);
  $('gender').options = GENDERS.map((value) => ({ value, label: T(`form.${value}`) }));
  $('gender').value = 'female';
  nationality = null;
  $('nationality').options = rules.nationalities.map((n) => ({ value: n, label: n }));
  $('nationality').value = null;
  $('nationality').setAttribute('placeholder', T('form.nationality_hint'));
  Object.assign($('height'), { min: rules.heightMin, max: rules.heightMax, value: rules.heightDefault });
  $('nationality-field').hidden = !rules.nationality;
  $('height-field').hidden = !rules.height;
  $('form-title').textContent = T(card ? 'form.complete' : 'form.title');
  $('submit').textContent = T(card ? 'form.save' : 'form.create');
  say('');
  showPane('form');
  numbers();
  check();
  $('first').focus();
  if (!card) post('show', { gender: 'female' });
}

export function closeForm() {
  if (S.busy && !S.made) return;
  openSelect();
  post('show', { characterId: S.selected });
}

function submit(event) {
  event.preventDefault();
  touched = new Set(['firstName', 'lastName', 'birthDate', 'gender', 'nationality', 'heightCm']);
  check();
  const { profile, problems } = checkProfile(values(), S.rules);
  if (problems) return sound('refuse');
  if (owner) return request('profile', { characterId: owner.characterId, profile });
  return request('create', { slot: S.slot, profile });
}

export function initForm() {
  $('form').addEventListener('submit', submit);
  $('form-back').addEventListener('click', closeForm);
  const fields = { first: 'firstName', last: 'lastName' };
  for (const [id, field] of Object.entries(fields)) {
    $(id).addEventListener('input', check);
    $(id).addEventListener('blur', () => {
      if ($(id).value !== '') touched.add(field);
      check();
    });
  }
  $('birth').addEventListener('change', () => {
    touched.add('birthDate');
    numbers();
    check();
  });
  $('gender').addEventListener('change', (event) => {
    check();
    if (!owner) post('show', { gender: event.detail.value });
  });
  $('nationality').addEventListener('change', (event) => {
    nationality = event.detail.value;
    check();
  });
  $('height').addEventListener('input', numbers);
}
