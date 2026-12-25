# fsx_characters

<p>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-0.2.0-CB0219?style=flat-square&labelColor=000000" alt="Version: 0.2.0"></a>
  <a href="https://github.com/fsx-framework/fsx-core"><img src="https://img.shields.io/badge/FSX_Core-1.0+-CB0219?style=flat-square&labelColor=000000" alt="FSX Core: 1.0+"></a>
  <a href="https://github.com/fsx-framework/fsx-lib"><img src="https://img.shields.io/badge/fsx__lib-0.1+-CB0219?style=flat-square&labelColor=000000" alt="fsx_lib: 0.1+"></a>
  <a href="https://docs.fivem.net/docs/"><img src="https://img.shields.io/badge/FiveM-cerulean-F40552?style=flat-square&labelColor=000000&logo=fivem&logoColor=white" alt="FiveM: cerulean"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache_2.0-555555?style=flat-square&labelColor=000000" alt="License: Apache 2.0"></a>
  <a href="https://discord.gg/6qzN7UUNaG"><img src="https://img.shields.io/badge/Discord-join-5865F2?style=flat-square&labelColor=000000&logo=discord&logoColor=white" alt="Discord: join"></a>
</p>

The character screen of FSX. Players choose or create a character and decide where it appears.

![The characters of a player](docs/images/characters.jpg)

| ![The form for a new character](docs/images/create.jpg) | ![The places](docs/images/places.jpg) |
|---|---|
| Create a character | Choose where to appear |

## Features

| | |
|---|---|
| **Choosing** | Each character where it left the game, or all in one scene with a camera that glides between them. Mouse or keyboard |
| **Creating** | Name, birth date, gender, nationality and height, checked on the server |
| **Slots** | How many characters each player can have, for everyone or for one player |
| **Look** | An outfit, or the editor of your appearance script inside the scene |
| **Places** | Last location, your places, places for a job or a gang, homes of other scripts |
| **Deleting** | With the typed name. The core keeps the character, so an owner can bring it back |
| **Going back** | `/relog` shows the characters again, without leaving the server |
| **In the game** | Owners add places and scenes with `/charadmin` |
| **Screen** | Scene, time, weather, cards, colours, logo and size, for the server and for each player |
| **Languages** | English, German, Spanish, French, and any you add |
| **Scripts** | Add places, refuse going back, react when a character enters the world |

## Requirements

| | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer |
| [fsx_lib](https://github.com/fsx-framework/fsx-lib) | 0.1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

## Quick start

1. Remove your present character script from `server.cfg`, and its table from `fsx.toml`.
2. Copy the `fsx_characters` folder into `resources`. Keep its name.
3. Add it to `server.cfg`, after the core and the library:

   ```cfg
   ensure fsx_core
   ensure fsx_lib
   ensure fsx_characters
   ```

4. Approve the package and restart the core:

   ```sh
   fsx-server resources sync --config fsx.toml --resources server-data/resources --apply --only fsx_characters
   ```

[Installation](docs/installation.md) has every step.

## Documentation

| Guide | What is in it |
|---|---|
| [Installation](docs/installation.md) | Install, character slots, update, remove |
| [Controls](docs/controls.md) | Everything a player can do |
| [Configuration](docs/configuration.md) | Every setting, colours, languages |
| [Places and scenes](docs/places.md) | Where characters appear and where they stand |
| [Appearance](docs/appearance.md) | Outfits of new characters, connect an appearance script |
| [Scripting](docs/scripting.md) | Functions and events for your own scripts |
| [Troubleshooting](docs/troubleshooting.md) | Problems and what to do |

## Repository layout

| Path | Contents |
|---|---|
| `fsx_characters/` | The resource to install |
| `fsx_characters/settings.example.cfg` | Every setting, ready to copy |
| `setup/` | Ages, numbers and the start of new characters for `fsx.toml`, ready to copy |
| `docs/` | The guides |

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities privately, as described in [SECURITY.md](SECURITY.md). For questions, join the [Discord](https://discord.gg/6qzN7UUNaG).

## License

[Apache License 2.0](LICENSE).

FSX is an independent project. It is not affiliated with Rockstar Games, Take-Two Interactive or Cfx.re.
