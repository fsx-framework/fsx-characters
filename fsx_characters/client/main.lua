-- SPDX-License-Identifier: Apache-2.0
-- The client side of the way into the world: it asks the server what to
-- show, shows it, sends the page's answers, and places the character where
-- the server says.

Main = {}

local EVENT = GetCurrentResourceName() .. ':'
local known = false -- the server gave an answer
local asking = false
local cards, selected = {}, nil
local held = false -- the player's ped is hidden or frozen by this package
local spawning = nil -- the step number of the character being placed

--- Send the server a request.
function Main.ask(name, data)
    TriggerServerEvent(EVENT .. name, data or {})
end

-- The base game's spawn script must not place the player as well.
local function quiet()
    if GetResourceState('spawnmanager') ~= 'started' then return end
    pcall(function() exports.spawnmanager:setAutoSpawn(false) end)
end

--- Ask until the server answers, and say so when that takes long.
local function hello()
    known = false
    if asking then return end
    asking = true
    CreateThread(function()
        Load.wait(function() return NetworkIsPlayerActive(PlayerId()) end, 60000)
        quiet()
        local start, said = GetGameTimer(), false
        while not known do
            Main.ask('hello')
            Wait(Config.limits.hello)
            if not known and not said and GetGameTimer() - start > Config.limits.slow then
                said = true
                DoScreenFadeOut(0)
                ShutdownLoadingScreen()
                ShutdownLoadingScreenNui()
                Page.show('waiting')
            end
        end
        asking = false
    end)
end

-- ------------------------------------------------------------ the server's answers

local on = {}

function on.wait()
    hello()
end

local function card(id)
    for _, c in ipairs(cards) do
        if c.characterId == id then return c end
    end
end

--- Draw the characters again, after a change of them or of the settings.
function Main.redraw()
    if Stage.on and not Stage.model() then Follow.show({ cards = cards, selected = selected, fresh = true }) end
end

function on.open(d)
    known, held, spawning = true, true, nil
    quiet()
    cards = d.cards or {}
    -- The one played last is chosen first.
    selected = nil
    local latest = -1
    for _, c in ipairs(cards) do
        if (c.lastPlayed or 0) > latest then selected, latest = c.characterId, c.lastPlayed or 0 end
    end
    Follow.set(d.scene, d.last)
    Follow.show({ cards = cards, selected = selected, fresh = true })
    Page.show('open', { cards = cards, slots = d.slots, locked = Config.cards.locked, form = d.form, error = d.error, selected = selected })
    Load.bright()
end

function on.cards(d)
    cards = d.cards or {}
    if not card(selected) then selected = cards[1] and cards[1].characterId or nil end
    Page.send('cards', { cards = cards, slots = d.slots, selected = selected })
    Follow.set(nil, d.last)
    -- The form keeps its person; it asks for the others when it closes.
    Main.redraw()
end

function on.result(d)
    Page.send('result', d)
end

function on.look(d)
    known, held = true, true
    Follow.stop()
    LookScreen.finish(true)
    Stage.enter(d.scene)
    LookScreen.open(d)
end

function on.places(d)
    known, held = true, true
    Follow.stop()
    LookScreen.finish()
    Load.dark()
    Stage.leave()
    FreezeEntityPosition(PlayerPedId(), true)
    Flight.open(d)
    Load.bright()
end

--- The player goes back to the characters.
function on.leave()
    held = true
    Follow.stop()
    Clothes.report(true)
    LookScreen.finish(true)
    Page.close()
    Load.dark()
    Flight.close()
    Stage.leave()
    FreezeEntityPosition(PlayerPedId(), true)
end

--- Everything of the screen is over and the player has their ped.
local function finish()
    held = false
    Follow.stop()
    Page.close()
    Flight.close()
    Stage.leave()
    Camera.stop()
    Stage.free()
end

--- Put the player's ped at `p` and wait for the ground.
local function put(ped, p)
    if IsEntityDead(ped) then
        NetworkResurrectLocalPlayer(p.x + 0.0, p.y + 0.0, p.z + 0.0, p.heading + 0.0, true, false)
        ped = PlayerPedId()
    end
    FreezeEntityPosition(ped, true)
    SetEntityCoordsNoOffset(ped, p.x + 0.0, p.y + 0.0, p.z + 0.0, false, false, false)
    SetEntityHeading(ped, p.heading + 0.0)
    RequestCollisionAtCoord(p.x + 0.0, p.y + 0.0, p.z + 0.0)
    Load.wait(function() return HasCollisionLoadedAroundEntity(ped) end, Config.limits.ground)
    return ped
