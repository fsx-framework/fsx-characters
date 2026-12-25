-- SPDX-License-Identifier: Apache-2.0
-- Scenes, places, outfits and rules of fsx_characters. What settings.json
-- lists can be set in settings.cfg without editing this file. Distances are
-- in metres, headings in degrees and times in milliseconds.
Config = {
    -- Where the characters stand while the player chooses. They look along
    -- `heading`, and the camera looks back at them. `hour` (0 to 23) and
    -- `weather` are what the choosing player sees. Optional: a `gap` of its
    -- own, `distance` and `height` of the camera.
    -- Scenes can also be added in the game with /charadmin.
    scenes = {
        { id = 'airport', label = 'Airport', x = -1037.82, y = -2737.72, z = 20.17, heading = 328.0, hour = 19, weather = 'EXTRASUNNY' },
        { id = 'pier', label = 'Del Perro Pier', x = -1845.0, y = -1225.6, z = 13.02, heading = 140.0, hour = 18, weather = 'CLEAR' },
        { id = 'rooftop', label = 'Rooftop', x = -75.1, y = -818.9, z = 326.18, heading = 340.0, hour = 21, weather = 'CLEAR' },
        { id = 'desert', label = 'Sandy Shores airfield', x = 1747.0, y = 3273.7, z = 41.13, heading = 105.0, hour = 6, weather = 'EXTRASUNNY' },
    },
    -- `scene.last`: the chosen character stands where it left the game; one
    -- without a last place stands in the scene. `scene.gap`: metres between
    -- two characters. They stand closer where a scene has no room.
    scene = { name = 'airport', last = true, together = true, gap = 4.5, hour = -1, weather = 'SCENE' },

    -- How the characters of a scene stand: { dictionary, clip }, in turn.
    -- `female`: the dictionary for women, where it is another.
    poses = {
        { 'move_m@generic', 'idle', female = 'move_f@generic' },
    },

    -- What a character's card shows.
    cards = { job = true, playtime = true, lastPlayed = true, birthDate = true, nationality = false, height = false, locked = 0 },

    -- The numbers of the core a card shows ([identity.numbers.<kind>] in
    -- fsx.toml), in order. `label` is a key of the locales, or plain text.
    numbers = { { kind = 'citizen', label = 'number.citizen' }, { kind = 'phone', label = 'number.phone' } },

    -- `slots`: how many characters each player can have, 1 to 16.
    characters = { slots = 4, delete = true },

    -- The identity form. Ages must be inside those of [identity.profile] in
    -- fsx.toml.
    form = { minAge = 18, maxAge = 100, nationality = true, nationalityRequired = true, height = true, heightMin = 140, heightMax = 210, heightDefault = 175 },
    nationalities = {
        'American', 'Argentinian', 'Australian', 'Brazilian', 'British', 'Canadian', 'Chinese', 'Colombian',
        'Dutch', 'Filipino', 'French', 'German', 'Indian', 'Irish', 'Italian', 'Jamaican', 'Japanese',
        'Korean', 'Mexican', 'Nigerian', 'Polish', 'Portuguese', 'Russian', 'Spanish', 'Swedish', 'Turkish',
    },

    -- The look: `editor` lets a new character choose an outfit. An
    -- appearance script opens its own creation instead (docs/appearance.md).
    -- `keepClothes` lets a character come back in the clothes it left in.
    look = { editor = true, keepClothes = true },
    models = { male = 'mp_m_freemode_01', female = 'mp_f_freemode_01' },
    -- The peds a new character can be: the one of its gender, and what you add
    -- to the list. Every ped of the game, for both genders:
    --   peds = 'all',
    -- Others than these two need an appearance script (docs/appearance.md).
    peds = { 'mp_m_freemode_01', 'mp_f_freemode_01' },

    -- The outfits of a new character. Numbers are component = { drawable,
    -- texture }: 3 arms, 4 legs, 6 shoes, 8 undershirt, 11 top.
    outfits = {
        male = {
            { label = 'outfit.street', wear = { [3] = { 0, 0 }, [4] = { 0, 0 }, [6] = { 1, 0 }, [8] = { 15, 0 }, [11] = { 0, 0 } } },
            { label = 'outfit.casual', wear = { [3] = { 1, 0 }, [4] = { 1, 0 }, [6] = { 1, 1 }, [8] = { 1, 0 }, [11] = { 3, 0 } } },
            { label = 'outfit.smart', wear = { [3] = { 4, 0 }, [4] = { 10, 0 }, [6] = { 10, 0 }, [8] = { 10, 0 }, [11] = { 4, 0 } } },
            { label = 'outfit.sport', wear = { [3] = { 5, 0 }, [4] = { 5, 0 }, [6] = { 2, 6 }, [8] = { 15, 0 }, [11] = { 5, 0 } } },
        },
        female = {
            { label = 'outfit.street', wear = { [3] = { 0, 0 }, [4] = { 0, 0 }, [6] = { 1, 0 }, [8] = { 14, 0 }, [11] = { 0, 0 } } },
            { label = 'outfit.casual', wear = { [3] = { 5, 0 }, [4] = { 1, 0 }, [6] = { 1, 1 }, [8] = { 0, 0 }, [11] = { 1, 0 } } },
            { label = 'outfit.smart', wear = { [3] = { 5, 0 }, [4] = { 6, 0 }, [6] = { 0, 0 }, [8] = { 13, 0 }, [11] = { 7, 0 } } },
            { label = 'outfit.sport', wear = { [3] = { 4, 0 }, [4] = { 2, 0 }, [6] = { 4, 0 }, [8] = { 14, 0 }, [11] = { 5, 0 } } },
        },
    },

    -- Where characters appear. `last` offers the place where the character
    -- left. `downed`: a character that left while down returns there without
    -- a choice. `recent`: the same within this many minutes after leaving,
    -- 0 for never. `newcomers`: a new character chooses, or starts at
    -- `first`. `seconds`: time to choose; then the first entry is taken.
    spawn = { choose = true, last = true, downed = true, recent = 0, newcomers = 'first', first = 'airport', seconds = 120 },

    -- The places everybody can choose. With `groups`, only members of one of
    -- these groups from the given grade on:
    --   groups = { police = 0 }
    -- Places can also be added in the game with /charadmin.
    places = {
        { id = 'airport', label = 'Los Santos International', x = -1042.08, y = -2745.71, z = 21.36, heading = 330.0 },
        { id = 'legion', label = 'Legion Square', x = 195.10, y = -933.80, z = 30.69, heading = 145.0 },
        { id = 'sandy', label = 'Sandy Shores', x = 1961.20, y = 3740.80, z = 32.34, heading = 300.0 },
        { id = 'paleto', label = 'Paleto Bay', x = -440.30, y = 6019.60, z = 31.49, heading = 315.0 },
    },

    -- Back to the characters. The player stands still for `wait` seconds.
    relog = { enabled = true, command = 'relog', aliases = { 'logout' }, wait = 5, downed = false },

    -- The page. Players change these for themselves.
    screen = { title = '', logo = '', accent = '', size = 100, opacity = 82, motion = true, privacy = false, light = false },
    sound = { enabled = true, volume = 30 },

    -- The command that opens the owner's menu in the game. It needs
    --   add_ace group.admin command.charadmin allow
    admin = 'charadmin',

    -- While choosing, a player is alone in routing bucket `base` + their
    -- server ID. No other script may use these buckets.
    bucketBase = 40000,

    -- Position, health and armor are saved this often while playing. 0 saves
    -- only when the player goes back to the characters.
    saveMs = 60000,

    -- Requests per player: a bucket of `burst` that refills `perSecond`.
    rate = { burst = 8, perSecond = 2 },

    -- Waits between two attempts to learn the outcome of a request that the
    -- core did not answer.
    settleMs = { 500, 1000, 2000, 4000, 8000 },

    -- Time limits: asking the server again, the notice that it takes long,
    -- loading a model, loading the ground of a place, placing the character.
    limits = { hello = 2000, slow = 8000, model = 8000, ground = 6000, placed = 20000 },
    fadeMs = 500,
}
