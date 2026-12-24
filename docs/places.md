# Places and scenes

A place is where a character appears. A scene is where the characters stand while a player chooses.

- [In the game](#in-the-game)
- [Places in config.lua](#places-in-configlua)
- [Places for a job or a gang](#places-for-a-job-or-a-gang)
- [Which place comes first](#which-place-comes-first)
- [New characters](#new-characters)
- [Where the characters stand](#where-the-characters-stand)
- [Scenes in config.lua](#scenes-in-configlua)

## In the game

1. Allow the command [for your admins](installation.md#install).
2. Stand where the place should be and look in the direction the character should look.
3. Type `/charadmin`, choose Places or Scenes, then New place or New scene, and give it a name.

| Entry | What it does |
|---|---|
| Go there | Brings you to it |
| Move to me | Moves it to where you stand, in the direction you look. Asks first |
| Rename | Changes the name players see. The ID stays |
| Move up in the list | Players see the list in this order |
| Remove | Takes it out of the list. Asks first |
| Back to config.lua | Forgets everything that was changed in this list. Asks first |

Changes count at once and are saved in the core. From the first change on, the saved list counts and the one in `config.lua` does not. The menu shows the ID of each entry, for `scene.name` and `spawn.first`.

There can be 48 places and 12 scenes.

## Places in config.lua

```lua
places = {
    { id = 'legion', label = 'Legion Square', x = 195.10, y = -933.80, z = 30.69, heading = 145.0 },
}
```

| Field | Meaning |
|---|---|
| `id` | Letters, digits, `_` and `-`, up to 32. Each only once |
| `label` | The name players see, up to 40 characters |
| `x`, `y`, `z` | The middle of the character, about 1 metre above the ground |
| `heading` | The direction the character looks |
| `groups` | Optional: [who sees it](#places-for-a-job-or-a-gang) |

## Places for a job or a gang

```lua
places = {
    { id = 'mission_row', label = 'Mission Row', x = 441.0, y = -982.0, z = 30.69, heading = 90.0, groups = { police = 0 } },
}
```

Only members of one of these groups see the place, from the given grade on. The names are those of `[groups]` in `fsx.toml`. Groups can only be set in `config.lua`.

Places for one character, such as a home, come from [another script](scripting.md#add-places).

## Which place comes first

The player sees this list, and the first entry is taken when the time runs out:

1. The last place, with `spawn.last`
2. Places of other scripts
3. Your places, in their order

There is no choice, and the character returns to its last place, when

- it left while down (`spawn.downed`),
- it left within the time of `spawn.recent`,
- or `spawn.choose` is `false`.

A character without a last place starts at `spawn.first` then.

## New characters

They start at `spawn.first`. With `spawn.newcomers` set to `choose`, the player chooses. See the [settings](configuration.md#spawn).

## Where the characters stand

The chosen character stands at its last place, and the screen goes there with each choice. A character stands in the scene of `scene.name` when

- it has not been played yet,
- it left in the air, in deep water, or inside a home with its own routing bucket,
- there is no room for the camera,
- or the player uses the light mode.

New characters are always made in the scene. To keep everybody in the scene, turn it off in `settings.cfg`:

```cfg
setr fsx:fsx_characters:scene.last "false"
```

## Scenes in config.lua

```lua
scenes = {
    { id = 'pier', label = 'Del Perro Pier', x = -1845.0, y = -1225.6, z = 13.02, heading = 140.0, hour = 18, weather = 'CLEAR' },
}
```

| Field | Meaning |
|---|---|
| `id`, `label`, `x`, `y`, `z`, `heading` | As for a place. The characters stand in a row around this point and look along `heading`; the camera looks back at them |
| `hour` | The hour the choosing player sees, 0 to 23 |
| `weather` | The weather the choosing player sees: one of the values of [`scene.weather`](configuration.md#scene), except `SCENE` |
| `gap` | Metres between two characters in this scene, instead of [`scene.gap`](configuration.md#scene) |
| `distance` | Metres from the camera to the characters. Without it, the camera goes back until all fit |
| `height` | How far the camera is above the middle of the characters, 0.35 by default |

Choose the scene with [`scene.name`](configuration.md#scene). Take a flat place with about 6 metres of free room in front of the characters. For four characters with the default gap, it needs 9 metres to each side. Where something stands in the way or the ground ends, the characters use the other side, and then stand closer.
