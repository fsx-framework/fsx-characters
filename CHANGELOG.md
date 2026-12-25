# Changelog

## Unreleased

- The chosen character stands where it left the game, once it was played with this version. `scene.last` turns this off.
- **Nationality:** a new character needs one. `form.nationalityRequired` makes it optional again.
- **Look:** the body follows the gender of the form, also in the editor of an appearance script. The look screen has the outfits only.
- **Peds:** new characters can be male or female only. For others, add them to `peds` in `config.lua`, or set it to `'all'`.

## 0.1.0

First version. Needs FSX Core 1.0 and fsx_lib 0.1.0 or newer.

- **Characters:** all characters of a player in one scene, or one at a time, with a camera that glides between them. Create, complete, play and delete with the typed name.
- **Slots:** how many characters each player can have, for everyone or for one player.
- **Look:** a body and an outfit for new characters, or the editor of an appearance script inside the scene. Characters come back in the clothes they left in.
- **Places:** last location, places of the owner, places for a job or a gang, and places other scripts add.
- **Back to the characters:** `/relog`, with a wait and checks of other scripts.
- **For owners:** places and scenes in the game with `/charadmin`, and settings for scene, time, weather, cards, form, spawn, colours and texts in `settings.cfg`.
- **For players:** size, colour, camera motion, sounds, hidden names and a light mode.
- **Languages:** English, German, Spanish, French.