end

function on.spawn(d)
    known, held, spawning = true, true, d.token
    Follow.stop()
    LookScreen.finish()
    Page.close()
    Load.dark()
    Flight.close()
    Stage.leave()
    Camera.stop()
    local ped = Dress.model(d.model)
    Dress.apply(ped, d.look)
    if d.position then ped = put(ped, d.position) end
    -- A stored health below 101 would be a dead ped.
    local most = GetEntityMaxHealth(ped)
    SetEntityHealth(ped, math.max(101, math.min(most, d.health or most)))
    SetPedArmour(ped, math.max(0, math.min(100, d.armour or 0)))
    if spawning ~= d.token then return end
    Main.ask('placed', { token = d.token })
    -- The server answers. Should that get lost, the player still gets in.
    SetTimeout(Config.limits.placed, function()
        if spawning == d.token then on.live({}) end
    end)
end

function on.live(d)
    local new = spawning ~= nil
    known, spawning = true, nil
    if held then finish() end
    Load.bright()
    Clothes.start()
    if not new then return end
    if d.name then Page.send('welcome', { name = d.name }) end
    -- Scripts made for the base game's spawn script wait for this.
    local ped = PlayerPedId()
    local at = GetEntityCoords(ped)
    TriggerEvent('playerSpawned', { x = at.x, y = at.y, z = at.z, heading = GetEntityHeading(ped), model = GetEntityModel(ped), idx = 0 })
end

-- One answer after the other: a step may wait for models or the ground.
local queue, working = {}, false
RegisterNetEvent(EVENT .. 'client', function(kind, data)
    if not on[kind] or type(data) ~= 'table' then return end
    queue[#queue + 1] = { kind = kind, data = data }
    if working then return end
    working = true
    CreateThread(function()
        while #queue > 0 do
            local one = table.remove(queue, 1)
            local ok, problem = pcall(on[one.kind], one.data)
            if not ok then print(('[fsx_characters] %s: %s'):format(one.kind, tostring(problem))) end
        end
        working = false
    end)
end)

-- ------------------------------------------------------------ the page's requests

local PROFILE = { 'firstName', 'lastName', 'birthDate', 'gender', 'nationality', 'heightCm' }

local function profileOf(p)
    local out = {}
    for _, k in ipairs(PROFILE) do out[k] = type(p) == 'table' and p[k] or nil end
    return out
end

--- Pass a request of the page on, with the fields `pick` takes.
function Main.forward(name, pick)
    RegisterNUICallback(name, function(data, cb)
        cb({ ok = true })
        if type(data) == 'table' then Main.ask(name, pick(data)) end
    end)
end

Main.forward('play', function(d) return { characterId = d.characterId } end)
Main.forward('create', function(d) return { slot = d.slot, profile = profileOf(d.profile) } end)
Main.forward('profile', function(d) return { characterId = d.characterId, profile = profileOf(d.profile) } end)
Main.forward('delete', function(d) return { characterId = d.characterId, confirm = d.confirm } end)

-- The player does not want to wait for the next try.
RegisterNUICallback('again', function(_, cb)
    cb({ ok = true })
    if not known then Main.ask('hello') end
end)

-- The page shows a character, or the form of a new one with a gender.
RegisterNUICallback('show', function(data, cb)
    cb({ ok = true })
    if type(data) ~= 'table' then return end
    CreateThread(function()
        if not Stage.on then return end
        if type(data.gender) == 'string' then
            local model = Look.model(data.gender)
            return Follow.show({ selected = selected, model = model, look = not Provider.name() and Look.first(model) or nil })
        end
        selected = type(data.characterId) == 'string' and data.characterId or nil
        Follow.show({ cards = cards, selected = selected })
    end)
end)

-- A click into the scene: which character is there?
RegisterNUICallback('point', function(data, cb)
    local x, y = tonumber(data.x), tonumber(data.y)
    cb({ ok = true, characterId = x and y and Stage.at(x, y) or nil })
end)

-- ------------------------------------------------------------ start and stop

hello()

AddEventHandler('onClientMapStart', function() SetTimeout(0, quiet) end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if not held then return end
    finish()
    DoScreenFadeIn(0)
end)
