-- SPDX-License-Identifier: Apache-2.0
-- Waiting with a limit, fades, and models: the parts every step uses.

Load = {}

--- Wait until `test()` is true, at most `ms`. Whether it became true.
function Load.wait(test, ms)
    local stop = GetGameTimer() + ms
    while not test() do
        if GetGameTimer() >= stop then return false end
        Wait(0)
    end
    return true
end

function Load.dark()
    if IsScreenFadedOut() then return end
    DoScreenFadeOut(Config.fadeMs)
    Load.wait(IsScreenFadedOut, Config.fadeMs + 1000)
end

--- End the loading screen and show the game.
function Load.bright()
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    if not IsScreenFadedIn() then DoScreenFadeIn(Config.fadeMs) end
end

--- Load a model, by name or hash. Its hash, or nil.
function Load.model(model)
    local hash = type(model) == 'number' and model or GetHashKey(tostring(model))
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return nil end
    RequestModel(hash)
    return Load.wait(function() return HasModelLoaded(hash) end, Config.limits.model) and hash or nil
end

--- The model, or the standard one when it cannot be loaded.
function Load.anyModel(model)
    return Load.model(model) or Load.model(Config.models.male)
end
