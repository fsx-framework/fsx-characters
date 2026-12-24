-- SPDX-License-Identifier: Apache-2.0
-- What the screen shows of each character. Before a character is chosen,
-- the core gives its ID, slot, name and public numbers. The rest (job, time
-- played, last played, clothes) is remembered here from the last time it
-- was played, in the server's KVP store. It is only shown, never used to
-- decide anything.

Cards = {}

local FIELDS = {
    'firstName', 'lastName', 'birthDate', 'gender', 'nationality', 'heightCm', 'job', 'playtimeSeconds', 'lastPlayed', 'legacy',
}
local MAX_LOOK = 32768 -- bytes

local function read(key)
    local ok, value = pcall(json.decode, GetResourceKvpString(key) or 'null')
    return ok and type(value) == 'table' and value or nil
end

--- What is remembered of character `id`.
function Cards.memory(id)
    return read('card:' .. id) or {}
end

--- Remember `values` over what is known.
function Cards.remember(id, values)
    local known, out = Cards.memory(id), {}
    for _, f in ipairs(FIELDS) do
        local v = values[f]
        if v == nil then v = known[f] end
        if v ~= nil and v ~= false then out[f] = v end
    end
    SetResourceKvp('card:' .. id, json.encode(out))
end

--- "Police · Officer", "Police" or nil.
function Cards.job(job)
    if type(job) ~= 'table' or type(job.label) ~= 'string' then return nil end
    if type(job.gradeLabel) == 'string' and job.gradeLabel ~= '' then return job.label .. ' · ' .. job.gradeLabel end
    return job.label
end

--- Remember what the core says about a character that is played now.
function Cards.played(id, profile, job)
    if type(profile) ~= 'table' then return end
    Cards.remember(id, {
        firstName = profile.firstName, lastName = profile.lastName, birthDate = profile.birthDate,
        gender = profile.gender, nationality = profile.nationality, heightCm = profile.heightCm,
        job = Cards.job(job) or false, playtimeSeconds = profile.playtimeSeconds, lastPlayed = os.time(),
        legacy = profile.firstName == nil,
    })
end

--- The character stops playing after `seconds`.
function Cards.left(id, seconds)
    local known = Cards.memory(id).playtimeSeconds
    Cards.remember(id, { lastPlayed = os.time(), playtimeSeconds = (math.tointeger(known) or 0) + math.max(0, seconds) })
end

--- What the character wore last, or nil.
function Cards.look(id)
    return read('look:' .. id)
end

--- Remember what a character wears. True when it was kept.
function Cards.wear(id, look)
    if type(look) ~= 'table' or (type(look.model) ~= 'string' and type(look.model) ~= 'number') then return false end
    local ok, text = pcall(json.encode, look)
    if not ok or type(text) ~= 'string' or #text > MAX_LOOK then return false end
    SetResourceKvp('look:' .. id, text)
    return true
end

--- Remember the place that was saved, for the screen. One in another routing
--- bucket, such as the inside of a home, exists only there.
function Cards.stood(id, at, bucket)
    if not at or bucket ~= 0 then return DeleteResourceKvp('last:' .. id) end
    SetResourceKvp('last:' .. id, json.encode({ x = at.x, y = at.y, z = at.z, heading = at.heading }))
end

function Cards.forget(id)
    DeleteResourceKvp('card:' .. id)
    DeleteResourceKvp('last:' .. id)
    DeleteResourceKvp('look:' .. id)
end

--- The numbers of Config.numbers a character has: { { label, value } }.
local function numbers(id)
    local found = FSX.character.lookup({ characterId = id })
    local out = {}
    for _, n in ipairs(type(found) == 'table' and type(found.numbers) == 'table' and Config.numbers or {}) do
        local v = found.numbers[n.kind]
        if type(v) == 'string' then out[#out + 1] = { label = FSX.locale(n.label), value = v } end
    end
    return out
end

--- One card with the fields the owner shows.
local function card(id, slot, displayName)
    local m, C = Cards.memory(id), Config.cards
    local look = Cards.look(id)
    local gender = m.gender or 'male'
    return {
        characterId = id, slot = slot, displayName = displayName, gender = gender, legacy = m.legacy,
        firstName = m.firstName, lastName = m.lastName,
        birthDate = C.birthDate and m.birthDate or nil, nationality = C.nationality and m.nationality or nil,
        heightCm = C.height and m.heightCm or nil, job = C.job and m.job or nil,
        playtimeSeconds = C.playtime and m.playtimeSeconds or nil, lastPlayed = C.lastPlayed and m.lastPlayed or nil,
        numbers = FSX.hasCapability('profile.lookup') and numbers(id) or {},
        model = look and look.model or Look.model(gender), look = look,
    }
end

--- The characters of an account: `{ list, byId, last }`, or nil and a code.
--- `last` has the last place of each, by ID. In a coroutine.
function Cards.build(account)
    local found, err = FSX.character.list(account)
    if type(found) ~= 'table' then return nil, err and err.code or 'UNAVAILABLE' end
    local out = { list = {}, byId = {}, last = {} }
    for _, c in ipairs(found) do
        local slot, id = math.tointeger(c.slot), Checks.characterId(c.characterId)
        if slot and id then
            local one = card(id, slot, tostring(c.displayName or ''))
            out.list[#out.list + 1] = one
            out.byId[id] = one
            out.last[id] = Config.scene.last and Checks.point(read('last:' .. id)) or nil
        end
    end
    return out
end
