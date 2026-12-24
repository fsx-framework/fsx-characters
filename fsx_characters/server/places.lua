-- SPDX-License-Identifier: Apache-2.0
-- The places where a character can appear, and the scenes. Both come from
-- config.lua, until the owner changes them in the game: then the list saved
-- in the core counts. Other scripts add places of their own, such as homes.

Places = { saved = {}, ready = false }

local KINDS = { places = 48, scenes = 12 } -- how many of each can be saved
local sources = {} -- { resource, fn } of addPlaces

--- The list of `kind` in force.
function Places.list(kind)
    return Places.saved[kind] and Places.saved[kind].list or Config[kind] or {}
end

--- A place or a scene as it is saved, or nil.
function Places.clean(raw)
    local at = Checks.point(raw)
    if not at or type(raw.id) ~= 'string' or not raw.id:match('^[%w_-]+$') or #raw.id > 32 then return nil end
    at.id, at.label = raw.id, Checks.label(raw.label, 40) or raw.id
    if type(raw.groups) == 'table' and next(raw.groups) then
        at.groups = {}
        for group, grade in pairs(raw.groups) do
            if type(group) == 'string' then at.groups[group] = math.tointeger(tonumber(grade)) or 0 end
        end
    end
    local hour = math.tointeger(tonumber(raw.hour))
    if hour and hour >= 0 and hour <= 23 then at.hour = hour end
    if type(raw.weather) == 'string' and raw.weather:match('^%u+$') then at.weather = raw.weather end
    for _, k in ipairs({ 'gap', 'distance', 'height' }) do
        local v = tonumber(raw[k])
        if v and v > -20 and v < 50 then at[k] = v + 0.0 end
    end
    return at
end

--- The scene the owner chose, or the first one.
function Places.scene()
    local list = Places.list('scenes')
    for _, one in ipairs(list) do
        if one.id == Config.scene.name then return Places.clean(one) end
    end
    return list[1] and Places.clean(list[1]) or nil
end

-- ------------------------------------------------------------ choosing

local function member(groups, held)
    if not groups then return true end
    for _, g in ipairs(type(held) == 'table' and held or {}) do
        local need = groups[g.groupId]
        if need and (math.tointeger(g.grade) or 0) >= need then return true end
    end
    return false
end

local function option(kind, id, place, more)
    local out = { id = id, kind = kind, x = place.x, y = place.y, z = place.z, heading = place.heading, label = place.label }
    for k, v in pairs(more or {}) do out[k] = v end
    return out
end

--- The places other scripts have for this character.
local function added(src, character)
    local out = {}
    for _, one in ipairs(sources) do
        local ok, list = pcall(one.fn, src, character)
        if not ok then
            print(('[fsx_characters] the places of %s failed: %s'):format(one.resource, tostring(list)))
        end
        for _, raw in ipairs(ok and type(list) == 'table' and list or {}) do
            local at = type(raw) == 'table' and Checks.point(raw)
            local label, id = at and Checks.label(raw.label, 48), at and tostring(raw.id or '')
            if label and #id >= 1 and #id <= 64 and #out < 32 then
                at.label = label
                out[#out + 1] = option('script', one.resource .. ':' .. id, at, { resource = one.resource, placeId = raw.id, first = raw.first == true or nil })
            end
        end
    end
    return out
end

--- Where character `play` may appear: the list, and whether the player has
--- a choice. The first entry is taken when they do not choose. In a
--- coroutine.
function Places.options(src, play)
    local S, session = Config.spawn, type(play.session) == 'table' and play.session or {}
    -- A place saved while the player was still choosing is not a real one.
    local inside = (math.tointeger(session.bucket) or 0) >= Config.bucketBase
    local last = not inside and Checks.point(session.position) or nil
    local lastOption = last and option('last', 'last', last, { label = FSX.locale('place.last') })
    local first, own = nil, {}
    for _, raw in ipairs(Places.list('places')) do
        local place = Places.clean(raw)
        if place and member(place.groups, play.groups) then
            own[#own + 1] = option('place', 'place:' .. place.id, place, { job = place.groups ~= nil or nil, placeId = place.id })
            if place.id == S.first then first = own[#own] end
        end
    end
    first = first or own[1]
    if not lastOption and not first then
        local scene = Places.scene()
        first = scene and option('place', 'place:first', scene) or nil
    end
    local theirs = added(src, play.character)
    if play.isNew and S.newcomers == 'first' then
        for _, o in ipairs(theirs) do
            if o.first then return { o }, false end
        end
        if first then return { first }, false end
    end
    if lastOption then
        local away = os.time() - (tonumber(session.updatedAt) or 0) / 1000
        local down = session.dead == true or session.lastStand == true
        if not S.choose or (S.downed and down) or (S.recent > 0 and away < S.recent * 60) then return { lastOption }, false end
    elseif not S.choose then
        return { first }, false
    end
    local out = {}
    if lastOption and S.last then out[1] = lastOption end
    for _, o in ipairs(theirs) do out[#out + 1] = o end
    if #out == 0 and first then out[1] = first end
    for _, o in ipairs(own) do
        if o ~= out[1] then out[#out + 1] = o end
    end
    return out, #out > 1
end

--- Another script offers places: `fn(source, character)` returns a list of
--- `{ id, label, x, y, z, heading, first }`. A new character starts at the
--- one with `first`.
function Places.add(resource, fn)
    Places.remove(resource)
    sources[#sources + 1] = { resource = resource, fn = fn }
end

function Places.remove(resource)
    local kept = {}
    for _, one in ipairs(sources) do
        if one.resource ~= resource then kept[#kept + 1] = one end
    end
    sources = kept
end

-- ------------------------------------------------------------ saving

--- Read what the owner saved. False while the core cannot answer.
function Places.load()
    local page, err = FSX.data.getShared({ keys = { 'places', 'scenes' } })
    if type(page) ~= 'table' or type(page.items) ~= 'table' then
        -- Without the grant there is nothing to read, ever.
        return err ~= nil and (err.code == 'FORBIDDEN' or err.code == 'UNSUPPORTED')
    end
    local saved = {}
    for _, item in ipairs(page.items) do
        if KINDS[item.key] and type(item.value) == 'table' and type(item.value.list) == 'table' then
            saved[item.key] = { list = item.value.list, version = item.version }
        end
    end
    Places.saved, Places.ready = saved, true
    return true
end

--- Save `list` as the owner's `kind`; nil goes back to config.lua. True, or
--- nil and a code. In a coroutine.
function Places.save(kind, list)
    if not Places.ready then return nil, 'UNAVAILABLE' end
    if list and #list > KINDS[kind] then return nil, 'TOO_MANY' end
    local id, problem = FSX.operation.new(nil)
    if not id then return nil, problem and problem.code or 'UNAVAILABLE' end
    local version = Places.saved[kind] and Places.saved[kind].version or '0'
    if not list and version == '0' then return true end
    local receipt, err = FSX.data.setShared({ key = kind, value = list and { list = list } or nil, expectedVersion = version }, id)
    -- Read back what counts now, whatever the answer was.
    Places.load()
    if not receipt then return nil, err and err.code or 'UNAVAILABLE' end
    return Ops.done(receipt)
end

CreateThread(function()
    while not Places.load() do Wait(2000) end
end)
