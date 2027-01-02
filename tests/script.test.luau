-- The whole script against a fake game: a bike that turns as SET_ENTITY_ANGULAR_VELOCITY tells it to.
local T = require("vise_test")
local OFFSET, TURN = "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "ENTITY::SET_ENTITY_ANGULAR_VELOCITY"
local BIKE, PED = 7, 1
local sim = { f = { 0, 1, 0 }, r = { 1, 0, 0 }, speed = 7 }

local function rotate(a, w, t)
    local n = math.sqrt(w[1] ^ 2 + w[2] ^ 2 + w[3] ^ 2)
    if n < 1e-6 then return a end
    local k, c, s = { w[1] / n, w[2] / n, w[3] / n }, math.cos(n * t), math.sin(n * t)
    local d = (k[1] * a[1] + k[2] * a[2] + k[3] * a[3]) * (1 - c)
    return { a[1] * c + (k[2] * a[3] - k[3] * a[2]) * s + k[1] * d, a[2] * c + (k[3] * a[1] - k[1] * a[3]) * s + k[2] * d,
        a[3] * c + (k[1] * a[2] - k[2] * a[1]) * s + k[3] * d }
end
local clock = 1000
local function pose()
    T.fake("MISC::GET_GAME_TIMER", "i32", math.floor(clock))
    local r, f = sim.r, sim.f
    T.fake_seq(OFFSET, "v3", { { 100, 200, 30 }, { 100 + r[1] * 10, 200 + r[2] * 10, 30 + r[3] * 10 }, { 100 + f[1] * 10, 200 + f[2] * 10, 30 + f[3] * 10 } })
    T.fake("ENTITY::GET_ENTITY_SPEED_VECTOR", "v3", 0, sim.speed, 0)
end
local function pitch() return math.deg(math.asin(math.clamp(sim.f[3], -1, 1))) end
local function begin(heading, keys)
    T.reset()
    sim.f, sim.r, sim.speed = { -math.sin(heading), math.cos(heading), 0 }, { math.cos(heading), math.sin(heading), 0 }, 7
    T.fake("PLAYER::GET_PLAYER_PED", "h", PED)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", BIKE)
    T.fake("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h", PED)
    T.fake("ENTITY::GET_ENTITY_MODEL", "u64", 1234)
    T.fake("VEHICLE::IS_THIS_MODEL_A_BIKE", "b", true)
    pose()
    if not keys then T.pad_axis("LY", 0) end
    T.wait(100)
end
local tick = 0
vise.on_tick(function(dt) tick = dt end)
-- Plays on, and turns the bike every tick as it was last told while the mod has it. `answer` is how
-- much of what was asked the bike does.
local function play(seconds, answer)
    while seconds > 0 do
        vise.wait(0)
        seconds -= tick
        clock += tick * 1000
        local calls = T.calls(TURN, "h,v3")
        if #calls > 0 and vise.exports.call("realstuntz.state").up then
            local w = calls[#calls][2]
            w = { w.x, w.y, w.z }
            sim.f, sim.r = rotate(sim.f, w, tick * (answer or 1)), rotate(sim.r, w, tick * (answer or 1))
        end
        pose()
    end
end

-- The engine alone lifts it on all of the gas only; after that this much.
local function lift(gas)
    T.pad_axis("LY", -1) T.pad_axis("RT", 1)
    for _ = 1, 60 do play(0.05) if pitch() > 48 then break end end
    T.pad_axis("RT", gas)
end
T.test("rides up facing any way, and holds", function()
    for _, heading in ipairs({ 0, 1.57, 2.6, -2.2 }) do
        begin(heading)
        lift(0.25) -- light gas: more goes over
        play(2.5)
        T.near(pitch(), 62, 9)
        T.truthy(vise.exports.call("realstuntz.state").up)
        T.pad_axis("LY", 0) T.pad_axis("RT", 0)
        play(0.3)
    end
end)

T.test("steers and leans to the stick", function()
    begin(0)
    lift(0.25)
    play(1)
    T.pad_axis("LX", 1)
    play(1)
    T.truthy(sim.r[2] < -0.2, "right side turned " .. sim.r[2])    -- heading clockwise
    T.truthy(sim.r[3] < -0.05, "right side height " .. sim.r[3])   -- and lower on the right
end)

T.test("the weapon wheel is off with the front up", function()
    T.truthy(T.call_count("PAD::DISABLE_CONTROL_ACTION") > 0)
end)

T.test("getting off ends it", function()
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 0)
    play(0.2)
    T.equal(vise.exports.call("realstuntz.state").up, false)
end)

T.test("cars are left alone", function()
    begin(0)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 9)
    T.fake("VEHICLE::IS_THIS_MODEL_A_BIKE", "b", false)
    T.pad_axis("LY", -1) T.pad_axis("RT", 1)
    play(1)
    T.equal(T.call_count(TURN), 0)
end)

T.test("on foot, and riding with both wheels down, costs next to nothing", function()
    begin(0)
    T.wait(500)
    T.equal(T.call_count(OFFSET), 0)
    T.truthy(T.call_count("PED::GET_VEHICLE_PED_IS_USING") <= 4, tostring(T.call_count("PED::GET_VEHICLE_PED_IS_USING")))
end)

