-- SPDX-License-Identifier: Apache-2.0
-- The owner's menu in the game: places and scenes where the owner stands.
-- The menu is on the client; every request is checked here against the
-- command's permission, and positions are read on the server.

local EVENT = GetCurrentResourceName() .. ':'
local KINDS = { places = true, scenes = true }
local ACTIONS = {}

local function allowed(src)
    return IsPlayerAceAllowed(tostring(src), 'command.' .. Config.admin)
end

local function tell(src, key, vars, kind)
    TriggerClientEvent(EVENT .. 'admin', src, { say = FSX.locale(key, vars), kind = kind })
end

local function show(src, kind)
    local lists = {}
    for name in pairs(KINDS) do
        lists[name] = {}
        for i, one in ipairs(Places.list(name)) do
            lists[name][i] = { id = one.id, label = one.label }
        end
    end
    TriggerClientEvent(EVENT .. 'admin', src, {
        menu = kind or 'main', places = lists.places, scenes = lists.scenes,
        scene = Config.scene.name, first = Config.spawn.first,
        own = { places = Places.saved.places ~= nil, scenes = Places.saved.scenes ~= nil },
    })
end

local function here(src)
    local ped = GetPlayerPed(src)
    local at = GetEntityCoords(ped)
    return { x = at.x, y = at.y, z = at.z, heading = GetEntityHeading(ped) }
end

--- A free ID made from a label.
local function idFor(list, label)
    local base = label:lower():gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', ''):sub(1, 24)
    if base == '' then base = 'place' end
    local used = {}
    for _, one in ipairs(list) do used[one.id] = true end
    local id, n = base, 1
    while used[id] do
        n = n + 1
        id = base .. n
    end
    return id
end

--- The list with entry `id` replaced by `change(entry)`; nil removes it.
local function with(list, id, change)
    local out, found = {}, false
    for _, one in ipairs(list) do
        if one.id == id then
            found = true
            one = change(Chars.copy(one))
        end
        if one then out[#out + 1] = one end
    end
    return found and out or nil
end

function ACTIONS.add(src, list, p)
    local label = Checks.label(p.label, 40)
    if not label then return nil end
    local out, one = Chars.copy(list), here(src)
    one.id, one.label = idFor(list, label), label
    out[#out + 1] = one
    return out
end

function ACTIONS.move(src, list, p)
    return with(list, p.id, function(one)
        for k, v in pairs(here(src)) do one[k] = v end
        return one
    end)
end

function ACTIONS.rename(_, list, p)
    local label = Checks.label(p.label, 40)
    return label and with(list, p.id, function(one)
        one.label = label
        return one
    end)
end

function ACTIONS.remove(_, list, p)
    return with(list, p.id, function() return nil end)
end

function ACTIONS.up(_, list, p)
    local out = Chars.copy(list)
    for i = 2, #out do
        if out[i].id == p.id then
            out[i], out[i - 1] = out[i - 1], out[i]
            return out
        end
    end
    return nil
end

local function go(src, list, id)
    for _, one in ipairs(list) do
        local at = one.id == id and Checks.point(one)
        if at then
            local ped = GetPlayerPed(src)
            SetEntityCoords(ped, at.x + 0.0, at.y + 0.0, at.z + 0.0, false, false, false, false)
            SetEntityHeading(ped, at.heading + 0.0)
        end
    end
end

RegisterNetEvent(EVENT .. 'admin', function(p)
    local src = Checks.int(source)
    local s = src and Chars.sessions[src]
    if not s or s.phase ~= 'playing' or s.editing or type(p) ~= 'table' or not allowed(src) or not KINDS[p.list] then return end
    if not Checks.allow(src) then return end
    local list = Places.list(p.list)
    if p.action == 'go' then return go(src, list, p.id) end
    local change = ACTIONS[p.action]
    local out = change and change(src, list, p)
    if p.action ~= 'reset' and not out then return tell(src, 'admin.failed', { code = 'NOT_FOUND' }, 'error') end
    s.editing = true
    CreateThread(function()
        local called, ok, code = pcall(Places.save, p.list, out)
        s.editing = nil
        if not called then
            print('[fsx_characters] ' .. tostring(ok))
            ok, code = nil, 'UNAVAILABLE'
        end
        if ok then
            tell(src, 'admin.saved', nil, 'success')
        else
            tell(src, 'admin.failed', { code = code }, 'error')
        end
        show(src, p.list)
    end)
end)

if Config.admin then
    FSX.command(Config.admin, function(ctx) show(ctx.source) end, { ace = true })
end
