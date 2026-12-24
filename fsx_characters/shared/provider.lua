-- SPDX-License-Identifier: Apache-2.0
-- Finds the appearance script of the server: a started resource with
--   fsx_looks 'yes'     it makes the look of a new character in the world
--   fsx_looks 'scene'   it does so before the character enters the world
-- in its manifest (docs/appearance.md). While one runs, it owns the looks.

Provider = {}

local OWN = GetCurrentResourceName()
local found, kind -- its name, false for none, nil when not looked yet; and the value of its line

local function search()
    for i = 0, GetNumResources() - 1 do
        local name = GetResourceByFindIndex(i)
        local value = name and name ~= OWN and GetResourceState(name) == 'started' and GetResourceMetadata(name, 'fsx_looks', 0)
        if value then
            kind = value
            return name
        end
    end
    return false
end

--- The name of the appearance script, or nil.
function Provider.name()
    if found == nil then found = search() end
    return found or nil
end

--- The name of the appearance script when its creation opens in the scene.
function Provider.scene()
    local name = Provider.name()
    return name and kind == 'scene' and name or nil
end

--- Call an export of the appearance script. False when there is none or it
--- failed, else true and its answer.
function Provider.call(export, ...)
    local name = Provider.name()
    if not name then return false end
    local args = table.pack(...)
    local ok, answer = pcall(function()
        local target = exports[name]
        return target[export](target, table.unpack(args, 1, args.n))
    end)
    if not ok then print(('[%s] %s of %s failed: %s'):format(OWN, export, name, tostring(answer))) end
    return ok, answer
end

local function forget() found = nil end

local side = IsDuplicityVersion() and 'on' or 'onClient'
AddEventHandler(side .. 'ResourceStart', forget)
AddEventHandler(side .. 'ResourceStop', function(name)
    -- It still counts as started in this moment.
    if name == found then found = false else found = nil end
end)
