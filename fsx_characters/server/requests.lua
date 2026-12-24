-- SPDX-License-Identifier: Apache-2.0
-- What a client may ask for. The player is the event's source, a character
-- is one of those this server put on the screen, and a place one of those
-- it offered. Everything else is refused.

local EVENT = GetCurrentResourceName() .. ':'

--- Run `fn` for session `s`, one at a time.
local function flow(s, fn)
    s.busy = true
    CreateThread(function()
        local ok, problem = pcall(fn)
        s.busy = nil
        if not ok then print('[fsx_characters] ' .. tostring(problem)) end
    end)
end

--- Register request `name`, allowed in `phase`: `fn(s, payload)` runs in a
--- coroutine.
local function on(name, phase, fn)
    RegisterNetEvent(EVENT .. name, function(payload)
        local src = Checks.int(source)
        local s = src and Chars.sessions[src]
        if not s or s.phase ~= phase or s.busy or type(payload) ~= 'table' then return end
        if not Checks.allow(src) then return Chars.result(s, name, false, 'RATE_LIMITED') end
        flow(s, function() fn(s, payload) end)
    end)
end

-- The client is there. It asks again until it has an answer.
RegisterNetEvent(EVENT .. 'hello', function()
    local src = Checks.int(source)
    if not src or not Checks.allow(src) then return end
    local s = Chars.session(src)
    if s.phase == 'playing' then return Chars.send(s, 'live', { back = true }) end
    if s.busy or (s.phase ~= 'idle' and s.phase ~= 'selecting') then return end
    local actor = FSX.actor(src)
    if actor then
        -- This resource started again. A player who was not in the world yet
        -- goes on choosing; everybody else keeps playing.
        local step = Chars.unfinished(actor) and Play.enter or Play.adopt
        return flow(s, function() step(s, actor) end)
    end
    if not FSX.account(src) then return Chars.send(s, 'wait') end
    flow(s, function() Chars.open(src) end)
end)

local function card(s, payload)
    local id = Checks.characterId(payload.characterId)
    return id and s.cards.byId[id] or nil
end

on('play', 'selecting', function(s, payload)
    local one = card(s, payload)
    if not one then return Chars.result(s, 'play', false, 'NOT_FOUND') end
    Play.choose(s, one.characterId)
end)

--- Run a change of the account's characters and show what came of it.
--- Returns the receipt when it happened.
local function change(s, kind, send)
    local src = s.source
    local receipt, code = Ops.run(s, kind, function()
        return Chars.sessions[src] == s and FSX.account(src) or nil
    end, send, function() Chars.result(s, kind, false, 'PENDING') end)
    local ok, why = nil, code
    if receipt then ok, why = Ops.done(receipt) end
    if Chars.sessions[src] ~= s then return nil end
    Chars.result(s, kind, ok == true, why)
    if not ok then
        Chars.refresh(s)
        return nil
    end
    return receipt
end

on('create', 'selecting', function(s, payload)
    local slot = Checks.slot(payload.slot, s.source)
    if not slot then return Chars.result(s, 'create', false, 'BAD_SLOT') end
    if #s.cards.list >= Checks.slots(s.source) then return Chars.result(s, 'create', false, 'FULL') end
    for _, c in ipairs(s.cards.list) do
        if c.slot == slot then return Chars.result(s, 'create', false, 'SLOT_TAKEN') end
    end
    local profile, why = Checks.profile(payload.profile)
    if not profile then return Chars.result(s, 'create', false, why) end
    local receipt = change(s, 'create', function(account, id)
        return FSX.character.create(account, { slot = slot, profile = profile }, id)
    end)
    local id = receipt and type(receipt.result) == 'table' and Checks.characterId(receipt.result.characterId)
    if not id then return receipt and Chars.refresh(s) end
    Cards.remember(id, profile)
    TriggerEvent(EVENT .. 'created', s.source, id)
    Chars.refresh(s, true)
    if s.phase == 'selecting' and s.cards.byId[id] then Play.choose(s, id, true) end
    if s.phase == 'selecting' then Chars.refresh(s) end
end)

on('profile', 'selecting', function(s, payload)
    local one = card(s, payload)
    if not one then return Chars.result(s, 'profile', false, 'NOT_FOUND') end
    local profile, why = Checks.profile(payload.profile)
    if not profile then return Chars.result(s, 'profile', false, why) end
    local done = change(s, 'profile', function(account, id)
        return FSX.character.setProfile(account, { characterId = one.characterId, profile = profile }, id)
    end)
    if not done then return end
    local known = Chars.copy(profile)
    known.legacy = false
    Cards.remember(one.characterId, known)
    Chars.refresh(s)
end)

on('delete', 'selecting', function(s, payload)
    local one = card(s, payload)
    if not one then return Chars.result(s, 'delete', false, 'NOT_FOUND') end
    if not Config.characters.delete then return Chars.result(s, 'delete', false, 'DELETE_OFF') end
    if not Checks.confirms(payload.confirm, one.displayName) then return Chars.result(s, 'delete', false, 'NOT_CONFIRMED') end
    local done = change(s, 'delete', function(account, id)
        return FSX.character.delete(account, { characterId = one.characterId }, id)
    end)
    if not done then return end
    Cards.forget(one.characterId)
    TriggerEvent(EVENT .. 'deleted', s.source, one.characterId)
    Chars.refresh(s)
end)

on('look', 'looking', function(s, payload)
    if s.play.editor then return Play.lookMade(s) end
    Play.lookDone(s, payload.female == true, payload.outfit)
end)

on('pick', 'placing', function(s, payload)
    Play.pick(s, payload.id)
end)

-- Back from the look or the places to the characters.
for _, phase in ipairs({ 'looking', 'placing' }) do
    on(phase == 'looking' and 'lookBack' or 'placeBack', phase, function(s)
        Chars.logout(s.source)
    end)
end

-- The client placed the character: only the number of the step is read.
RegisterNetEvent(EVENT .. 'placed', function(payload)
    local s = Chars.sessions[Checks.int(source) or 0]
    if s and s.phase == 'spawning' and type(payload) == 'table' and payload.token == s.token then Play.live(s) end
end)

-- What a playing character wears now, for its card and its next login.
RegisterNetEvent(EVENT .. 'wearing', function(raw)
    local s = Chars.sessions[Checks.int(source) or 0]
    if not s or (s.phase ~= 'playing' and s.phase ~= 'leaving') or not s.play or type(raw) ~= 'table' then return end
    local now = GetGameTimer()
    if s.wornAt and now - s.wornAt < 1000 then return end
    s.wornAt = now
    if Provider.scene() then
        CreateThread(function()
            local play = s.play
            local look = Looks.dressed(s.source, nil, raw)
            if look and s.play == play then Cards.wear(play.id, look) end
        end)
    elseif Provider.name() then
        Cards.wear(s.play.id, raw)
    elseif s.play.look and s.play.look.model then
        local worn = Look.wear(raw)
        worn.model = raw.model
        Cards.wear(s.play.id, Look.dressed(s.play.look, worn))
    end
end)
