-- SPDX-License-Identifier: Apache-2.0
-- Choosing a place: the camera looks down on the one the page points at.

Flight = {}

local HEIGHT, BACK, FOV = 75.0, 55.0, 45.0
local places = {}

local function look(id, cut)
    for _, p in ipairs(places) do
        if p.id == id then
            SetFocusPosAndVel(p.x + 0.0, p.y + 0.0, p.z + 0.0, 0.0, 0.0, 0.0)
            return Camera.to({ x = p.x, y = p.y - BACK, z = p.z + HEIGHT, ax = p.x, ay = p.y, az = p.z, fov = FOV }, cut)
        end
    end
end

function Flight.open(d)
    places = d.places or {}
    Camera.start(Config.scene.hour >= 0 and Config.scene.hour or 14, 'EXTRASUNNY')
    if places[1] then look(places[1].id, true) end
    local shown = {}
    for i, p in ipairs(places) do shown[i] = { id = p.id, kind = p.kind, job = p.job, label = p.label } end
    Page.show('places', { places = shown, seconds = d.seconds })
end

function Flight.close()
    places = {}
end

RegisterNUICallback('place', function(data, cb)
    cb({ ok = true })
    if type(data) == 'table' then look(data.id) end
end)

Main.forward('pick', function(d) return { id = d.id } end)
Main.forward('placeBack', function() return {} end)
