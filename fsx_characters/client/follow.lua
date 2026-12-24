-- SPDX-License-Identifier: Apache-2.0
-- Which characters stand where. With `scene.last` the chosen one stands
-- where it left the game, and one without such a place in the owner's scene.
-- Without it, everybody stands in the scene. One change runs at a time; the
-- newest one counts.

Follow = {}

local home -- the owner's scene
local last = {} -- the last places, by character ID
local unfit = {} -- characters whose last place has no room or no ground
local want, busy
local turn = 0 -- counts every stop, so a change under way ends

local function place(id)
    if not id or not Config.scene.last or Config.screen.light or unfit[id] then return nil end
    return last[id]
end

--- Take what the server sent: the scene and the last places.
function Follow.set(scene, places)
    home, last, unfit = scene or home, places or {}, {}
end

--- The characters that stand in the scene now, with `selected` chosen.
local function company(cards, selected)
    local all, out = Config.scene.together and not Config.screen.light and not place(selected), {}
    for _, c in ipairs(cards) do
        if c.characterId == selected or all and not place(c.characterId) then out[#out + 1] = c end
    end
    return out
end

--- Go where character `id` stands. Nil when something newer took over.
local function travel(id)
    local at = place(id)
    if at then
        local there = Stage.enter({ x = at.x, y = at.y, z = at.z, heading = at.heading, last = true, hour = home and home.hour, weather = home and home.weather })
        if there ~= false then return there end
        unfit[id] = true
    end
    return Stage.enter(home)
end

local function go(w)
    local mine = turn
    if not travel(w.selected) then return end
    if w.model then
        Stage.single(w.model, w.look)
    else
        local list = company(w.cards, w.selected)
        if not w.fresh and Stage.holds(list) then Stage.select(w.selected) else Stage.show(list, w.selected) end
    end
    if turn == mine and not want and Stage.on then Load.bright() end
end

--- Show `w`: { cards, selected }, with `fresh` when the cards changed, and
--- with { model, look } for one new character instead of them. Comes back
--- when it is done. In a coroutine.
function Follow.show(w)
    want = w
    if busy then
        Stage.hurry()
        while busy do Wait(0) end
        return
    end
    busy = true
    while want do
        local now = want
        want = nil
        local ok, problem = pcall(go, now)
        if not ok then print(('[fsx_characters] scene: %s'):format(tostring(problem))) end
    end
    busy = false
end

--- Another step starts: whatever is under way ends without a change.
function Follow.stop()
    want, turn = nil, turn + 1
    Stage.hurry()
end
