-- SPDX-License-Identifier: Apache-2.0
-- Reads and saves how a character looks: in this package's own character
-- data, or from the appearance script when one runs.

Looks = {}

local KEY = 'look'

--- The look of the ready character `actor` of player `src`: the look or
--- nil, and whether that is certain. In a coroutine.
function Looks.read(src, actor)
    if Provider.name() then
        local ok, look = Provider.call('getPlayerAppearance', src)
        return ok and type(look) == 'table' and look or nil, ok
    end
    local page = FSX.data.get(actor, { keys = { KEY } })
    if type(page) ~= 'table' or type(page.items) ~= 'table' then return nil, false end
    local item = page.items[1]
    return item and Look.clean(item.value) or nil, true, item and item.version or '0'
end

--- `look` in the clothes of `worn`, which came from the player's game, or
--- with `kept` from here, where it was checked.
function Looks.dressed(src, look, worn, kept)
    if not Provider.name() then return Look.dressed(look, worn) end
    if not Provider.scene() then return worn end
    local ok, out = Provider.call('getWornAppearance', src, worn, kept == true)
    return ok and type(out) == 'table' and out or look
end

--- Save a look made here. True, or nil and a code. In a coroutine.
function Looks.save(s, look)
    local actor = s.play.actor
    local function handle()
        return Chars.same(FSX.actor(s.source), actor) and actor or nil
    end
    for _ = 1, 2 do
        local _, known, version = Looks.read(s.source, actor)
        if not known then return nil, 'UNAVAILABLE' end
        local receipt, code = Ops.run(s, 'look', handle, function(h, id)
            return FSX.data.set(h, { key = KEY, value = look, expectedVersion = version or '0' }, id)
        end, function() Chars.result(s, 'look', false, 'PENDING') end)
        if not receipt then return nil, code end
        local ok, why = Ops.done(receipt)
        if ok then return true end
        if why ~= 'STATE_CHANGED' then return nil, why end
    end
    return nil, 'STATE_CHANGED'
end
