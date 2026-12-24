-- SPDX-License-Identifier: Apache-2.0
-- The scene with the characters. Each stands there as a ped that only this
-- player's game has. The player's own ped waits beside them, unseen.

Stage = { on = false }

local FOV = 34.0
local STANDING = 1.0 -- metres from the ground to a ped's middle
local CLOSE = 3.5 -- metres from the camera to the chosen character
local TIGHTER = 2.4 -- the same in a small room
local DROP = 3.5 -- metres to the ground, at most, at a last place
local TURNS = { 0, 45, -45, 90, -90, 135, -135, 180 }
local WIDEST = 9.0 -- metres from the camera to all of them
local TIGHT = 1.15 -- metres between them where a scene has no room
local scene
local peds = {} -- { id, ped, key, heading }
local shown = 0 -- counts every change, so a slower one stops
local only = nil -- the one character of the look screen
local turned, zoomed = 0.0, 0.0
local sky

-- ------------------------------------------------------------ geometry

local function ahead(heading)
    local a = math.rad(heading)
    return -math.sin(a), math.cos(a)
end

local function halfWidth()
    return math.tan(math.rad(FOV) / 2) * GetAspectRatio(false)
end

--- Look at point `at` from `distance` metres in front of `heading`. The
--- panel covers the left of the screen, so the point goes to the right.
local function facing(at, heading, distance, up, aim)
    local fx, fy = ahead(heading)
    local shift = distance * halfWidth() * 0.27
    local rx, ry = fy * shift, -fx * shift
    return {
        x = at.x + fx * distance + rx, y = at.y + fy * distance + ry, z = at.z + up,
        ax = at.x + rx, ay = at.y + ry, az = at.z + aim, fov = FOV,
    }
end

--- A place `across` metres to the left of the middle, as the camera sees it.
local function spot(across)
    local fx, fy = ahead(scene.heading)
    return { x = scene.x + fy * across, y = scene.y - fx * across, z = scene.z, heading = scene.heading, across = across }
end

--- Whether nothing stands between two points.
local function clear(ax, ay, bx, by, z)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(ax + 0.0, ay + 0.0, z + 0.3, bx + 0.0, by + 0.0, z + 0.3, 17, PlayerPedId(), 7)
    local _, hit = GetShapeTestResult(ray)
    return hit ~= true and hit ~= 1
end

--- Whether a character can stand at `at` with room for the camera in front.
--- Puts it on the ground there.
local function free(at)
    local found, ground = GetGroundZFor_3dCoord(at.x + 0.0, at.y + 0.0, at.z + 0.5, false)
    if not found or math.abs(ground + STANDING - at.z) > 0.7 then return false end
    at.z = ground + STANDING
    local view = facing(at, at.heading, CLOSE, 0.0, 0.0)
    return clear(scene.x, scene.y, at.x, at.y, at.z) and clear(at.x, at.y, view.x, view.y, at.z)
end

