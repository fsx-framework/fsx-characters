# Scripting

To read a player's character, job or money, use the [functions of the core](https://github.com/fsx-framework/fsx-core/blob/main/docs/scripting.md#server-functions). This guide is about what the character screen adds.

- [Functions](#functions)
- [Events](#events)
- [When a character is in the world](#when-a-character-is-in-the-world)
- [Add places](#add-places)
- [Refuse going back](#refuse-going-back)
- [States](#states)
- [Appearance scripts](#appearance-scripts)

## Functions

On the server: `exports.fsx_characters:getCharacter(source)`.

| Function | What it does | Returns |
|---|---|---|
| `getCharacter(source)` | The [character](#when-a-character-is-in-the-world) a player plays | A table, or `nil` |
| `getState(source)` | What the player does now | `idle`, `selecting`, `joining`, `looking`, `placing`, `spawning`, `playing`, `leaving`, or `nil` |
| `logout(source)` | Saves the character and shows the characters. Does not wait and does not ask the [checks](#refuse-going-back) | `true`, or `false` and a code |
| `openSelect(source)` | The same, also for a player without a character | `true`, or `false` and a code |
| `addPlaces(places)` | [Adds places](#add-places) | `false` if `places` is not a function |
| `removePlaces()` | Takes them away again | `true` |
| `addRelogCheck(check)` | [Refuses `/relog`](#refuse-going-back) | `false` if `check` is not a function |

On the client:

| Function | Returns |
|---|---|
| `isOpen()` | `true` while a screen of the package is open |

| Code | Meaning |
|---|---|
| `NOT_PLAYING` | The player is not in the world with a character |
| `NOT_FOUND` | There is no such player |
| `BUSY` | The player is choosing already |

Add `dependency 'fsx_characters'` to the `fxmanifest.lua` of a script that uses them.

## Events

On the server, with `AddEventHandler`:

| Event | Arguments | When |
|---|---|---|
| `fsx_characters:selected` | `source`, `character`, `place` | A character is in the world |
| `fsx_characters:loggedOut` | `source`, `characterId` | A player goes back to the characters |
| `fsx_characters:created` | `source`, `characterId` | A character was created |
| `fsx_characters:deleted` | `source`, `characterId` | A character was deleted |

A player who leaves the server does not raise `loggedOut`. Use `playerDropped` for that.

On the client, `playerSpawned` runs when the character is in the world, as with `spawnmanager`.

## When a character is in the world

```lua
AddEventHandler('fsx_characters:selected', function(source, character, place)
    if character.isNew then
        startTutorial(source, character.firstName)
    end
end)
```

| `character` | |
|---|---|
| `characterId`, `displayName` | |
| `firstName`, `lastName`, `birthDate`, `gender` | `birthDate` is `YYYY-MM-DD`, `gender` is `male` or `female` |
| `nationality`, `heightCm` | If the player gave them |
| `numbers` | The core's numbers, such as `numbers.citizen` |
| `job` | Job and grade as a text |
| `isNew` | `true` the first time, right after it was created |

| `place` | |
|---|---|
| `kind` | `last`, `place` or `script` |
| `id` | The ID of the place |
| `resource` | The script that added it, for `script` |
| `label` | Its name |

## Add places

The function runs on the server each time a character is about to choose a place. It returns the places for this character:

```lua
exports.fsx_characters:addPlaces(function(source, character)
    local home = homeOf(character.characterId)
    if not home then return {} end
    return {
        { id = home.id, label = home.name, x = home.x, y = home.y, z = home.z, heading = home.heading },
    }
end)

AddEventHandler('fsx_characters:selected', function(source, character, place)
    if place.resource == GetCurrentResourceName() then enterHome(source, place.id) end
end)
```

- With `first = true`, a new character starts there without a choice. That is for a script that gives everybody a first flat.
- A script adds up to 32 places. One without a label or with a position off the map is left out.
- If the function fails, the other places still show.
- When your script stops, its places go away.

## Refuse going back

A check runs when a player types `/relog`, and again after the wait. Return `false` and a reason:

```lua
exports.fsx_characters:addRelogCheck(function(source)
    if isFighting(source) then return false, 'Not during a fight.' end
end)
```

- Answer at once, without `Wait` or a database.
- If a check fails with an error, the player stays in the world.
- When your script stops, its checks end.

## States

| State | On | Meaning |
|---|---|---|
| `fsx:choosing` | The player | `true` until the character is in the world |

Use it to leave players alone who are not in the world yet, for example in an anticheat or a weather script:

```lua
if LocalPlayer.state['fsx:choosing'] then return end
```

While choosing, each player is alone in a routing bucket: 40000 plus their server ID. No other script should use these buckets. Afterwards the player is in bucket 0.

## Appearance scripts

See [Appearance](appearance.md#connect-an-appearance-script).
