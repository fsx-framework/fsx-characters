-- SPDX-License-Identifier: Apache-2.0
-- fsx_characters: choosing, making and deleting characters, their look, and
-- the place where they appear.
fx_version 'cerulean'
game 'gta5'

version '0.1.0'
fsx_sdk '>=1.0.0 <2.0.0'
description 'FSX characters'

-- What this package may do, approved by the server owner with
-- `fsx-server resources sync`:
--   character.*           list, make, delete and choose characters
--   profile.*, groups.read  the details on the cards, and group places
--   session.*             the last place, health and armor
--   data.read, data.write   the look of each character
--   data.*_shared         places and scenes changed in the game
--   operation.*           the outcome of a request without an answer
fsx_requires { 'identity', 'groups' }
fsx_grants {
    'character.select', 'character.create', 'character.delete',
    'profile.read', 'profile.lookup', 'groups.read',
    'session.read', 'session.write', 'data.read', 'data.write',
    'data.read_shared', 'data.write_shared', 'operation.read', 'operation.resolve',
}

-- fsx_core cannot be a `dependency` here: it is server only, and this
-- package has client scripts. Ensure it before this one in server.cfg.
dependency 'fsx_lib'
nui_callback_strict_mode 'true'

fsx_settings 'settings.json'
shared_script 'config.lua'
shared_script '@fsx_lib/modules/options/shared.lua'
shared_script 'shared/look.lua'
shared_script 'shared/provider.lua'

server_script '@fsx_core/server/sdk.lua'
server_script 'server/checks.lua'
server_script 'server/ops.lua'
server_script 'server/cards.lua'
server_script 'server/looks.lua'
server_script 'server/places.lua'
server_script 'server/main.lua'
server_script 'server/play.lua'
server_script 'server/requests.lua'
server_script 'server/relog.lua'
server_script 'server/api.lua'
server_script 'server/admin.lua'

client_script '@fsx_core/client/sdk.lua'
client_script '@fsx_lib/modules/style/theme.lua'
client_script 'client/load.lua'
client_script 'client/dress.lua'
client_script 'client/camera.lua'
client_script 'client/stage.lua'
client_script 'client/page.lua'
client_script 'client/follow.lua'
client_script 'client/main.lua'
client_script 'client/places.lua'
client_script 'client/look.lua'
client_script 'client/clothes.lua'
client_script 'client/admin.lua'

ui_page 'html/index.html'

files {
    'settings.json',
    'locales/*.json',
    'html/index.html',
    'html/css/screen.css',
    'html/css/panel.css',
    'html/css/drawer.css',
    'html/app.js',
    'html/lib/*.js',
    'html/ui/*.js',
}
