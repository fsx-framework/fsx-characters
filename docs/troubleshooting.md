# Troubleshooting

Look at the server console first. Lines of the package start with `[fsx_characters]`.

- [Joining](#joining)
- [Characters](#characters)
- [Look](#look)
- [Places and scenes](#places-and-scenes)
- [Settings](#settings)

## Joining

| Problem | What to do |
|---|---|
| "The server is loading your characters. This takes longer than usual." | The core does not know the player yet. Is it running? Is `fsx_core` started? The screen goes on by itself as soon as the core answers |
| "... chooses characters too." in the console | Two character scripts run. Remove one from `server.cfg` |
| The player falls, or appears without a choice | Another script places players when they join. Remove it, or turn its spawn off |
| "groups.read needs module groups" when you approve the package | Add `"groups"` to `modules` in `fsx.toml` |
| "Your characters could not be loaded (FORBIDDEN)." | [Approve the package](installation.md#install), then restart the core |
| The loading screen stays | Look at the client console (F8). A script with an error can stop the loading screen of its own |

## Characters

| Problem | What to do |
|---|---|
| "This age is not allowed." | `form.minAge` and `form.maxAge` must be inside `min_age` and `max_age` of `[identity.profile]` in `fsx.toml` |
| "The server does not accept this." | The core refused the identity. Its rules are in `[identity.profile]` |
| "The server has not answered yet." | The core did not answer in time. The request is not lost: what came of it is asked again with the next one. A character is never made twice |
| No Citizen ID or phone number | Add `[identity.numbers.citizen]` and `[identity.numbers.phone]` to `fsx.toml`, as in [`setup/characters.toml`](../setup/characters.toml), or change `numbers` in [`config.lua`](configuration.md#configlua) |
| No job or time played | They show after the character was played once with this package |
| A player deleted a character by mistake | Stop the core and use `fsx-server characters restore`. See the [core's guide](https://github.com/fsx-framework/fsx-core/blob/main/docs/operations.md) |
| "You already have as many characters as you can have." | Raise `characters.slots`, or give this player a number of their own. See [Character slots](installation.md#character-slots) |

## Look

| Problem | What to do |
|---|---|
| A new character is not asked for its look | It has one already, `look.editor` is `false`, or an [appearance script](appearance.md#connect-an-appearance-script) does not open its own |
| A character wears something else on the screen | A clothing script changed it less than 30 seconds before the player left. See [Clothes a character left in](appearance.md#clothes-a-character-left-in) |
| An outfit has holes at the arms | Component 3 must fit the top. See [Outfits](appearance.md#outfits) |

## Places and scenes

| Problem | What to do |
|---|---|
| "Last location" is missing | The character was never saved in the world, or `spawn.last` is `false` |
| `/charadmin` does nothing | `add_ace group.admin command.charadmin allow` is missing, or you are not in `group.admin` |
| Changes in `config.lua` do not show | The list was changed in the game. Use Back to config.lua in `/charadmin` |
| Characters float or stand in the ground | Set the scene again with Move to me, on flat ground |
| Characters stand close together | The scene has no room beside the point, or `scene.gap` is small. Choose a more open point |
| Something is in front of the camera | Choose another point, or set `distance` of the [scene](places.md#scenes-in-configlua) |

## Settings

| Problem | What to do |
|---|---|
| A setting does not change | Run `exec settings.cfg` in the server console. The line needs `setr`, and no `#` in front |
| One player sees another look | They chose it themselves. [Lock the setting](configuration.md#what-players-can-change) to use yours |
| The logo does not show | Use `nui://<resource>/<file>` and list the file in `files` of that resource, or a `https` address |

Still stuck? Ask on the [Discord](https://discord.gg/6qzN7UUNaG).
