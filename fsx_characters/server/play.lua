-- SPDX-License-Identifier: Apache-2.0
-- From a chosen character to the world: load it, let the player make its
-- look when it has none, let them choose a place, and place it. The client
-- answers each step with a word the server offered, never with a position.

Play = {}

local EVENT = GetCurrentResourceName() .. ':'

--- What other scripts get to know about a character.
local function summary(id, profile, job, isNew)
    profile = type(profile) == 'table' and profile or {}
    return {
        characterId = id, displayName = profile.displayName, firstName = profile.firstName, lastName = profile.lastName,
        birthDate = profile.birthDate, gender = profile.gender, nationality = profile.nationality, heightCm = profile.heightCm,
        numbers = Chars.copy(profile.numbers) or {}, job = Cards.job(job), isNew = isNew,
    }
end

--- Choose character `id` of the screen. In a coroutine.
function Play.choose(s, id, isNew)
    local card = s.cards.byId[id]
    if not card then return Chars.result(s, 'play', false, 'NOT_FOUND') end
    local account = FSX.account(s.source)
    if not account then return Chars.result(s, 'play', false, 'STALE_SESSION') end
    local token = Chars.step(s, 'joining')
    local actor, err = FSX.character.select(account, id)
    if not Chars.at(s, token) then return end
    if not actor then
        Chars.step(s, 'selecting')
        return Chars.result(s, 'play', false, err and err.code or 'UNAVAILABLE')
    end
    Play.enter(s, actor, id, isNew)
end

--- A character is loaded: read it and go on. In a coroutine.
function Play.enter(s, actor, id, isNew)
    local token = Chars.step(s, 'joining')
    Chars.isolate(s)
    local profile, job = FSX.player(actor, 'profile'), FSX.player(actor, 'job')
    local session, groups = FSX.player(actor, 'session'), FSX.player(actor, 'groups')
    local stored, known = Looks.read(s.source, actor)
    if not Chars.at(s, token) or not Chars.same(FSX.actor(s.source), actor) then return end
    id = id or (type(profile) == 'table' and profile.characterId) or nil
    if not id then return Chars.reopen(s.source) end
    local worn = Cards.look(id)
    Cards.played(id, profile, job)
    s.cards = nil
    s.play = {
        actor = actor, id = id, session = session, groups = groups, isNew = isNew == true,
        character = summary(id, profile, job, isNew == true), look = stored,
    }
    if stored and worn and Config.look.keepClothes then
        s.play.wear = Looks.dressed(s.source, stored, worn, true)
        if not Chars.at(s, token) then return end
    end
    if not stored and known and (Provider.scene() or not Provider.name() and Config.look.editor) then return Play.look(s) end
    Play.places(s)
end

--- Let the player make a look: in the editor of the appearance script, or
--- here with a body and an outfit.
function Play.look(s)
    Chars.step(s, 'looking')
    local c, editor = s.play.character, Provider.scene()
    if editor then
        Play.listen(editor)
        Provider.call('limitBodies', s.source, Look.peds())
    end
    s.play.editor = editor
    Chars.send(s, 'look', { name = c.displayName, model = Look.model(c.gender), scene = Places.scene(), editor = editor ~= nil })
end

--- The editor of the appearance script is done, or could not open: read the
--- look and go on. In a coroutine.
function Play.lookMade(s)
    local token = s.token
    local look = Looks.read(s.source, s.play.actor)
    if not Chars.at(s, token) then return end
    s.play.look = look
    if look then Cards.wear(s.play.id, look) end
    Play.places(s)
end

local heard = {}

--- Hear what the player did in the editor of appearance script `name`.
function Play.listen(name)
    if heard[name] then return end
    heard[name] = true
    local function on(event, fn)
        AddEventHandler(name .. ':' .. event, function(src)
            local s = Chars.sessions[Checks.int(src) or 0]
            if s and s.phase == 'looking' and s.play.editor == name then CreateThread(function() fn(s) end) end
        end)
    end
    on('created', Play.lookMade)
    on('creationLeft', function(s) Chars.logout(s.source) end)
