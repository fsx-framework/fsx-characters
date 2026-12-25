# Configuration

- [Change a setting](#change-a-setting)
- [What players can change](#what-players-can-change)
- [Settings](#settings): [scene](#scene), [cards](#cards), [characters](#characters), [spawn](#spawn), [back to the characters](#back-to-the-characters), [screen](#screen), [sound](#sound)
- [Colours](#colours)
- [Texts and languages](#texts-and-languages)
- [config.lua](#configlua)
- [What the core decides](#what-the-core-decides)

## Change a setting

Copy the line you want from [`settings.example.cfg`](../fsx_characters/settings.example.cfg) into your `settings.cfg` and change the value:

```cfg
setr fsx:fsx_characters:scene.name "pier"
setr fsx:fsx_characters:spawn.first "legion"
```

Then run `exec settings.cfg` in the server console. It counts for the next screen that opens.

A wrong value is ignored: the default stays, and the server console names the setting.

## What players can change

Players change these with the slider button of the screen: `scene.together`, [sound](#sound), and in [screen](#screen) everything but the title and the logo. Everything else is yours alone.

| | |
|---|---|
| Your value | What every player starts with |
| A player's value | Counts over yours, for that player. Kept on their computer, for all their characters |
| A locked setting | Your value for everyone. Players no longer see it |

Lock settings by name, or all of them with `*`:

```cfg
setr fsx:fsx_characters:locked "screen.accent screen.size"
```

## Settings

### Scene

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `scene.last` | `true` | `true`, `false` | The chosen character stands [where it left](places.md#where-the-characters-stand). `false` keeps everybody in the scene |
| `scene.name` | `airport` | an ID | The [scene](places.md#scenes-in-configlua) behind the characters: `airport`, `pier`, `rooftop`, `desert` or one of your own |
| `scene.together` | `true` | `true`, `false` | The characters of a scene together. `false` shows the chosen one only |
| `scene.gap` | `4.5` | 1–10 | Metres between two characters. They stand closer where a scene has no room |
| `scene.hour` | `-1` | -1–23 | The hour the choosing player sees. `-1` uses the hour of the scene |
| `scene.weather` | `SCENE` | `SCENE`, `EXTRASUNNY`, `CLEAR`, `CLOUDS`, `OVERCAST`, `FOGGY`, `RAIN`, `THUNDER`, `XMAS` | The weather the choosing player sees. `SCENE` uses that of the scene |

### Cards

What the screen shows of a character. The name always shows.

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `cards.job` | `true` | `true`, `false` | Job and grade |
| `cards.playtime` | `true` | `true`, `false` | Time played |
| `cards.lastPlayed` | `true` | `true`, `false` | Last played |
| `cards.birthDate` | `true` | `true`, `false` | Birth date and age |
| `cards.nationality` | `false` | `true`, `false` | Nationality |
| `cards.height` | `false` | `true`, `false` | Height |
| `cards.locked` | `0` | 0–8 | Locked slots shown after the ones a player has |

### Characters

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `characters.slots` | `4` | 1–16 | [Characters each player can have](installation.md#character-slots) |
| `characters.delete` | `true` | `true`, `false` | Players can delete their characters |
| `form.minAge` | `18` | 0–150 | Youngest age of a new character |
| `form.maxAge` | `100` | 0–150 | Oldest age |
| `form.nationality` | `true` | `true`, `false` | Ask for the nationality |
| `form.nationalityRequired` | `true` | `true`, `false` | A character cannot be made without a nationality. `false` lets players skip it |
| `form.height` | `true` | `true`, `false` | Ask for the height |
| `look.editor` | `true` | `true`, `false` | New characters choose [an outfit](appearance.md#the-look-screen). Not used while an appearance script runs |
| `look.keepClothes` | `true` | `true`, `false` | Characters come back in [the clothes they left in](appearance.md#clothes-a-character-left-in) |

The ages must be inside [those of the core](#what-the-core-decides).

### Spawn

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `spawn.choose` | `true` | `true`, `false` | Players choose where they appear. `false` always takes the last place |
| `spawn.last` | `true` | `true`, `false` | Offer the place where the character left |
| `spawn.downed` | `true` | `true`, `false` | A character that left while down returns there without a choice |
| `spawn.recent` | `0` | 0–1,440 min | Return there without a choice within this time after leaving. `0` turns it off |
| `spawn.newcomers` | `first` | `first`, `choose` | New characters start at `spawn.first`, or choose |
| `spawn.first` | `airport` | an ID | The [place](places.md) where new characters start |
| `spawn.seconds` | `120` | 15–600 s | Time to choose. Then the first place of the list is taken |

### Back to the characters

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `relog.enabled` | `true` | `true`, `false` | Players can use `/relog` |
| `relog.wait` | `5` | 0–120 s | How long they stand still first |
| `relog.downed` | `false` | `true`, `false` | Allow it while down |

### Screen

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `screen.title` | empty | a text | The name of your server, at the top left |
| `screen.logo` | empty | an address | A picture beside it: `nui://my_pictures/logo.png`, or a `https` address |
| `screen.size` | `100` | 80–130 % | Size of the screen |
| `screen.opacity` | `82` | 30–100 % | How dark the side behind the text is |
| `screen.accent` | empty | a colour | A colour such as `#2f80ed`. Empty uses `theme.accent` |
| `screen.motion` | `true` | `true`, `false` | The camera glides. `false` cuts |
| `screen.privacy` | `false` | `true`, `false` | Hide names, birth dates and numbers |
| `screen.light` | `false` | `true`, `false` | For slow computers: one character at a time, standing still, no camera motion |

### Sound

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `sound.enabled` | `true` | `true`, `false` | Sounds |
| `sound.volume` | `30` | 0–100 % | Volume |

## Colours

The screen uses the colours of [fsx_lib](https://github.com/fsx-framework/fsx-lib/blob/main/docs/configuration.md#colours). To change them for this screen only:

```cfg
setr fsx:fsx_characters:theme.accent "#2f80ed"
```

## Texts and languages

The texts are in `locales/`: English, German, Spanish and French. The server's language counts:

```cfg
setr fsx_locale "de"
```

For another language, copy `locales/en.json` to `locales/<language>.json` and translate it. A text that is missing shows in English.

## config.lua

These are not in `settings.cfg`. An update replaces the file, so note your changes. Restart the package after a change. Distances are in metres, times in milliseconds.

**Often changed**

| Key | Default | Meaning |
|---|---|---|
| `scenes` | four | [Scenes](places.md#scenes-in-configlua) |
| `places` | four | [Places](places.md#places-in-configlua) |
| `poses` | standing | How the characters stand: `{ dictionary, clip }`, in turn. `female = 'dictionary'` in it is for women |
| `numbers` | citizen ID, phone | Which `[identity.numbers.<kind>]` of `fsx.toml` a card shows, and their names |
| `nationalities` | 26 | The list in the form |
| `form.heightMin`, `form.heightMax`, `form.heightDefault` | 140, 210, 175 | Heights in centimetres. The core allows 120 to 220 |
| `peds` | male and female | [Peds](appearance.md#allowed-peds) a new character can be |
| `outfits` | four for each body | [Outfits](appearance.md#outfits) of new characters |
| `relog.command`, `relog.aliases` | `relog`, `logout` | The commands that go back to the characters |
| `admin` | `charadmin` | The command of the [owner's menu](places.md#in-the-game). `false`: none |

**Limits**

| Key | Default | Meaning |
|---|---|---|
| `bucketBase` | 40000 | Routing buckets for choosing players: this number plus their server ID |
| `saveMs` | 60000 | How often position, health and armor are saved. `0`: only when going back to the characters |
| `rate.burst`, `rate.perSecond` | 8, 2 | Requests a player can make at once, and per second after that |
| `settleMs` | 500 to 8000 | Waits before asking the core again how a change ended |
| `limits.hello` | 2000 | How often the game asks the server for the characters |
| `limits.slow` | 8000 | After this time the player reads that it takes longer |
| `limits.model`, `limits.ground` | 8000, 6000 | The longest wait for a model and for the ground of a place |
| `limits.placed` | 20000 | After this time the character counts as placed |
| `fadeMs` | 500 | How long a fade takes |

## What the core decides

The core keeps the characters, so these are in `fsx.toml`. They count for other character scripts as well. [`setup/characters.toml`](../setup/characters.toml) has them ready to copy.

| What | In `fsx.toml` | In this package |
|---|---|---|
| Youngest and oldest age | `min_age`, `max_age` of `[identity.profile]` | `form.minAge` and `form.maxAge` must be inside them |
| Citizen ID, phone and other numbers | `[identity.numbers.<kind>]` | `numbers` in [`config.lua`](#configlua): which ones a card shows |
| Items and money of a new character | `[identity.starter]` | |
| The jobs and gangs on a card | `[groups.<id>]` | `groups` of a [place](places.md) uses the same names |

Check the file after a change, then restart the core:

```sh
fsx-server check --config fsx.toml
```
