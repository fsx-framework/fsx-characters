-- SPDX-License-Identifier: Apache-2.0
-- The one camera of the screen. It glides to where it should be, with a soft
-- start and a soft stop also when the goal changes on the way, and never
-- stays behind: Camera.stop gives the game back in every case. While it is
-- on, the HUD is hidden, the controls are off, and the player sees the hour
-- and the weather of the scene.

Camera = { on = false, SLOW = 4.2 }

local QUICK = 8.0 -- how fast it glides; Camera.SLOW from one character to another
local BACK, MOST = 0.13, 1.2 -- it draws back while it is fast: seconds, metres
local FAR = 60.0 -- metres; further away it cuts instead
local AXES = { 'x', 'y', 'z', 'ax', 'ay', 'az', 'fov' }
local cam, now, goal, sky
local speed, pace = {}, QUICK

local function set()
    local dx, dy = now.x - now.ax, now.y - now.ay
    local far = math.sqrt(dx * dx + dy * dy)
    local vx, vy = speed.x or 0.0, speed.y or 0.0
    local back = far > 0.1 and math.min(MOST, math.sqrt(vx * vx + vy * vy) * BACK) / far or 0.0
    SetCamCoord(cam, now.x + dx * back + 0.0, now.y + dy * back + 0.0, now.z + 0.0)
    PointCamAtCoord(cam, now.ax + 0.0, now.ay + 0.0, now.az + 0.0)
    SetCamFov(cam, now.fov + 0.0)
end

--- One step towards the goal, like a spring that does not swing.
local function glide(seconds)
    if not now or not goal then return end
    local far = math.abs(goal.x - now.x) + math.abs(goal.y - now.y) > FAR
    local cut = far or not Config.screen.motion or Config.screen.light
    local fade = math.exp(-pace * seconds)
    local moved, to, fast = false, {}, {}
    for _, k in ipairs(AXES) do
        local off, v = now[k] - goal[k], speed[k] or 0.0
        moved = moved or math.abs(off) > 0.0005 or math.abs(v) > 0.001
        local push = (v + pace * off) * seconds
        to[k] = cut and goal[k] or goal[k] + (off + push) * fade
        fast[k] = cut and 0.0 or (v - pace * push) * fade
    end
    if not moved then return end
    now, speed = to, fast
    set()
end

local function weather()
    if not sky then return end
    SetOverrideWeather(sky.weather)
    SetWeatherTypeNowPersist(sky.weather)
end

local function run()
    local last, tick = GetGameTimer(), 0
    while Camera.on do
        local t = GetGameTimer()
        HideHudAndRadarThisFrame()
        DisableAllControlActions(0)
        if sky then NetworkOverrideClockTime(sky.hour, 0, 0) end
        glide(math.min(0.1, (t - last) / 1000))
        last = t
        if t >= tick then
            tick = t + 1000
            weather()
            if Stage then Stage.guard() end
        end
        Wait(0)
    end
end

--- Take the view. `hour` and `weather` are only for this player.
function Camera.start(hour, name)
    sky = hour and { hour = hour, weather = name } or nil
    weather()
    if Camera.on then return end
    Camera.on = true
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    CreateThread(run)
end

--- Look from (x, y, z) at (ax, ay, az). With `cut` it is there at once,
--- else it glides, as fast as `rate` says.
function Camera.to(view, cut, rate)
    if not Camera.on then return end
    goal, pace = view, rate or QUICK
    if now and not cut then return end
    now, speed = view, {}
    set()
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
end

--- Give the game back: camera, hour, weather and what is loaded around.
function Camera.stop()
    if not Camera.on then return end
    Camera.on, now, goal, speed = false, nil, nil, {}
    RenderScriptCams(false, false, 0, true, true)
    SetCamActive(cam, false)
    DestroyCam(cam, false)
    cam = nil
    ClearFocus()
    if sky then
        NetworkClearClockTimeOverride()
        ClearOverrideWeather()
        ClearWeatherTypePersist()
        sky = nil
    end
end
