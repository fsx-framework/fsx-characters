-- SPDX-License-Identifier: Apache-2.0
-- The look of a new character. With an appearance script that says so, its
-- editor opens in the scene. Without one, the player chooses a body and one
-- of the outfits of config.lua.

LookScreen = {}

local START = 15000 -- ms the appearance script has to start on this game
local CLOSE = 5000 -- ms its editor has to close by itself
local model, outfit

local function show()
    Stage.single(model, Look.first(model, outfit))
end

local function choose(d)
    model, outfit = d.model, 1
    show()
    if not Stage.model() then
        model = Look.model('male')
        show()
    end
    local labels = { male = {}, female = {} }
    for body, list in pairs(labels) do
        for i, o in ipairs(Look.outfits(Config.models[body])) do list[i] = FSX.locale(o.label) end
    end
    -- With one body there is nothing to choose.
    local both = Look.model('male') ~= Look.model('female')
    Page.show('look', { name = d.name, female = model == Config.models.female, both = both, outfits = labels })
end

--- Give the scene to the editor of the appearance script. Whether it opened.
local function hand(d)
    if not Load.wait(Provider.scene, START) then return false end
    Page.close()
    Load.dark()
    local at, sky = Stage.place(), Stage.sky()
    Stage.leave()
    Camera.stop()
    Stage.stand(d.model, at)
    local ok, opened = Provider.call('openCreation', { name = d.name, model = d.model, heading = at.heading, sky = sky, back = true })
    return ok and opened == true
end

--- Open the look screen for the character `d` = { name, model, editor }.
function LookScreen.open(d)
    if not d.editor then
        choose(d)
        return Load.bright()
    end
    -- The server goes on without a look when the editor cannot open.
    if not hand(d) then Main.ask('look') end
end

--- Wait until the editor gave the screen back; close it when it does not, or
--- at once with `now`.
function LookScreen.finish(now)
    local name = Provider.scene()
    if not name then return end
    local function open()
        local ok, answer = pcall(function() return exports[name]:isOpen() end)
        return ok and answer == true
    end
    local function closed() return not open() end
    if closed() or not now and Load.wait(closed, CLOSE) then return end
    Provider.call('closeEditor')
    Load.wait(closed, CLOSE)
end

RegisterNUICallback('choose', function(data, cb)
    cb({ ok = true })
    if type(data) ~= 'table' or not Stage.model() then return end
    model = Look.model(data.female == true and 'female' or 'male')
    outfit = data.outfit
    CreateThread(show)
end)

local function number(v, most)
    v = tonumber(v)
    return v and v == v and math.max(-most, math.min(most, v)) or 0.0
end

RegisterNUICallback('turn', function(data, cb)
    cb({ ok = true })
    if type(data) == 'table' then Stage.turn(number(data.degrees, 180), number(data.steps, 1)) end
end)

Main.forward('look', function(d) return { female = d.female == true, outfit = tonumber(d.outfit) } end)
Main.forward('lookBack', function() return {} end)