end

-- The appearance script stopped: its editor is gone, so choose again.
AddEventHandler('onResourceStop', function(name)
    for _, s in pairs(Chars.sessions) do
        if s.phase == 'looking' and s.play.editor == name then Play.look(s) end
    end
end)

--- The player chose body `female`, if it is allowed, and outfit `n`. In a coroutine.
function Play.lookDone(s, female, n)
    local look, token = Look.first(Look.model(female and 'female' or 'male'), n), s.token
    local ok, code = Looks.save(s, look)
    if not Chars.at(s, token) then return end
    if not ok then return Chars.result(s, 'look', false, code) end
    s.play.look = look
    Cards.wear(s.play.id, look)
    Play.places(s)
end

--- Let the player choose a place, or take the only one. In a coroutine.
function Play.places(s)
    local token = Chars.step(s, 'placing')
    local options, choice = Places.options(s.source, s.play)
    if not Chars.at(s, token) then return end
    s.play.options = options
    if not choice then return Play.place(s, options[1]) end
    local shown = {}
    for i, o in ipairs(options) do
        shown[i] = { id = o.id, kind = o.kind, job = o.job, label = o.label, x = o.x, y = o.y, z = o.z }
    end
    local seconds = Config.spawn.seconds
    Chars.send(s, 'places', { places = shown, seconds = seconds })
    Chars.later(s, token, seconds * 1000, function() Play.place(s, options[1]) end)
end

--- The player chose place `id`.
function Play.pick(s, id)
    for _, o in ipairs(s.play.options or {}) do
        if o.id == id then return Play.place(s, o) end
    end
    Chars.result(s, 'pick', false, 'NOT_FOUND')
end

local function whole(v)
    return math.tointeger(tonumber(v)) or nil
end

--- Send the character to `option`.
function Play.place(s, option)
    local token = Chars.step(s, 'spawning')
    local play = s.play
    local session = type(play.session) == 'table' and play.session or {}
    local look = play.wear or play.look
    play.option = option
    Chars.send(s, 'spawn', {
        token = token, look = look, model = look and look.model or Look.model(play.character.gender),
        position = option and { x = option.x, y = option.y, z = option.z, heading = option.heading },
        health = whole(session.health), armour = whole(session.armour), isNew = play.isNew,
    })
    Chars.later(s, token, Config.limits.placed, function() Play.live(s) end)
end

--- The character stands in the world.
function Play.live(s)
    local play = s.play
    if not Chars.same(FSX.actor(s.source), play.actor) then
        s.play = nil
        Chars.step(s, 'idle')
        CreateThread(function() Chars.reopen(s.source) end)
        return
    end
    local token = Chars.step(s, 'playing')
    Chars.release(s)
    play.since = os.time()
    Chars.send(s, 'live', { name = play.character.displayName })
    local o = play.option or {}
    TriggerEvent(EVENT .. 'selected', s.source, Chars.copy(play.character), {
        kind = o.kind, id = o.placeId, resource = o.resource, label = o.label,
    })
    if not play.look and Provider.name() then
        Provider.call('openCreation', s.source, play.character.gender == 'female' and 'Female' or 'Male')
    end
    -- Replace a place that was saved while the player was still choosing.
    Chars.later(s, token, 5500, function() Chars.save(s, false) end)
end

--- The player was already playing when this resource started. In a
--- coroutine.
function Play.adopt(s, actor)
    local token = Chars.step(s, 'joining')
    local profile, job = FSX.player(actor, 'profile'), FSX.player(actor, 'job')
    local look = Looks.read(s.source, actor)
    if not Chars.at(s, token) then return end
    local id = type(profile) == 'table' and profile.characterId
    if not id or not Chars.same(FSX.actor(s.source), actor) then return Chars.step(s, 'idle') end
    s.play = { actor = actor, id = id, character = summary(id, profile, job, false), look = look, since = os.time() }
    Chars.step(s, 'playing')
    Chars.release(s)
    Chars.send(s, 'live', { back = true })
end