--- Places for `n` characters, the first one on the left of the screen. They
--- stand `gap` metres apart, closer only where the scene has no room.
local function row(n)
    local gap = scene.gap or Config.scene.gap
    for _, share in ipairs({ 1.0, 0.75, 0.5 }) do
        local out = { spot(0.0) }
        for k = 2, 2 * n do
            if #out == n then break end
            local at = spot((k % 2 == 0 and 1 or -1) * (k // 2) * gap * share)
            if free(at) then out[#out + 1] = at end
        end
        if #out == n then
            table.sort(out, function(a, b) return a.across > b.across end)
            return out
        end
    end
    local out = {}
    for i = 1, n do out[i] = spot(((n + 1) / 2 - i) * TIGHT) end
    return out
end

--- See all characters, or the middle of the scene without one.
local function overview(cut)
    local low, high = 0.0, 0.0
    for i, entry in ipairs(peds) do
        low = i == 1 and entry.across or math.min(low, entry.across)
        high = i == 1 and entry.across or math.max(high, entry.across)
    end
    local distance = scene.distance or math.max(4.4, math.min(WIDEST, (high - low + 1.4) / (2 * halfWidth() * 0.58)))
    Camera.to(facing(spot((low + high) / 2), scene.heading, distance, scene.height or 0.35, 0.0), cut == true, Camera.SLOW)
end

local function close(entry)
    Camera.to(facing(GetEntityCoords(entry.ped), entry.heading, scene.close or CLOSE, 0.2, -0.02), false, Camera.SLOW)
end

--- The view of the look screen: `zoomed` goes from the whole body (0) to
--- the face (1).
local function mirror()
    if not only then return end
    local at, z = GetEntityCoords(only.ped), zoomed
    Camera.to(facing(at, only.heading, (scene.close or CLOSE) + 0.2 - 2.75 * z * (scene.close or CLOSE) / CLOSE, 0.15 + 0.5 * z, -0.03 + 0.68 * z))
    SetEntityHeading(only.ped, only.heading + turned + 0.0)
end

-- ------------------------------------------------------------ peds

local function remove(entry)
    if entry and DoesEntityExist(entry.ped) then DeleteEntity(entry.ped) end
end

local function pose(ped, i)
    local list = Config.poses
    if Config.screen.light or #list == 0 then return end
    local entry = list[(i - 1) % #list + 1]
    local dict, clip = entry.female and not IsPedMale(ped) and entry.female or entry[1], entry[2]
    if not DoesAnimDictExist(dict) then return end
    RequestAnimDict(dict)
    if Load.wait(function() return HasAnimDictLoaded(dict) end, 3000) and DoesEntityExist(ped) then
        TaskPlayAnim(ped, dict, clip, 4.0, 4.0, -1, 1, 0.0, false, false, false)
        RemoveAnimDict(dict)
    end
end

--- Make a ped with a look at `at`, or nil.
local function make(model, look, at, i)
    local hash = Load.anyModel(model)
    if not hash then return nil end
    local ped = CreatePed(4, hash, at.x + 0.0, at.y + 0.0, at.z + 0.0, at.heading + 0.0, false, false)
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(ped) then return nil end
    SetPedDefaultComponentVariation(ped)
    Dress.apply(ped, look)
    SetEntityCoordsNoOffset(ped, at.x + 0.0, at.y + 0.0, at.z + 0.0, false, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    if i then CreateThread(function() pose(ped, i) end) end
    return ped
end

local function empty()
    for _, entry in ipairs(peds) do remove(entry) end
    remove(only)
    peds, only = {}, nil
end

-- ------------------------------------------------------------ the scene

--- Hide the player's own ped at the scene; it keeps the area loaded.
local function hide()
    local ped = PlayerPedId()
    if IsEntityDead(ped) then
        NetworkResurrectLocalPlayer(scene.x + 0.0, scene.y + 0.0, scene.z + 0.0, scene.heading + 0.0, true, false)
        ped = PlayerPedId()
    end
    SetPlayerControl(PlayerId(), false, 0)
    SetEntityCoordsNoOffset(ped, scene.x + 0.0, scene.y + 0.0, scene.z + 0.0, false, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)
end

--- Some scripts move or show the player's ped. Put it back.
function Stage.guard()
    if not Stage.on then return end
    local ped = PlayerPedId()
    local at = GetEntityCoords(ped)
    if math.abs(at.x - scene.x) + math.abs(at.y - scene.y) > 3.0 or IsEntityVisible(ped) then hide() end
end

--- Make a last place ready: the character on the ground, turned so that the
--- camera sees it. False when it was in the air, in deep water, or where
--- the camera has no room.
local function fit(stale)
    local ground
    Load.wait(function()
        local found, z = GetGroundZFor_3dCoord(scene.x + 0.0, scene.y + 0.0, scene.z + 0.5, false)
        ground = found and z or nil
        return ground or stale()
    end, 1500)
    if not ground or stale() or scene.z - ground > DROP then return false end
    scene.z = ground + STANDING
    local wet, level = GetWaterHeight(scene.x + 0.0, scene.y + 0.0, scene.z + 1.0)
    if (wet == true or wet == 1) and level > scene.z then return false end
    for _, distance in ipairs({ CLOSE, TIGHTER }) do
        for _, degrees in ipairs(TURNS) do
            local heading = (scene.heading + degrees) % 360
            local view = facing(scene, heading, distance * 1.25, 0.0, 0.0)
            if clear(scene.x, scene.y, view.x, view.y, scene.z) then
                scene.heading, scene.close, scene.distance = heading, distance, distance * 1.25
                return true
            end
        end
    end
    return false
end

--- Go to scene `s` behind a dark screen, unless it is shown already. True
--- there, false when `s.last` is no place to stand, nil when something newer
--- took over.
function Stage.enter(s)
    if not s then return nil end
    local key = json.encode({ s.x, s.y, s.z, s.heading })
    if Stage.on and scene.key == key then return true end
    shown = shown + 1
    local mine = shown
    local function stale() return shown ~= mine end
    Load.dark()
    if stale() then return nil end
    empty()
    scene = { x = s.x, y = s.y, z = s.z, heading = s.heading, gap = s.gap, distance = s.distance, height = s.height }
    Stage.on, turned, zoomed = true, 0.0, 0.0
    hide()
    ClearFocus()
    RequestCollisionAtCoord(scene.x + 0.0, scene.y + 0.0, scene.z + 0.0)
    Load.wait(function() return stale() or HasCollisionLoadedAroundEntity(PlayerPedId()) end, Config.limits.ground)
    if stale() then return nil end
    if s.last then
        local good = fit(stale)
        if stale() then return nil end
        if not good then return false end
    else
        local found, ground = GetGroundZFor_3dCoord(scene.x + 0.0, scene.y + 0.0, scene.z + 0.5, false)
        if found and math.abs(ground + STANDING - scene.z) < 1.5 then scene.z = ground + STANDING end
    end
    local set = Config.scene
    sky = { hour = set.hour >= 0 and set.hour or s.hour or 12, weather = set.weather ~= 'SCENE' and set.weather or s.weather or 'EXTRASUNNY' }
    Camera.start(sky.hour, sky.weather)
    overview(true)
    scene.key = key
    return true
end

--- What is being loaded is not wanted any more.
function Stage.hurry() shown = shown + 1 end

--- Whether exactly the characters of `list` stand there.
function Stage.holds(list)
    if only or #list ~= #peds then return false end
    for i, c in ipairs(list) do
        if peds[i].id ~= c.characterId then return false end
    end
    return true
end

--- Show the characters of `list`, with `selected` chosen.
function Stage.show(list, selected)
    if not Stage.on then return end
    shown = shown + 1
    local mine = shown
    remove(only)
    only = nil
    local kept, before = {}, {}
    for _, entry in ipairs(peds) do
        remove(before[entry.id])
        before[entry.id] = entry
    end
    local places = row(#list)
    for i, c in ipairs(list) do
        local at = places[i]
        local key = json.encode({ c.model, c.look or false, at.x, at.y })
        local old = before[c.characterId]
        if old and old.key == key then
            kept[#kept + 1], before[c.characterId] = old, nil
        else
            local ped = make(c.model, c.look, at, i)
            if shown ~= mine or not Stage.on then
                -- A newer change took over while this one was loading.
                if ped then DeleteEntity(ped) end
                return
            end
            if ped then
                kept[#kept + 1] = { id = c.characterId, ped = ped, key = key, heading = at.heading, across = at.across }
                peds[#peds + 1] = kept[#kept]
            end
        end
    end
    for _, entry in pairs(before) do remove(entry) end
    peds = kept
    Stage.select(selected)
end

--- Bring character `id` to the front of the view; nil shows everybody.
function Stage.select(id)
    if not Stage.on or only then return end
    for _, entry in ipairs(peds) do
        if entry.id == id then return close(entry) end
    end
    overview()
end

--- Show one new character instead of the others.
function Stage.single(model, look)
    if not Stage.on then return end
    shown = shown + 1
    local mine = shown
    local ped = make(model, look, spot(0.0), nil)
    if shown ~= mine or not Stage.on then
        if ped then DeleteEntity(ped) end
        return
    end
    if not ped then return end
    empty()
    only = { ped = ped, heading = scene.heading, model = model }
    mirror()
end

--- The ped of the look screen, or nil.
function Stage.model()
    return only and only.ped or nil
end

--- Turn the one character by `degrees`, and come `steps` closer.
function Stage.turn(degrees, steps)
    turned = (turned + degrees) % 360
    zoomed = math.max(0.0, math.min(1.0, zoomed + steps))
    mirror()
end

--- Where the one character stands, and the hour and the weather there.
function Stage.place()
    return { x = scene.x, y = scene.y, z = scene.z, heading = scene.heading }
end

function Stage.sky() return sky end

--- The character at a point of the screen (0 to 1), or nil.
function Stage.at(x, y)
    local best, near = nil, 0.07
    for _, entry in ipairs(peds) do
        local at = GetEntityCoords(entry.ped)
        local seen, sx, sy = GetScreenCoordFromWorldCoord(at.x, at.y, at.z)
        if seen and math.abs(sx - x) < near and math.abs(sy - y) < 0.4 then
            best, near = entry.id, math.abs(sx - x)
        end
    end
    return best
end

--- Leave the scene. The player's ped stays hidden until Stage.free.
function Stage.leave()
    shown = shown + 1
    empty()
    Stage.on = false
end

--- Give the player their ped back.
function Stage.free()
    local ped = PlayerPedId()
    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    SetEntityInvincible(ped, false)
    FreezeEntityPosition(ped, false)
    SetPlayerControl(PlayerId(), true, 0)
end

--- Show the player's own ped with `model` at `at`, where it cannot move.
function Stage.stand(model, at)
    local ped = Dress.model(model)
    SetEntityCoordsNoOffset(ped, at.x + 0.0, at.y + 0.0, at.z + 0.0, false, false, false)
    SetEntityHeading(ped, at.heading + 0.0)
    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    FreezeEntityPosition(ped, true)
end