T.test("a lift keeps the speed it came with, a wall does not", function()
    begin(0)
    T.pad_axis("LY", -1) T.pad_axis("RT", 1)
    play(0.2)
    sim.speed = 6.8
    play(0.1)
    local v = T.calls("ENTITY::SET_ENTITY_VELOCITY", "h,v3")
    T.truthy(#v > 0)
    T.truthy(v[#v][2].y > 6.95 and v[#v][2].y < 7.5, tostring(v[#v][2].y)) -- (and a little more: it is on the gas)
    sim.speed = 1
    play(0.1)
    local n = T.call_count("ENTITY::SET_ENTITY_VELOCITY")
    play(0.3)
    T.equal(T.call_count("ENTITY::SET_ENTITY_VELOCITY"), n)
end)

T.test("the ride is written down once it is over", function()
    T.pad_axis("LY", 0) T.pad_axis("RT", 0) T.pad_axis("LT", 1)
    play(2)
    T.wait(1000)
    T.truthy(T.log_count("RS start") > 0)
    T.truthy(T.log_count("ms a frame") > 0)
end)

-- All the gas loops, and a key is all or nothing: so held it builds up, and tapping it has to hold a wheelie.
T.test("on the keyboard tapping W holds it up, holding W takes it over", function()
    begin(0, true)
    T.hold("CTRL") T.hold("W")
    for _ = 1, 60 do play(0.05) if pitch() > 46 then break end end
    T.truthy(pitch() > 20, "no lift: " .. pitch())
    for _ = 1, 12 do
        T.release("W") play(0.15)
        T.hold("W") play(0.15)
    end
    T.truthy(vise.exports.call("realstuntz.state").up and pitch() > 55 and pitch() < 88, "tapping: " .. pitch())
    play(2.5)
    T.release("W") T.release("CTRL")
    T.truthy(T.log_count("looped") > 0 or not vise.exports.call("realstuntz.state").up, "holding: " .. pitch())
end)

T.test("the pad shakes near the loop and not below it, harder the closer", function()
    local SHAKE = "PAD::SET_CONTROL_SHAKE"
    begin(0)
    lift(0.15)
    play(2)
    T.equal(T.call_count(SHAKE), 0)
    T.pad_axis("RT", 1)
    play(1.5)
    local calls = T.calls(SHAKE, "i32,i32,i32")
    T.truthy(#calls >= 2, "shakes: " .. #calls)
    T.truthy(calls[#calls][3] > calls[1][3] and calls[#calls][3] <= 255, tostring(calls[1][3]) .. " to " .. tostring(calls[#calls][3]))
    T.pad_axis("LY", 0) T.pad_axis("RT", 0)
    play(0.5)
end)
T.test("where the plugin reaches the pad it is told how hard, and that it is over, and the game's native is left alone", function()
    local told = {}
    local off = vise.events.on("realstuntz.rumble", function(v) table.insert(told, v) end)
    begin(0)
    vise.events.emit("realstuntz.rumble.here", 1)
    T.pad_axis("LY", -1) T.pad_axis("RT", 1)
    play(4)
    T.equal(T.call_count("PAD::SET_CONTROL_SHAKE"), 0)
    T.truthy(#told >= 3 and told[2] >= 25 and told[2] < 80 and told[1] == 0 and math.max(table.unpack(told)) == 100 and told[#told] == 0, table.concat(told, " "))
    vise.events.emit("realstuntz.rumble.here", 0)
    T.pad_axis("LY", 0) T.pad_axis("RT", 0)
    play(0.5)
end)

T.test("the game cannot throw the rider off in the balance, and can again after it", function()
    local OFF = "PED::SET_PED_CAN_BE_KNOCKED_OFF_VEHICLE"
    begin(0)
    T.pad_axis("LY", -1) T.pad_axis("RT", 1)
    play(0.5)
    T.equal(T.call_count(OFF), 0)
    lift(0.3)
    play(1)
    T.truthy(pitch() > 60, tostring(pitch()))
    T.equal(T.calls(OFF, "h,i32")[1][2], 1)
    T.pad_axis("RT", 0) T.pad_axis("LT", 1)
    play(1.5)
    local calls = T.calls(OFF, "h,i32")
    T.equal(calls[#calls][2], 0)
    T.pad_axis("LY", 0) T.pad_axis("LT", 0)
    play(0.3)
end)

local DISABLE, WHEEL, AIM, GAS = "PAD::DISABLE_CONTROL_ACTION", vise.joaat("INPUT_OPEN_WHEEL_MENU"), vise.joaat("INPUT_VEH_AIM"), vise.joaat("INPUT_VEH_ACCELERATE")
local function off(action)
    local n = 0
    for _, c in ipairs(T.calls(DISABLE, "i32,u32,b")) do if c[2] == action then n += 1 end end
    return n
end
T.test("the clutch: revs with the front down, its button's own job off, and let go the front pops up", function()
    begin(0)
    T.pad_hold("LB")
    play(0.3)
    T.truthy(off(WHEEL) > 5 and off(AIM) > 5, "L1 is ours before any gas too")
    T.clear_events()
    T.pad_axis("RT", 1)
    play(0.8)
    T.truthy(off(WHEEL) > 5, tostring(off(WHEEL)))
    T.truthy(off(GAS) > 5, "no plugin here, so the game gets no gas")
    T.truthy(pitch() < 3 and not vise.exports.call("realstuntz.state").up, "still down: " .. pitch())
    local told = T.events("realstuntz.clutch")
    T.truthy(#told >= 5 and told[1].payload == 1, "told the plugin " .. #told)
    T.pad_axis("RT", 0)
    T.pad_release("LB")
    play(0.4)
    T.truthy(vise.exports.call("realstuntz.state").up and pitch() > 25, "popped to " .. pitch())
    told = T.events("realstuntz.clutch")
    T.equal(told[#told].payload, 0)
    T.truthy(T.log_count("clutch let go at") > 0)
    T.pad_axis("LT", 1) play(1.5) T.pad_axis("LT", 0)
end)

T.test("the plugin is asked until it answers", function()
    begin(0)
    play(1.2)
    local asked = #T.events("realstuntz.clutch.hello")
    T.truthy(asked >= 3, tostring(asked))
    vise.events.emit("realstuntz.clutch.here")
    T.clear_events()
    play(1)
    T.equal(#T.events("realstuntz.clutch.hello"), 0)
end)

T.test("with the plugin there the game keeps its gas, so that the engine revs", function()
    begin(0)
    vise.events.emit("realstuntz.clutch.here")
    T.pad_hold("LB") T.pad_axis("RT", 1)
    play(0.5)
    T.equal(off(GAS), 0)
    T.pad_axis("RT", 0) play(1.5) T.pad_release("LB") play(0.5) -- revs gone again: nothing
    T.truthy(pitch() < 3, tostring(pitch()))
end)

T.test("getting off with the clutch in lets it go", function()
    begin(0)
    T.pad_hold("LB") T.pad_axis("RT", 1)
    play(0.5)
    T.clear_events()
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 0)
    play(0.5)
    local told = T.events("realstuntz.clutch")
    T.truthy(#told >= 1 and told[#told].payload == 0, "told " .. #told)
    T.pad_release("LB") T.pad_axis("RT", 0)
    play(0.2)
    T.equal(vise.exports.call("realstuntz.state").up, false)
end)

T.test("riding along on the gas does nothing to the bike, and Easy Mode has no clutch", function()
    begin(0)
    T.pad_axis("RT", 1)
    play(1)
    T.equal(T.call_count(TURN), 0)
    T.equal(T.call_count(OFFSET), 0)
    vise.exports.call("realstuntz.set_easy", true)
    begin(0)
    T.pad_hold("LB") T.pad_axis("RT", 1)
    play(0.6)
    T.equal(off(WHEEL), 0)
    T.pad_release("LB") play(0.4)
    T.equal(T.call_count(TURN), 0)
    T.pad_axis("RT", 0)
    vise.exports.call("realstuntz.set_easy", false)
    play(0.2)
end)

T.test("L1 is the clutch's on a motorcycle only: in a car and on foot the gun and the weapon wheel work", function()
    begin(0)
    play(0.6)
    T.truthy(off(WHEEL) > 5 and off(AIM) > 5, "sitting still on the bike")
    for _, c in ipairs({ { "car", 9 }, { "on foot", 0 } }) do
        begin(0)
        T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", c[2])
        T.fake("VEHICLE::IS_THIS_MODEL_A_BIKE", "b", false)
        play(0.5) -- a quarter of a second until it is noticed
        local wheel, aim, all = off(WHEEL), off(AIM), T.call_count(DISABLE)
        T.clear_events()
        T.pad_hold("LB") T.pad_axis("RT", 1)
        play(1)
        T.pad_release("LB") T.pad_axis("RT", 0)
        play(0.3)
        T.equal(off(WHEEL), wheel) T.equal(off(AIM), aim) T.equal(T.call_count(DISABLE), all)
        T.equal(#T.events("realstuntz.clutch"), 0)
        T.equal(T.call_count(TURN), 0)
    end
end)

T.test("Easy Mode rides like Twelve O'Clock: full gas never loops, no gas floats, hands off drops", function()
    vise.exports.call("realstuntz.set_easy", true)
    begin(0)
    T.pad_axis("LY", -1) T.pad_axis("RT", 1)
    play(6)
    T.truthy(vise.exports.call("realstuntz.state").easy)
    T.near(pitch(), 79, 4)
    T.pad_axis("RT", 0)
    play(1)
    T.truthy(pitch() > 50, "floats: " .. pitch())
    T.pad_axis("LY", 0)
    play(1.5)
    T.truthy(pitch() < 30, "dropped: " .. pitch())
    T.equal(T.call_count("PED::SET_PED_CAN_BE_KNOCKED_OFF_VEHICLE"), 0)
    T.equal(T.call_count("PAD::SET_CONTROL_SHAKE"), 0)
    vise.exports.call("realstuntz.set_easy", false)
    play(0.3)
end)
