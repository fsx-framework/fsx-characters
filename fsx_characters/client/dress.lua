-- SPDX-License-Identifier: Apache-2.0
-- Puts a look on a ped and reads it back: through the appearance script
-- when one runs, else as shared/look.lua describes it.

Dress = {}

local HAIR = 2 -- the component of the hair
local TINTS = { [1] = 1, [2] = 1, [10] = 1, [5] = 2, [8] = 2 } -- overlays with a colour: 1 hair, 2 make-up
local CLOTHES = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local PROPS = { 0, 1, 2, 6, 7 }

local function wear(ped, look)
    for id, piece in pairs(look.clothes) do
        SetPedComponentVariation(ped, tonumber(id), piece[1], piece[2], 0)
    end
    for _, id in ipairs(PROPS) do
        local piece = look.props[tostring(id)]
        if piece and piece[1] >= 0 then
            SetPedPropIndex(ped, id, piece[1], piece[2], true)
        else
            ClearPedProp(ped, id)
        end
    end
end

local function body(ped, look)
    local p = look.parents
    SetPedHeadBlendData(ped, p.mother, p.father, 0, p.mother, p.father, 0, p.shape / 100, p.skin / 100, 0.0, false)
    for i, v in ipairs(look.face) do SetPedFaceFeature(ped, i - 1, v / 100) end
    SetPedComponentVariation(ped, HAIR, look.hair.style, 0, 0)
    SetPedHairColor(ped, look.hair.colour, look.hair.highlight)
    SetPedEyeColor(ped, look.eyes)
    for id, o in pairs(look.overlays) do
        local n = tonumber(id)
        SetPedHeadOverlay(ped, n, o[1] < 0 and 255 or o[1], o[2] / 100)
        if TINTS[n] then SetPedHeadOverlayColor(ped, n, TINTS[n], o[3], o[3]) end
    end
end

--- Put `look` on `ped`. False when it stays as it was.
function Dress.apply(ped, look)
    if type(look) ~= 'table' then return false end
    if Provider.name() then return (Provider.call('setPedAppearance', ped, look)) end
    local clean = Look.clean(look)
    if not clean then return false end
    body(ped, clean)
    wear(ped, clean)
    return true
end

--- What `ped` wears now, or nil when there is nothing to remember.
function Dress.read(ped)
    if Provider.name() then
        local ok, look = Provider.call('getPedAppearance', ped)
        return ok and type(look) == 'table' and look or nil
    end
    local model
    for _, name in pairs(Config.models) do
        if GetEntityModel(ped) == GetHashKey(name) then model = name end
    end
    if not model then return nil end
    local out = { model = model, clothes = {}, props = {} }
    for _, id in ipairs(CLOTHES) do
        out.clothes[tostring(id)] = { GetPedDrawableVariation(ped, id), GetPedTextureVariation(ped, id) }
    end
    for _, id in ipairs(PROPS) do
        local drawable = GetPedPropIndex(ped, id)
        out.props[tostring(id)] = { drawable, math.max(0, GetPedPropTextureIndex(ped, id)) }
    end
    return out
end

--- Give the player's own ped `model`. Returns the ped.
function Dress.model(model)
    local hash = Load.anyModel(model)
    if hash then
        SetPlayerModel(PlayerId(), hash)
        SetModelAsNoLongerNeeded(hash)
    end
    local ped = PlayerPedId()
    SetPedDefaultComponentVariation(ped)
    return ped
end
