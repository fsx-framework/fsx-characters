# Appearance

- [The look screen](#the-look-screen)
- [Allowed peds](#allowed-peds)
- [Outfits](#outfits)
- [Clothes a character left in](#clothes-a-character-left-in)
- [Connect an appearance script](#connect-an-appearance-script)

## The look screen

A new character has the body of its gender and chooses one of the [outfits](#outfits) before it enters the world. The look is saved in the core, with the character.

`look.editor` set to `false` turns the choice off. Characters then wear the game's standard clothes until another script dresses them.

For parents, face, hair, tattoos and shops, add an [appearance script](#connect-an-appearance-script). Its editor opens here instead.

## Allowed peds

A new character is the male or the female character of GTA Online, as its gender says. To allow other peds, add them to the list in `config.lua`:

```lua
Config.peds = { 'mp_m_freemode_01', 'mp_f_freemode_01', 'a_c_cat_01' }
```

| `peds` | A new character can be |
|---|---|
| A list of names | The character of its gender, or one of the others in the list. The default has the male and the female character only, so there is nothing to choose |
| `'all'` | Every ped of the game, for both genders |

The character starts with the body of its gender, or with one from the list when that body is not allowed. With a single ped in the list, players choose no body.

The server checks the choice. Characters that exist keep their ped.

The look screen of this package has outfits only. Players choose another ped in the editor of an [appearance script](#connect-an-appearance-script).

## Outfits

The outfits are in `config.lua`, for each body:

```lua
Config.outfits.male[1] = {
    label = 'Work',
    wear = { [3] = { 0, 0 }, [4] = { 0, 0 }, [6] = { 1, 0 }, [8] = { 15, 0 }, [11] = { 0, 0 } },
}
```

`label` is a text, or a key of `locales/`. `wear` lists [components of the game](https://docs.fivem.net/natives/?_0x262B14F48D29DE80) as `[component] = { drawable, texture }`:

| Component | |
|---|---|
| 3 | Arms |
| 4 | Trousers |
| 6 | Shoes |
| 8 | Undershirt |
| 11 | Top |

The first outfit is what a new character wears when the screen opens.

## Clothes a character left in

With `look.keepClothes`, a character stands on the screen, and comes back, in the clothes it wore last. The face and the hair stay those that were saved.

A clothing script can report a change at once, on the client:

```lua
TriggerEvent('fsx_characters:clothesChanged')
```

Without it, a change is noticed within 30 seconds.

## Connect an appearance script

An appearance script takes over the looks when it has one of these lines in its `fxmanifest.lua`:

| Line | When a new character makes its look |
|---|---|
| `fsx_looks 'scene'` | Before it enters the world. The editor opens in the scene of the characters |
| `fsx_looks 'yes'` | After it entered the world |

The look is a table of the script's own form, up to 32 KB, with the field `model`. Start the script before players join. Its look counts from the next character that is loaded.

### Both

| Side | Export | What it does |
|---|---|---|
| Server | `getPlayerAppearance(source)` | Returns the look of the player's loaded character, or `nil` for one without a look |
| Client | `setPedAppearance(ped, look)` | Puts a look on a ped, also on one that is not the player's |
| Client | `getPedAppearance(ped)` | Returns the look a ped has now |

```lua
exports('getPlayerAppearance', function(source)
    return Looks[source]
end)
```

If the script also raises `<its name>:changed` on the client, a change of the clothes is noticed at once.

### In the world

| Side | Export | What it does |
|---|---|---|
| Server | `openCreation(source, gender)` | Opens its creation for a character without a look. Called when the character is in the world. `gender` is `'Male'` or `'Female'` |

### In the scene

| Side | Export | What it does |
|---|---|---|
| Client | `openCreation(options)` | Opens the editor and fades the screen in. Returns `true` when it is open. The screen is dark then, and the player's ped stands frozen in the scene with the model of the gender |
| Client | `isOpen()` | `true` until the editor gave the camera and the mouse back |
| Client | `closeEditor()` | Closes it without saving |
| Server | `limitBodies(source, models)` | Called before the editor opens: what the player may choose. `models` is `'all'` or a list of ped names, see [Allowed peds](#allowed-peds) |
| Server | `getWornAppearance(source, worn, kept)` | Returns the saved look in the clothes of `worn`. With `kept = false`, `worn` came from the player's game: take only clothes the character may have. With `kept = true`, it is what this export returned when the character was played last |

| `options` | |
|---|---|
| `name`, `model` | Name and body of the character |
| `heading` | Where the ped looks |
| `sky` | `{ hour, weather }` of the scene |
| `back` | `true`: the player can go back to the characters |

When the player is done, the editor leaves a dark screen and a frozen ped. On the server it raises one of these events:

| Event | Arguments | When |
|---|---|---|
| `<its name>:created` | `source` | The look is saved |
| `<its name>:creationLeft` | `source` | The player went back |

If the editor cannot open, the character enters the world without a look and is asked again the next time.
