# Installation

- [Before you start](#before-you-start)
- [Install](#install)
- [Check that it works](#check-that-it-works)
- [Character slots](#character-slots)
- [Leave parts out](#leave-parts-out)
- [Update](#update)
- [Remove](#remove)

## Before you start

| You need | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer, with the modules `identity` and `groups` |
| [fsx_lib](https://github.com/fsx-framework/fsx-lib) | 0.1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

`fsx.toml` needs this line, so that you can approve packages:

```toml
resource_policy = "resources.approved.toml"
```

The command in step 4 of [Install](#install) creates that file. On a new server, run it before `fsx-server provision` and `fsx-server init`.

**Only one script may choose characters.** Remove `character_selector`, `fsx_selector` or any other character script from `server.cfg`. Also remove its table, such as `[resources.fsx_selector]`, from `fsx.toml`. The same goes for scripts that place players when they join.

## Install

1. Copy the `fsx_characters` folder into your server's `resources`. Keep the folder name.

2. Add it to `server.cfg`, after the core and the library:

   ```cfg
   exec settings.cfg

   ensure fsx_core
   ensure fsx_lib
   set fsx_presentation fsx_lib
   ensure fsx_characters
   ```

3. To add [places and scenes in the game](places.md#in-the-game), allow the command for your admins:

   ```cfg
   add_ace group.admin command.charadmin allow
   ```

4. Approve the package:

   ```sh
   fsx-server resources sync --config fsx.toml --resources server-data/resources --apply --only fsx_characters
   ```

5. Check the file, then restart the core and the server:

   ```sh
   fsx-server check --config fsx.toml
   ```

`spawnmanager` can stay. The package turns its automatic spawn off.

## Check that it works

1. Join the server. Your characters stand in a scene at the airport. Without one, the screen offers to create the first.
2. Create a character, choose its body and outfit and press Done. It appears at the airport.
3. Walk a few steps, stop and type `/relog`. After five seconds you see your characters again.
4. Press Play. "Last location" is the first place of the list.

## Character slots

Every player can have four characters. Set another number, from 1 to 16, in `settings.cfg`:

```cfg
setr fsx:fsx_characters:characters.slots "2"
```

It counts from the next time a player sees the characters. Nobody loses a character: a player who has more keeps them and cannot create another. FSX Core 1.0 allows up to 4.

One player can have a number of their own. It counts instead of the one above. Set it while the core is stopped:

```sh
fsx-server accounts slots --config fsx.toml --account <account ID> --slots 6 --reason "more slots" --operator <your name>
```

`fsx-server characters list --config fsx.toml` shows the account IDs. A script can do the same with `FSX.character.setSlots`. The change counts from the player's next connection. With FSX Core 1.0, a player whose own number is 4 gets `characters.slots`.

`cards.locked` shows [locked slots](configuration.md#cards) after the ones a player has, for example when more can be earned.

## Leave parts out

| Without | Set in `settings.cfg` |
|---|---|
| The choice of an outfit | `setr fsx:fsx_characters:look.editor "false"` |
| The choice of a place | `setr fsx:fsx_characters:spawn.choose "false"` |
| Deleting characters | `setr fsx:fsx_characters:characters.delete "false"` |
| `/relog` | `setr fsx:fsx_characters:relog.enabled "false"` |

## Update

1. Read the [changelog](../CHANGELOG.md).
2. Note what you changed in `config.lua`.
3. Replace the folder and make those changes again. `settings.cfg` and the places and scenes you added in the game stay as they are.
4. Approve the package again, then restart the core and the server.

## Remove

Remove the `ensure` line and the folder, and add another script that chooses characters. The characters stay in the core's database.
