// SPDX-License-Identifier: Apache-2.0
// The settings of the screen, each checked and with a default. Pure.

const bool = (v, fallback) => (typeof v === 'boolean' ? v : fallback);
const num = (v, fallback, min, max) => (typeof v === 'number' && v >= min && v <= max ? v : fallback);

/** A picture of this server: `nui://`, `https://cfx-nui-`, or none. */
export function logoOf(text) {
  const t = typeof text === 'string' ? text.trim() : '';
  if (/^nui:\/\/[\w-]+\/[\w./-]+$/.test(t)) return t.replace(/^nui:\/\/([\w-]+)\//, 'https://cfx-nui-$1/');
  return /^https:\/\/[\w.-]+\/[^\s"'()\\]+$/.test(t) ? t : '';
}

export function settingsOf(raw) {
  const { screen = {}, sound = {}, canDelete } = raw !== null && typeof raw === 'object' ? raw : {};
  return Object.freeze({
    title: typeof screen.title === 'string' ? screen.title : '',
    logo: logoOf(screen.logo),
    accent: /^#[0-9a-f]{6}$/i.test(screen.accent ?? '') ? screen.accent : '',
    size: num(screen.size, 100, 80, 130),
    opacity: num(screen.opacity, 82, 30, 100),
    motion: bool(screen.motion, true) && !bool(screen.light, false),
    hidden: bool(screen.privacy, false),
    volume: bool(sound.enabled, true) ? num(sound.volume, 30, 0, 100) : 0,
    canDelete: bool(canDelete, true),
  });
}
