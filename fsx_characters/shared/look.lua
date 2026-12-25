-- SPDX-License-Identifier: Apache-2.0
-- A look, as plain whole numbers:
--   model      one of Config.models
--   parents    { mother, father, shape, skin }: the last two in percent
--   face       20 numbers from -100 to 100, in the game's order
--   hair       { style, colour, highlight }, eyes a number
--   overlays   { ['1'] = { style, strength, colour } }: beard, brows, ...
--   clothes    { ['11'] = { drawable, texture } }: the game's components
--   props      { ['0'] = { drawable, texture } }: hats, glasses, ...
-- Look.clean copies what fits and leaves out the rest; both sides use it.

Look = { FACE = 20 }

local OVERLAYS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local CLOTHES = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local PROPS = { 0, 1, 2, 6, 7 }

local function int(v, lo, hi, default)
    if type(v) ~= 'number' or v ~= v or v < lo or v > hi then return default end
    return math.tointeger(math.floor(v + 0.5)) or default
end

--- `{ [id] = { first, second } }` for the game's `ids`, keys as text.
local function pieces(raw, ids)
    local out = {}
    for _, id in ipairs(ids) do
        local piece = type(raw) == 'table' and (raw[tostring(id)] or raw[id])
        if type(piece) == 'table' then
            local drawable = int(piece[1], -1, 2000)
            if drawable then out[tostring(id)] = { drawable, int(piece[2], 0, 200, 0) } end
        end
    end
    return out
end

--- What a character wears: `{ clothes, props }`.
function Look.wear(raw)
    raw = type(raw) == 'table' and raw or {}
    return { clothes = pieces(raw.clothes, CLOTHES), props = pieces(raw.props, PROPS) }
end

--- Whether `model` is one of Config.models.
function Look.known(model)
    return type(model) == 'string' and (model == Config.models.male or model == Config.models.female)
end

--- The peds a new character can be: 'all', or a list of names.
function Look.peds()
    if Config.peds == 'all' then return 'all' end
    if type(Config.peds) == 'table' and #Config.peds > 0 then return Config.peds end
    return { Config.models.male, Config.models.female }
end

--- Whether a new character can be `model`.
function Look.allowed(model)
    local peds = Look.peds()
    if peds == 'all' then return true end
    for _, name in ipairs(peds) do
        if name == model then return true end
    end
    return false
end

--- The model a new character of a gender starts with: that of the gender, or
--- one that is allowed.
function Look.model(gender)
    local female = gender == 'female'
    local own, other = Config.models.male, Config.models.female
    if female then own, other = other, own end
    if Look.allowed(own) then return own end
    if Look.allowed(other) then return other end
    -- Without an appearance script there are only these two.
    return Provider.name() and Look.peds()[1] or own
end

--- What a new character of a gender can choose from in an editor: the body of
--- the gender, not the other one, and what the owner added.
function Look.choices(gender)
    local peds = Look.peds()
    if peds == 'all' then return peds end
    local M, own, out = Config.models, Look.model(gender), {}
    local other = own == M.male and M.female or M.male
    for _, name in ipairs(peds) do
        if name ~= other then out[#out + 1] = name end
    end
    return out
end

--- A checked copy of a look, or nil when it is none.
function Look.clean(raw)
    if type(raw) ~= 'table' or not Look.known(raw.model) then return nil end
    local parents = type(raw.parents) == 'table' and raw.parents or {}
    local hair = type(raw.hair) == 'table' and raw.hair or {}
    local out = Look.wear(raw)
    out.model = raw.model
    out.parents = {
        mother = int(parents.mother, 0, 45, 21), father = int(parents.father, 0, 45, 0),
        shape = int(parents.shape, 0, 100, 50), skin = int(parents.skin, 0, 100, 50),
    }
    out.face = {}
    for i = 1, Look.FACE do out.face[i] = int(type(raw.face) == 'table' and raw.face[i], -100, 100, 0) end
    out.hair = { style = int(hair.style, 0, 1000, 0), colour = int(hair.colour, 0, 63, 0), highlight = int(hair.highlight, 0, 63, 0) }
    out.eyes = int(raw.eyes, 0, 31, 0)
    out.overlays = {}
    for _, id in ipairs(OVERLAYS) do
        local o = type(raw.overlays) == 'table' and (raw.overlays[tostring(id)] or raw.overlays[id])
        if type(o) == 'table' then
            out.overlays[tostring(id)] = { int(o[1], -1, 255, -1), int(o[2], 0, 100, 100), int(o[3], 0, 63, 0) }
        end
    end
    return out
end

--- `look` with the clothes of `worn`, when both are the same model.
function Look.dressed(look, worn)
    if type(look) ~= 'table' or type(worn) ~= 'table' or worn.model ~= look.model then return look end
    local out = {}
    for k, v in pairs(look) do out[k] = v end
    local wear = Look.wear(worn)
    if next(wear.clothes) then out.clothes, out.props = wear.clothes, wear.props end
    return out
end

--- The outfits of config.lua for `model`.
function Look.outfits(model)
    return Config.outfits[model == Config.models.female and 'female' or 'male'] or {}
end

--- The look of a new character with `model` in outfit `n` of config.lua.
function Look.first(model, n)
    local female = model == Config.models.female
    local outfits = Look.outfits(model)
    local outfit = outfits[int(n, 1, #outfits, 1)]
    local clothes = {}
    for id, piece in pairs(outfit and outfit.wear or {}) do clothes[tostring(id)] = { piece[1], piece[2] } end
    return Look.clean({
        model = model, parents = { mother = 21, father = 0, shape = female and 30 or 70, skin = 50 },
        hair = { style = female and 4 or 2, colour = 3, highlight = 3 }, overlays = { ['2'] = { 0, 100, 3 } }, clothes = clothes,
    })
end
