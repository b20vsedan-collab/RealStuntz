-- The whole script against a fake game: a bike that turns as SET_ENTITY_ANGULAR_VELOCITY tells it to.
local T = require("vise_test")
local OFFSET, TURN = "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "ENTITY::SET_ENTITY_ANGULAR_VELOCITY"
local BIKE, PED = 7, 1
local sim = { f = { 0, 1, 0 }, r = { 1, 0, 0 }, speed = 7, own = false }

local function rotate(a, w, t)
    local n = math.sqrt(w[1] ^ 2 + w[2] ^ 2 + w[3] ^ 2)
    if n < 1e-6 then return a end
    local k, c, s = { w[1] / n, w[2] / n, w[3] / n }, math.cos(n * t), math.sin(n * t)
    local d = (k[1] * a[1] + k[2] * a[2] + k[3] * a[3]) * (1 - c)
    return { a[1] * c + (k[2] * a[3] - k[3] * a[2]) * s + k[1] * d, a[2] * c + (k[3] * a[1] - k[1] * a[3]) * s + k[2] * d,
        a[3] * c + (k[1] * a[2] - k[2] * a[1]) * s + k[3] * d }
end
local function pose()
    local r, f = sim.r, sim.f
    T.fake_seq(OFFSET, "v3", { { 100, 200, 30 }, { 100 + r[1] * 10, 200 + r[2] * 10, 30 + r[3] * 10 }, { 100 + f[1] * 10, 200 + f[2] * 10, 30 + f[3] * 10 } })
    T.fake("ENTITY::GET_ENTITY_SPEED_VECTOR", "v3", 0, sim.speed, 0)
end
local function pitch() return math.deg(math.asin(math.clamp(sim.f[3], -1, 1))) end
local function begin(heading)
    T.reset()
    sim.f, sim.r, sim.speed = { -math.sin(heading), math.cos(heading), 0 }, { math.cos(heading), math.sin(heading), 0 }, 7
    T.fake("PLAYER::GET_PLAYER_PED", "h", PED)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", BIKE)
    T.fake("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h", PED)
    T.fake("ENTITY::GET_ENTITY_MODEL", "u64", 1234)
    T.fake("VEHICLE::IS_THIS_MODEL_A_BIKE", "b", true)
    pose()
    T.pad_axis("LY", 0)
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
        local calls = T.calls(TURN, "h,v3")
        if #calls > 0 and vise.exports.call("realstuntz.state").up then
            local w = calls[#calls][2]
            w = { w.x, w.y, w.z }
            if sim.own then
                local r, f = sim.r, sim.f
                local u = { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
                w = { w[1] * r[1] + w[2] * f[1] + w[3] * u[1], w[1] * r[2] + w[2] * f[2] + w[3] * u[2], w[1] * r[3] + w[2] * f[3] + w[3] * u[3] }
            end
            sim.f, sim.r = rotate(sim.f, w, tick * (answer or 1)), rotate(sim.r, w, tick * (answer or 1))
        end
        pose()
    end
end

T.test("rides up facing any way, and holds", function()
    for _, heading in ipairs({ 0, 1.57, 2.6, -2.2 }) do
        begin(heading)
        T.pad_axis("LY", -1) T.pad_axis("RT", 0.6)
        play(2.5)
        T.near(pitch(), 77, 8)
        T.truthy(vise.exports.call("realstuntz.state").up)
        T.pad_axis("LY", 0) T.pad_axis("RT", 0)
        play(0.3)
    end
end)

T.test("a bike that answers slowly is not taken for one with axes of its own", function()
    begin(1.57)
    T.pad_axis("LY", -1) T.pad_axis("RT", 0.6)
    play(4, 0.35)
    T.equal(T.log_count("the bike's own axes"), 0)
    T.near(pitch(), 77, 8)
end)

T.test("steers and leans to the stick", function()
    begin(0)
    T.pad_axis("LY", -1) T.pad_axis("RT", 0.6)
    play(2)
    T.pad_axis("LX", 1)
    play(1)
    T.truthy(sim.r[2] < -0.2, "right side turned " .. sim.r[2])    -- heading clockwise
    T.truthy(sim.r[3] < -0.05, "right side height " .. sim.r[3])   -- and lower on the right
end)

T.test("the weapon wheel is off with the front up, and the power softer", function()
    T.truthy(T.call_count("PAD::DISABLE_CONTROL_ACTION") > 0)
    local least = 0
    for _, c in ipairs(T.calls("VEHICLE::SET_VEHICLE_CHEAT_POWER_INCREASE", "h,f32")) do least = math.min(least, c[2]) end
    T.near(least, -0.35, 0.05)
end)

T.test("getting off gives the power back", function()
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 0)
    play(0.2)
    local calls = T.calls("VEHICLE::SET_VEHICLE_CHEAT_POWER_INCREASE", "h,f32")
    T.near(calls[#calls][2], 0)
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

T.test("first person: on with F4, level in a wheelie, gone off the bike", function()
    begin(0)
    T.fake("CAMERA::CREATE_CAMERA_WITH_PARAMS", "i32", 42)
    T.press("F4")
    T.pad_axis("LY", -1) T.pad_axis("RT", 0.6)
    play(2)
    local rot = T.calls("CAMERA::SET_CAM_ROT", "i32,v3")
    T.truthy(#rot > 0)
    T.near(math.deg(rot[#rot][2].x), -5, 2)
    T.near(rot[#rot][2].z, 0, 0.1)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 0)
    play(0.2)
    T.assert_called("CAMERA::DESTROY_CAM", 1)
end)
