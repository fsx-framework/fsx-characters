-- SPDX-License-Identifier: Apache-2.0
-- Functions for other scripts (docs/scripting.md).

local RES = GetCurrentResourceName()

local function session(src)
    return Chars.sessions[Checks.int(src) or 0]
end

local function playing(src)
    local s = session(src)
    return s and s.phase == 'playing' and Chars.same(FSX.actor(s.source), s.play.actor) and s or nil
end

--- Save, log out and show the characters. The command's checks and wait do
--- not count here.
local function logout(src)
    local s = playing(src)
    if not s then return false, 'NOT_PLAYING' end
    CreateThread(function() Chars.logout(s.source) end)
    return true
end
exports('logout', logout)

--- Show the characters, whatever the player does now.
exports('openSelect', function(src)
    src = Checks.int(src)
    if not src or not GetPlayerName(src) then return false, 'NOT_FOUND' end
    if playing(src) then return logout(src) end
    local s = session(src)
    if s and s.phase ~= 'idle' then return false, 'BUSY' end
    CreateThread(function() Chars.open(src) end)
    return true
end)

--- The character a player plays, as a copy, or nil.
exports('getCharacter', function(src)
    local s = playing(src)
    return s and Chars.copy(s.play.character) or nil
end)

--- The phase of a player: `idle`, `selecting`, `joining`, `looking`,
--- `placing`, `spawning`, `playing` or `leaving`. Nil for nobody.
exports('getState', function(src)
    local s = session(src)
    return s and s.phase or nil
end)

local function register(add)
    return function(fn)
        if type(fn) ~= 'function' and type(fn) ~= 'table' then return false end
        add(GetInvokingResource() or RES, fn)
        return true
    end
end
exports('addRelogCheck', register(Relog.add))
exports('addPlaces', register(Places.add))
exports('removePlaces', function()
    Places.remove(GetInvokingResource() or RES)
    return true
end)

AddEventHandler('onResourceStop', function(name)
    Relog.remove(name)
    Places.remove(name)
end)
