-- SPDX-License-Identifier: Apache-2.0
-- Back to the characters with a command. The player stands still for a
-- moment, and other scripts can refuse, for example during a fight.

Relog = {}

local STEP = 500 -- ms between two looks at the player
local MOVED = 1.5 -- metres
local checks = {} -- { resource, fn }

--- Another script may refuse: `fn(source)` returns false and a reason.
function Relog.add(resource, fn)
    checks[#checks + 1] = { resource = resource, fn = fn }
end

function Relog.remove(resource)
    local kept = {}
    for _, one in ipairs(checks) do
        if one.resource ~= resource then kept[#kept + 1] = one end
    end
    checks = kept
end

local function down(s)
    local session = FSX.player(s.play.actor, 'session')
    return type(session) == 'table' and (session.dead == true or session.lastStand == true)
end

--- Whether player `src` may go back now, or nil and the text to show.
function Relog.allowed(src)
    local s = Chars.sessions[src]
    if not s or s.phase ~= 'playing' then return nil, FSX.locale('relog.not_playing') end
    if not Config.relog.downed and down(s) then return nil, FSX.locale('relog.down') end
    for _, one in ipairs(checks) do
        local ok, answer, reason = pcall(one.fn, src)
        if not ok then
            print(('[fsx_characters] the relog check of %s failed: %s'):format(one.resource, tostring(answer)))
            return nil, FSX.locale('relog.refused')
        end
        if answer == false then return nil, Checks.label(reason, 120) or FSX.locale('relog.refused') end
    end
    return true
end

local function state(src)
    local ped = GetPlayerPed(src)
    return GetEntityCoords(ped), GetEntityHealth(ped)
end

--- Whether the player stays where they are for the whole wait. In a
--- coroutine.
local function still(src, seconds)
    local from, health = state(src)
    for _ = 1, seconds * 1000 // STEP do
        Ops.pause(STEP)
        if not GetPlayerName(src) then return false end
        local at, now = state(src)
        local dx, dy, dz = at.x - from.x, at.y - from.y, at.z - from.z
        if dx * dx + dy * dy + dz * dz > MOVED * MOVED or now < health then return false end
    end
    return true
end

local function run(ctx)
    local src = ctx.source
    if not Config.relog.enabled then return ctx.reply(FSX.locale('relog.off')) end
    local s = Chars.sessions[src]
    if not s or s.relogging then return end
    local ok, why = Relog.allowed(src)
    if not ok then return ctx.reply(why) end
    if Config.relog.wait > 0 then
        s.relogging = true
        ctx.reply(FSX.locale('relog.wait', { seconds = Config.relog.wait }))
        local stayed = still(src, Config.relog.wait)
        s.relogging = nil
        if Chars.sessions[src] ~= s then return end
        if not stayed then return ctx.reply(FSX.locale('relog.moved')) end
        ok, why = Relog.allowed(src)
        if not ok then return ctx.reply(why) end
    end
    local done, code = Chars.logout(src)
    if not done and code ~= 'GONE' then ctx.reply(FSX.locale('relog.failed', { code = code })) end
end

if Config.relog.command then
    FSX.command(Config.relog.command, run, { aliases = Config.relog.aliases })
end
