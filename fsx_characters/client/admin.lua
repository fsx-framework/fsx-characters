-- SPDX-License-Identifier: Apache-2.0
-- The owner's menu: places and scenes, with fsx_lib's menus. The server
-- checks the permission and does the work.

local EVENT = GetCurrentResourceName() .. ':admin'
local lib = exports.fsx_lib

local function T(key, vars) return FSX.locale(key, vars) end

local function send(list, action, id, label)
    TriggerServerEvent(EVENT, { list = list, action = action, id = id, label = label })
end

--- Ask for a name, in a thread of its own.
local function named(title, default, fn)
    CreateThread(function()
        local values = lib:inputDialog(title, {
            { type = 'input', label = T('admin.name'), required = true, maxLength = 40, default = default },
        })
        if values and values[1] then fn(values[1]) end
    end)
end

local function sure(title, fn)
    CreateThread(function()
        if lib:alertDialog({ header = title, cancel = true }) == 'confirm' then fn() end
    end)
end

local function entry(list, one)
    return {
        id = ('fsx_characters_%s_%s'):format(list, one.id), title = one.label, menu = 'fsx_characters_' .. list,
        options = {
            { title = T('admin.go'), description = T('admin.id', { id = one.id }), onSelect = function() send(list, 'go', one.id) end },
            { title = T('admin.move'), description = T('admin.move_help'), onSelect = function()
                sure(T('admin.move_sure', { name = one.label }), function() send(list, 'move', one.id) end)
            end },
            { title = T('admin.rename'), onSelect = function()
                named(T('admin.rename'), one.label, function(label) send(list, 'rename', one.id, label) end)
            end },
            { title = T('admin.up'), onSelect = function() send(list, 'up', one.id) end },
            { title = T('admin.remove'), onSelect = function()
                sure(T('admin.remove_sure', { name = one.label }), function() send(list, 'remove', one.id) end)
            end },
        },
    }
end

local function lists(d)
    local menus = { {
        id = 'fsx_characters_main', title = T('admin.title'),
        options = {
            { title = T('admin.places'), description = T('admin.places_help'), menu = 'fsx_characters_places' },
            { title = T('admin.scenes'), description = T('admin.scenes_help'), menu = 'fsx_characters_scenes' },
        },
    } }
    for _, list in ipairs({ 'places', 'scenes' }) do
        local options = { { title = T('admin.add_' .. list), description = T('admin.add_help'), onSelect = function()
            named(T('admin.add_' .. list), nil, function(label) send(list, 'add', nil, label) end)
        end } }
        for _, one in ipairs(d[list] or {}) do
            local menu = entry(list, one)
            menus[#menus + 1] = menu
            local used = one.id == (list == 'scenes' and d.scene or d.first)
            options[#options + 1] = { title = one.label, menu = menu.id, description = used and T('admin.used_' .. list) or nil }
        end
        if d.own and d.own[list] then
            options[#options + 1] = { title = T('admin.reset'), description = T('admin.reset_help'), onSelect = function()
                sure(T('admin.reset_sure'), function() send(list, 'reset') end)
            end }
        end
        menus[#menus + 1] = { id = 'fsx_characters_' .. list, title = T('admin.' .. list), menu = 'fsx_characters_main', options = options }
    end
    return menus
end

RegisterNetEvent(EVENT, function(d)
    if type(d) ~= 'table' then return end
    if d.say then return lib:toast({ text = d.say, kind = d.kind or 'info' }) end
    lib:registerContext(lists(d))
    lib:showContext('fsx_characters_' .. (d.menu or 'main'))
end)
