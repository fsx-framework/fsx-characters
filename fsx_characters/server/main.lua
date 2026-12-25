-- SPDX-License-Identifier: Apache-2.0
-- The way of a player from joining to playing. Each player has one session
-- here with a phase:
--   idle       not known yet, or between two others
--   selecting  the characters are on the screen
--   joining    a character is being loaded
--   looking    its look is being made
--   placing    the player chooses where to appear
--   spawning   the game places the character
--   playing    it is in the world
--   leaving    it is being saved
-- Until `playing`, the player is alone in a routing bucket. `token` counts
-- up with every step, so an answer to an older step does nothing.

Chars = { sessions = {} }

local RES = GetCurrentResourceName()
local EVENT = RES .. ':'
local UNFINISHED = 'unfinished' -- a key of the KVP store
local ENTERED = { joining = true, looking = true, placing = true, spawning = true, playing = true, leaving = true }

function Chars.send(s, kind, data)
    TriggerClientEvent(EVENT .. 'client', s.source, kind, data or {})
end

--- Tell the page how a request ended.
function Chars.result(s, kind, ok, code)
    Chars.send(s, 'result', { kind = kind, ok = ok, code = code })
end

function Chars.session(src)
    local s = Chars.sessions[src]
    if not s then
        s = { source = src, phase = 'idle', token = 0 }
        Chars.sessions[src] = s
    end
    return s
end

--- Whether two handles are the same login.
function Chars.same(a, b)
    return type(a) == 'table' and type(b) == 'table' and a.sessionId == b.sessionId and a.generation == b.generation
end

--- Go to `phase`. Returns the token of this step.
function Chars.step(s, phase)
    s.phase, s.token = phase, s.token + 1
    return s.token
end

--- Whether the session is still in the step of `token`.
function Chars.at(s, token)
    return Chars.sessions[s.source] == s and s.token == token
end

--- Run `fn` after `ms`, when the session is still in the step of `token`.
function Chars.later(s, token, ms, fn)
    CreateThread(function()
        Wait(ms)
        if Chars.at(s, token) then fn() end
    end)
end

function Chars.copy(t)
    if type(t) ~= 'table' then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = Chars.copy(v) end
    return out
end

-- ------------------------------------------------------------ alone

--- Put the player alone in a bucket and tell other scripts.
function Chars.isolate(s)
    local bucket = Config.bucketBase + s.source
    SetPlayerRoutingBucket(s.source, bucket)
    SetRoutingBucketPopulationEnabled(bucket, false)
    s.alone = true
    Player(s.source).state:set('fsx:choosing', true, true)
end

--- Back among the others.
function Chars.release(s)
    if s.alone then SetPlayerRoutingBucket(s.source, 0) end
    s.alone = nil
    Player(s.source).state:set('fsx:choosing', false, true)
end

-- ------------------------------------------------------------ the characters

local function form()
    local F = Config.form
    return {
        minAge = F.minAge, maxAge = math.max(F.minAge, F.maxAge), today = Checks.iso(Checks.today()),
        height = F.height, heightMin = F.heightMin, heightMax = F.heightMax, heightDefault = F.heightDefault,
        nationality = F.nationality, nationalityRequired = Checks.needsNationality(), nationalities = Config.nationalities,
    }
end

--- Show the characters to a player who has none loaded. True, or nil and
--- NOT_BOUND (the core does not know the player yet) or PLAYING. In a
--- coroutine.
function Chars.open(src)
    local s = Chars.session(src)
    if ENTERED[s.phase] then return nil, 'PLAYING' end
    local account = FSX.account(src)
    if not account then return nil, 'NOT_BOUND' end
    local token = Chars.step(s, 'selecting')
    Chars.isolate(s)
    local cards, code = Cards.build(account)
    if not Chars.at(s, token) then return nil, 'PLAYING' end
    s.cards = cards or { list = {}, byId = {}, last = {} }
    Chars.send(s, 'open', {
        cards = s.cards.list, last = s.cards.last, slots = Checks.slots(src), form = form(), scene = Places.scene(), error = code,
    })
    return true
end

--- Show the characters after playing. While the core is away the client
--- keeps asking.
function Chars.reopen(src)
    local ok, code = Chars.open(src)
    if not ok and code == 'NOT_BOUND' and Chars.sessions[src] then Chars.send(Chars.sessions[src], 'wait') end
end

--- Read the characters again after a change and send them, unless `quiet`.
--- In a coroutine.
function Chars.refresh(s, quiet)
    local account = FSX.account(s.source)
    local cards = account and s.phase == 'selecting' and Cards.build(account)
    if cards and s.phase == 'selecting' then
        s.cards = cards
        if quiet then return end
        Chars.send(s, 'cards', { cards = cards.list, last = cards.last, slots = Checks.slots(s.source) })
    end
end

-- ------------------------------------------------------------ saving

local function whole(v, hi)
    v = tonumber(v)
    return v and v == v and math.max(0, math.min(hi, math.floor(v + 0.5))) or nil
end

