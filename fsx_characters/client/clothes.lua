-- SPDX-License-Identifier: Apache-2.0
-- Tells the server what the character wears, so that it stands on the
-- screen, and comes back, in the same clothes. Sent only when it changed.

Clothes = {}

local EVERY = 30000 -- ms
local run, last = 0, nil

--- Send the clothes when they changed. With `ending`, stop afterwards.
function Clothes.report(ending)
    if run == 0 then return end
    local worn = Config.look.keepClothes and Dress.read(PlayerPedId())
    local text = worn and json.encode(worn)
    if text and text ~= last then
        last = text
        Main.ask('wearing', worn)
    end
    if ending then run, last = 0, nil end
end

local heard = {}

--- An appearance script that changes the clothes says so.
local function listen()
    local name = Provider.name()
    if not name or heard[name] then return end
    heard[name] = true
    AddEventHandler(name .. ':changed', function() SetTimeout(500, function() Clothes.report() end) end)
end

--- Start watching, a moment after the character is in the world.
function Clothes.start()
    if run > 0 then return end
    run = GetGameTimer() + 1
    local mine = run
    CreateThread(function()
        Wait(5000)
        while run == mine do
            listen()
            Clothes.report()
            Wait(EVERY)
        end
    end)
end

-- A clothing script can say at once that something changed.
AddEventHandler(GetCurrentResourceName() .. ':clothesChanged', function()
    SetTimeout(500, function() Clothes.report() end)
end)
