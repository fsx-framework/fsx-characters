-- SPDX-License-Identifier: Apache-2.0
-- The page of this package: its texts, its settings, and what it shows
-- now. A page that loads late gets the current screen when it is ready.

Page = { open = false }

local RES = GetCurrentResourceName()
local current -- the last screen, sent again to a page that starts late

function Page.send(kind, data)
    local message = { fsx = 1, type = kind }
    for k, v in pairs(data or {}) do message[k] = v end
    SendNUIMessage(message)
end

--- Show screen `kind` and give the page the mouse and the keys.
function Page.show(kind, data)
    current = { kind = kind, data = data }
    Page.open = true
    Page.send(kind, data)
    SetNuiFocus(true, true)
end

function Page.close()
    current = nil
    if not Page.open then return end
    Page.open = false
    SetNuiFocus(false, false)
    Page.send('close')
end

local function readTexts(lang, into)
    local ok, all = pcall(json.decode, LoadResourceFile(RES, ('locales/%s.json'):format(lang)) or 'null')
    for key, text in pairs(ok and type(all) == 'table' and all or {}) do
        if type(text) == 'string' then into[key] = text end
    end
end

--- Every text, in the server's language and otherwise in English.
local function texts()
    local out, lang = {}, GetConvar('fsx_locale', 'en')
    readTexts('en', out)
    if lang ~= 'en' and lang:match('^[%a_-]+$') then readTexts(lang, out) end
    return out, lang
end

local function look()
    Page.send('settings', {
        screen = Config.screen, sound = Config.sound, together = Config.scene.together,
        canDelete = Config.characters.delete,
    })
end

RegisterNUICallback('ready', function(_, cb)
    local all, lang = texts()
    Page.send('texts', { texts = all, language = lang })
    look()
    if current then Page.send(current.kind, current.data) end
    cb({ ok = true })
end)

FSXOptions.onChange(function(changed)
    look()
    if (changed['scene.last'] or changed['scene.together'] or changed['scene.gap'] or changed['screen.light']) and Main and Main.redraw then CreateThread(Main.redraw) end
end)

-- The player's own settings: { key, value } changes one, { key } goes back
-- to the server's, { all = true } does that for all. Nothing only reads.
RegisterNUICallback('setting', function(data, cb)
    if type(data) ~= 'table' then return cb({ ok = false }) end
    if data.all == true or type(data.key) == 'string' then
        local key = data.all ~= true and data.key or nil
        if not FSXOptions.choose(key, key and data.value) then return cb({ ok = false }) end
    end
    cb({ ok = true, view = FSXOptions.view() })
end)

--- Whether a screen of this package is open.
exports('isOpen', function() return Page.open end)