--- Save where the character stands, as the server sees it. With `wait`, a
--- save that came too soon after another is tried once more. In a
--- coroutine.
function Chars.save(s, wait)
    local actor, id = s.play.actor, s.play.id
    local ped = GetPlayerPed(s.source)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil, 'NO_PED' end
    local at = GetEntityCoords(ped)
    local input = {
        health = whole(GetEntityHealth(ped), 1000), armour = whole(GetPedArmour(ped), 100),
        bucket = GetPlayerRoutingBucket(s.source),
        position = Checks.point({ x = at.x, y = at.y, z = at.z, heading = GetEntityHeading(ped) }),
    }
    local ok, err = FSX.session.save(actor, input)
    if not ok and wait and err and err.code == 'OVERLOADED' then
        Ops.pause(math.max(0, math.min(math.tointeger(err.retryAfterMs) or 5000, 5500)))
        ok, err = FSX.session.save(actor, input)
    end
    if ok then Cards.stood(id, input.position, input.bucket) end
    return ok, err and err.code
end

--- Everything about the character that played is over.
local function gone(s)
    local play = s.play
    s.play = nil
    if play and play.since then
        Cards.left(play.id, os.time() - play.since)
        TriggerEvent(EVENT .. 'loggedOut', s.source, play.id)
    end
end

--- Save, log out and show the characters. True, or nil and a code. In a
--- coroutine.
function Chars.logout(src)
    local s = Chars.sessions[src]
    if not s or s.phase ~= 'playing' and s.phase ~= 'looking' and s.phase ~= 'placing' then return nil, 'NOT_PLAYING' end
    local was, play = s.phase, s.play
    local actor = FSX.actor(src)
    if not Chars.same(actor, play.actor) then return nil, 'NOT_PLAYING' end
    local token = Chars.step(s, 'leaving')
    Chars.send(s, 'leave')
    if was == 'playing' then Chars.save(s, true) end
    if not Chars.at(s, token) then return nil, 'GONE' end
    local account, err = FSX.character.logout(actor)
    if not Chars.at(s, token) then return nil, 'GONE' end
    if not account and Chars.same(FSX.actor(src), actor) then
        -- The core kept the character: go on where the player was.
        if was == 'playing' then
            Chars.step(s, 'playing')
            Chars.send(s, 'live', { back = true })
        elseif was == 'looking' then
            Play.look(s)
        else
            Play.places(s)
        end
        return nil, err and err.code or 'UNAVAILABLE'
    end
    gone(s)
    Chars.step(s, 'idle')
    Chars.reopen(src)
    return true
end

-- ------------------------------------------------------------ events

-- A character was loaded by another script or by staff.
FSX.on('player.loaded', function(p)
    local src = type(p) == 'table' and Checks.int(p.source)
    local s = src and Chars.sessions[src]
    if not s or s.phase ~= 'selecting' or s.busy then return end
    CreateThread(function()
        local actor = FSX.actor(src)
        if actor and Chars.sessions[src] == s and s.phase == 'selecting' then Play.enter(s, actor) end
    end)
end)

-- The core closed a character: the player chooses again.
FSX.on('player.closed', function(p)
    if type(p) ~= 'table' or p.reason == 'dropped' then return end
    for src, s in pairs(Chars.sessions) do
        if s.play and s.phase ~= 'leaving' and Chars.same(s.play.actor, p.actor) then
            gone(s)
            Chars.step(s, 'idle')
            Chars.send(s, 'leave')
            CreateThread(function() Chars.reopen(src) end)
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = Checks.int(source)
    local s = src and Chars.sessions[src]
    if not s then return end
    Chars.sessions[src] = nil
    Checks.forget(src)
    Ops.leave(s)
    if s.play and s.play.since then Cards.left(s.play.id, os.time() - s.play.since) end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    local open = {}
    for _, s in pairs(Chars.sessions) do
        if s.alone then
            SetPlayerRoutingBucket(s.source, 0)
            if s.play then open[#open + 1] = s.play.actor.sessionId end
        end
        Ops.leave(s)
    end
    SetResourceKvp(UNFINISHED, json.encode(open))
end)

-- Who had a character loaded but was not in the world yet when this
-- resource stopped. They go on choosing after the start.
local unfinished = {}
do
    local ok, list = pcall(json.decode, GetResourceKvpString(UNFINISHED) or 'null')
    for _, id in ipairs(ok and type(list) == 'table' and list or {}) do unfinished[id] = true end
    DeleteResourceKvp(UNFINISHED)
end

--- Whether `actor` was still choosing before this resource started again.
function Chars.unfinished(actor)
    local was = unfinished[actor.sessionId] == true
    unfinished[actor.sessionId] = nil
    return was
end

if Config.saveMs > 0 then
    CreateThread(function()
        while true do
            Wait(Config.saveMs)
            local playing = {}
            for _, s in pairs(Chars.sessions) do playing[#playing + 1] = s end
            for _, s in ipairs(playing) do
                if s.phase == 'playing' and Chars.sessions[s.source] == s then Chars.save(s, false) end
            end
        end
    end)
end

-- Two scripts that both choose characters fight over the player.
local function warn()
    for i = 0, GetNumResources() - 1 do
        local name = GetResourceByFindIndex(i)
        if name and name ~= RES and GetResourceState(name) == 'started' then
            for n = 0, GetNumResourceMetadata(name, 'fsx_grants') - 1 do
                if GetResourceMetadata(name, 'fsx_grants', n) == 'character.select' then
                    print(('[%s] %s chooses characters too. Remove one of the two from server.cfg.'):format(RES, name))
                end
            end
        end
    end
end
SetTimeout(5000, warn)
