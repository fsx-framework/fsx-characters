// SPDX-License-Identifier: Apache-2.0
// The checks of the identity form, for an answer while typing. The server
// checks again and the core decides. Pure.

import { ageOn, birthBounds, iso, parseIso } from 'fsx-lib/lib/date.js';

export const GENDERS = Object.freeze(['female', 'male']);
const NAME = /^[\p{L}\p{M} '-]+$/u;

/** What is wrong with a part of the name: `required`, `long`, `letters`, or null. */
export function nameProblem(text) {
  const t = typeof text === 'string' ? text.trim() : '';
  if (t === '') return 'required';
  if ([...t].length > 32) return 'long';
  return NAME.test(t) && /\p{L}/u.test(t) ? null : 'letters';
}

const whole = (v, fallback, min, max) => (Number.isInteger(v) && v >= min && v <= max ? v : fallback);

/** The rules of the form from the server, each with a default. */
export function rulesOf(raw) {
  const r = raw !== null && typeof raw === 'object' ? raw : {};
  const minAge = whole(r.minAge, 18, 0, 150);
  const heightMin = whole(r.heightMin, 120, 120, 220);
  const heightMax = Math.max(heightMin, whole(r.heightMax, 220, 120, 220));
  return Object.freeze({
    today: parseIso(r.today) || parseIso(new Date().toISOString().slice(0, 10)),
    minAge, maxAge: Math.max(minAge, whole(r.maxAge, 100, 0, 150)),
    height: r.height !== false, heightMin, heightMax,
    heightDefault: Math.min(heightMax, Math.max(heightMin, whole(r.heightDefault, 175, 120, 220))),
    nationality: r.nationality !== false, nationalityRequired: r.nationalityRequired === true,
    nationalities: Array.isArray(r.nationalities) ? r.nationalities.filter((n) => typeof n === 'string') : [],
  });
}

/** The first and last possible birth date and the one shown first. */
export function birthRange(rules) {
  const { min, max } = birthBounds(rules.today, rules.minAge, rules.maxAge);
  const age = Math.min(rules.maxAge, Math.max(rules.minAge, 25));
  return { min: iso(min), max: iso(max), start: iso(birthBounds(rules.today, age, age).max) };
}

/** Full years on the server's day, or null. */
export function ageFrom(birthDate, rules) {
  const birth = parseIso(birthDate);
  return birth ? ageOn(birth, rules.today) : null;
}

/** `{ profile }` to send, or `{ problems }` with a code for each field. */
export function checkProfile(form, rules) {
  const problems = {};
  for (const key of ['firstName', 'lastName']) {
    const problem = nameProblem(form[key]);
    if (problem) problems[key] = problem;
  }
  const [firstName, lastName] = [form.firstName, form.lastName].map((t) => String(t ?? '').trim());
  if (!problems.firstName && !problems.lastName && [...`${firstName} ${lastName}`].length > 48) problems.lastName = 'long';
  const age = ageFrom(form.birthDate, rules);
  if (!parseIso(form.birthDate)) problems.birthDate = 'required';
  else if (age === null || age < rules.minAge || age > rules.maxAge) problems.birthDate = 'age';
  if (!GENDERS.includes(form.gender)) problems.gender = 'choose';
  const profile = { firstName, lastName, birthDate: form.birthDate, gender: form.gender };
  if (rules.nationality && rules.nationalityRequired && !form.nationality) problems.nationality = 'choose';
  if (rules.nationality && form.nationality) profile.nationality = form.nationality;
  if (rules.height) {
    const height = Number(form.heightCm);
    if (!Number.isInteger(height) || height < rules.heightMin || height > rules.heightMax) problems.heightCm = 'height';
    profile.heightCm = height;
  }
  return Object.keys(problems).length > 0 ? { problems } : { profile };
}
