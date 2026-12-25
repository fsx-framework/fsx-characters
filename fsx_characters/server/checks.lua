-- SPDX-License-Identifier: Apache-2.0
-- Checks of everything a client sends: the identity, slots, character IDs,
-- the typed name before deleting, and the rate limit of each player. The
-- core checks the identity again and decides.

Checks = {}

local GENDERS = { male = true, female = true }
local MAX_SLOTS = 16
local CORE_SLOTS = 4 -- of a player without a number of their own, in FSX Core 1.0
local MONTH = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }

--- A whole number, or nil.
function Checks.int(v)
    v = tonumber(v)
    return v and math.tointeger(v) or nil
end

local function count(s)
    return type(s) == 'string' and utf8.len(s) or nil
end

local function trim(s)
    return type(s) == 'string' and #s <= 400 and s:match('^%s*(.-)%s*$') or nil
end

--- One part of a name: 1 to 32 letters, spaces, ' and -, with a letter.
--- Characters beyond ASCII count as letters; the core has the exact rule.
function Checks.name(s)
    local n = count(s)
    if not n or n < 1 or n > 32 or s:match('%c') then return false end
    if not s:match('%a') and not s:match('[\192-\255]') then return false end
    return not s:match("[^%a '%-\128-\255]")
end

local function leap(y)
    return y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
end

--- `YYYY-MM-DD` as { y, m, d }, or nil.
function Checks.date(s)
    if type(s) ~= 'string' or #s ~= 10 then return nil end
    local y, m, d = s:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if not y or y < 1 or m < 1 or m > 12 or d < 1 then return nil end
    if d > ((m == 2 and leap(y)) and 29 or MONTH[m]) then return nil end
    return { y = y, m = m, d = d }
end

--- Today in UTC, as the core counts ages.
function Checks.today()
    local t = os.date('!*t', os.time())
    return { y = t.year, m = t.month, d = t.day }
end

function Checks.iso(d)
    return ('%04d-%02d-%02d'):format(d.y, d.m, d.d)
end

--- Full years from `birth` to `today`, or nil before birth.
function Checks.age(birth, today)
    if today.y * 10000 + today.m * 100 + today.d < birth.y * 10000 + birth.m * 100 + birth.d then return nil end
    local had = today.m * 100 + today.d >= birth.m * 100 + birth.d
    return today.y - birth.y - (had and 0 or 1)
end

--- Whether a character must have a nationality. Never without a list.
function Checks.needsNationality()
    local F, list = Config.form, Config.nationalities
    return F.nationality and F.nationalityRequired and type(list) == 'table' and #list > 0
end

--- A clean identity for the core, or nil and a reason the page can show.
function Checks.profile(p, today)
    if type(p) ~= 'table' then return nil, 'BAD_PROFILE' end
    local F = Config.form
    local first, last = trim(p.firstName), trim(p.lastName)
    if not Checks.name(first) then return nil, 'BAD_FIRST_NAME' end
    if not Checks.name(last) then return nil, 'BAD_LAST_NAME' end
    if count(first .. ' ' .. last) > 48 then return nil, 'NAME_TOO_LONG' end
    local birth = Checks.date(p.birthDate)
    if not birth then return nil, 'BAD_BIRTH_DATE' end
    local age = Checks.age(birth, today or Checks.today())
    if not age or age < F.minAge or age > F.maxAge then return nil, 'BAD_AGE' end
    if not GENDERS[p.gender] then return nil, 'BAD_GENDER' end
    local out = { firstName = first, lastName = last, birthDate = p.birthDate, gender = p.gender }
    if F.nationality and p.nationality ~= nil and p.nationality ~= '' then
        local nat = trim(p.nationality)
        local n = count(nat)
        if not n or n < 1 or n > 48 or nat:match('%c') then return nil, 'BAD_NATIONALITY' end
        out.nationality = nat
    elseif Checks.needsNationality() then
        return nil, 'NO_NATIONALITY'
    end
    if F.height and p.heightCm ~= nil then
        local h = type(p.heightCm) == 'number' and math.tointeger(p.heightCm)
        if not h or h < F.heightMin or h > F.heightMax then return nil, 'BAD_HEIGHT' end
        out.heightCm = h
    end
    return out
end

--- How many characters player `src` can have, 1 to 16: the player's own
--- number in the core, or `characters.slots`, never more than the core allows.
function Checks.slots(src)
    local n, own = FSX.accountSlots(src)
    if math.type(n) ~= 'integer' then n = CORE_SLOTS end
    -- FSX Core 1.0 does not tell whose number it is.
    if own == nil then own = n ~= CORE_SLOTS end
    if not own then n = math.min(n, Config.characters.slots) end
    return math.max(1, math.min(MAX_SLOTS, n))
end

--- A slot of player `src`, or nil.
function Checks.slot(v, src)
    return math.type(v) == 'integer' and v >= 1 and v <= Checks.slots(src) and v or nil
end

--- A character ID in the form the core gives them, or nil.
function Checks.characterId(v)
    if type(v) ~= 'string' or #v < 1 or #v > 64 or v:match('[^%w%._:%-]') then return nil end
    return v
end

--- Whether the typed text is the character's name. Case does not count.
function Checks.confirms(typed, displayName)
    local text = trim(typed)
    return text ~= nil and type(displayName) == 'string' and text:lower() == displayName:lower()
end

--- A point on the map with its heading, or nil.
function Checks.point(p)
    if type(p) ~= 'table' then return nil end
    local out = {}
    for _, axis in ipairs({ 'x', 'y', 'z' }) do
        local v = tonumber(p[axis])
        if not v or v ~= v then return nil end
        out[axis] = v + 0.0
    end
    if math.abs(out.x) > 10000 or math.abs(out.y) > 10000 or out.z < -250 or out.z > 2700 then return nil end
    if out.x == 0 and out.y == 0 and out.z == 0 then return nil end
    local heading = tonumber(p.heading) or 0.0
    out.heading = (heading == heading and math.abs(heading) < 1e6 and heading or 0.0) % 360
    return out
end

--- A label a player or a script gave, trimmed and without control
--- characters, at most `max` characters, or nil.
function Checks.label(s, max)
    local text = trim(s)
    local n = count(text)
    if not n or n < 1 or n > max or text:match('%c') then return nil end
    return text
end

-- ------------------------------------------------------------ rate limit

local buckets = {}

--- Whether player `src` may make one more request now.
function Checks.allow(src)
    local now, r = GetGameTimer(), Config.rate
    local b = buckets[src] or { tokens = r.burst, at = now }
    local tokens = math.min(r.burst, b.tokens + (now - b.at) * r.perSecond / 1000)
    buckets[src] = { tokens = tokens >= 1 and tokens - 1 or tokens, at = now }
    return tokens >= 1
end

function Checks.forget(src)
    buckets[src] = nil
end
