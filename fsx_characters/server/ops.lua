-- SPDX-License-Identifier: Apache-2.0
-- Requests that change something in the core: create, delete, identity and
-- look. Each has one operation ID until its outcome is known. When the core
-- does not answer, FSX.operation.resolve asks for that same ID: it gives
-- what happened, or cancels the request for good. So nothing happens twice
-- and nothing is lost.
--
-- A player has one such request at a time. Its outcome is asked for with
-- growing waits (Config.settleMs) and again at the player's next request.

Ops = {}

-- The core refused before doing anything.
local REFUSED = {
    INVALID_ARGUMENT = true, NOT_YIELDABLE = true, UNSUPPORTED = true, FORBIDDEN = true,
    ID_CONFLICT = true, NOT_READY = true, STALE_SESSION = true, OVERLOADED = true,
    UNAVAILABLE = true, DEADLINE_EXCEEDED = true, POLICY_DENIED = true,
}
-- Asking again cannot help.
local HOPELESS = { FORBIDDEN = true, INVALID_ARGUMENT = true, UNSUPPORTED = true, ID_CONFLICT = true }

--- Wait in a coroutine, as work the resource still has to do.
function Ops.pause(ms)
    local p = promise.new()
    SetTimeout(ms, function() p:resolve(true) end)
    Citizen.Await(p)
end

--- Ask once what became of the open request. True when that is settled,
--- with its receipt.
local function ask(s, op)
    local handle = op.handleOf()
    if not handle then return false end
    local receipt, err = FSX.operation.resolve(handle, op.id)
    if s.op ~= op then return true end
    if receipt then
        s.op = nil
        return true, receipt
    end
    if err and HOPELESS[err.code] then
        print(('[fsx_characters] the outcome of %s %s is unknown (%s)'):format(op.kind, op.id, err.code))
        s.op = nil
        return true
    end
    return false
end

--- Settle what is still open. False while it stays open. In a coroutine.
function Ops.settle(s)
    return s.op == nil or (ask(s, s.op))
end

--- Run one request. `handleOf()` gives the account or the actor, or nil
--- when the player is gone; `send(handle, id)` makes the call. Returns the
--- receipt, or nil and a code: BUSY while an older request is open,
--- UNSETTLED when the outcome is not known yet. In a coroutine.
function Ops.run(s, kind, handleOf, send, onWait)
    if not Ops.settle(s) then return nil, 'BUSY' end
    local handle = handleOf()
    if not handle then return nil, 'STALE_SESSION' end
    local id, problem = FSX.operation.new(handle)
    if not id then return nil, problem and problem.code or 'UNAVAILABLE' end
    local op = { id = id, kind = kind, handleOf = handleOf }
    s.op = op
    local receipt, err = send(handle, id)
    if receipt then
        s.op = nil
        return receipt
    end
    local code = err and err.code
    if code and REFUSED[code] then
        s.op = nil
        return nil, code
    end
    if onWait then onWait() end
    for _, ms in ipairs(Config.settleMs) do
        Ops.pause(ms)
        if s.op ~= op then return nil, 'GONE' end
        local settled, late = ask(s, op)
        if settled then
            if late then return late end
            return nil, code or 'UNAVAILABLE'
        end
    end
    return nil, 'UNSETTLED'
end

--- The player left: name what stayed open, for the owner.
function Ops.leave(s)
    if not s.op then return end
    print(('[fsx_characters] a player left before the outcome of %s %s was known'):format(s.op.kind, s.op.id))
    s.op = nil
end

--- Whether a receipt says it happened, else nil and why not.
function Ops.done(receipt)
    if receipt.status == 'committed' then return true end
    return nil, receipt.reason or tostring(receipt.status):upper()
end
