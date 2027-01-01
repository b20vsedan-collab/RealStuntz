-- Rides the balance model on a simulated bike: gravity pulls the front down (and over, past 84), and
-- the rate asked for reaches the bike one tick later.
local T = require("vise_test")
local B = require("realstuntz_balance")

local ticks = 0
local function bike(fps, tune)
    local w = { s = B.new(), angle = 0, rate = 0, speed = 7, accel = 0, t = 0, dt = 1 / fps, tune = tune or B.DEFAULTS, pending = nil }
    function w.ride(seconds, c, stop)
        for _ = 1, math.ceil(seconds * fps) do
            local out = B.step(w.s, { angle = w.angle, rate = w.rate, speed = w.speed, accel = c.accel or 0, back = c.back or 0, steer = 0,
                gas = c.gas or 0, brake = c.brake or 0, grounded = not c.air, leaning = 0 }, w.tune, w.dt)
            if w.pending then w.rate = w.pending end
            w.pending = out and out.pitch
            w.rate -= 57.3 * 5 * math.sin(math.rad(84 - w.angle)) * w.dt
            w.angle = math.max(0, w.angle + w.rate * w.dt)
            if w.angle == 0 then w.rate = math.max(0, w.rate) end
            w.t += w.dt
            ticks += 1
            if ticks % 500 == 0 then vise.wait(0) end -- VISE stops a callback that works too long
            w.last = out
            if stop and stop(w) then return true end
        end
        return false
    end
    return w
end
local FULL = { back = 1, gas = 0.6 }

for _, fps in ipairs({ 30, 60, 120 }) do
    local at = " at " .. fps .. " fps"
    T.test("lifts to the top in about a second" .. at, function()
        local w = bike(fps)
        T.truthy(w.ride(1.6, FULL, function(x) return x.angle > 65 end))
        T.truthy(w.t > 0.6)
    end)
    T.test("a long steady hold never loops and stays still" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local lo, hi = 999, 0
        w.ride(30, FULL, function(x) lo, hi = math.min(lo, x.angle), math.max(hi, x.angle) return false end)
        T.truthy(lo > 72 and hi < 82, string.format("%.1f to %.1f", lo, hi))
        T.truthy(hi - lo < 2)
    end)
    T.test("full steady gas and mild speeding up hold too" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        T.equal(w.ride(10, { back = 1, gas = 1, accel = 2.7 }, function(x) return x.angle > 86 end), false)
    end)
    T.test("a burst with the stick back loops in about half a second" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local from = w.t
        T.truthy(w.ride(1.5, { back = 1, gas = 1, accel = 4.5 }, function(x) return x.s.phase == "thrown" end))
        T.truthy(w.t - from > 0.3)
    end)
    T.test("the same burst with half the stick does not" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        T.equal(w.ride(4, { back = 0.5, gas = 1, accel = 4.5 }, function(x) return x.angle > 86 end), false)
    end)
    T.test("no gas floats down in about four seconds" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local from = w.t
        w.ride(8, { back = 1 }, function(x) return x.angle < 8 end)
        T.near(w.t - from, 4, 0.8)
    end)
    T.test("letting go drops it in about a second and a half" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local from = w.t
        w.ride(5, {}, function(x) return x.angle < 3 end)
        T.truthy(w.t - from > 0.7 and w.t - from < 1.8, tostring(w.t - from))
        w.ride(0.5, {})
        T.equal(w.s.phase, "down")
    end)
    T.test("the brake ends the float" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local from = w.t
        w.ride(5, { back = 1, brake = 1 }, function(x) return x.angle < 5 end)
        T.truthy(w.t - from < 1.3, tostring(w.t - from))
    end)
    T.test("the brake can still save it just past the point" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        T.truthy(w.ride(2, { back = 1, gas = 1, accel = 4.5 }, function(x) return x.s.phase == "over" end))
        T.equal(w.ride(2, { back = 0, brake = 1 }, function(x) return x.s.phase == "thrown" end), false)
        T.truthy(w.angle < 40)
    end)
end

T.test("stands still: no lift", function()
    local w = bike(30)
    w.speed = 0.5
    w.ride(1, FULL)
    T.equal(w.s.phase, "down")
end)
T.test("gas alone or stick alone: no lift", function()
    local w = bike(30)
    w.ride(1, { gas = 1 })
    w.ride(1, { back = 1 })
    T.equal(w.s.phase, "down")
end)
T.test("half the stick is lower than all of it", function()
    local w = bike(30)
    w.ride(3, { back = 0.5, gas = 0.6 })
    T.truthy(w.angle > 30 and w.angle < 65, tostring(w.angle))
end)
T.test("at 70 mph the bike is the game's", function()
    local w = bike(30)
    w.speed = 70 / 2.23694
    w.ride(1, FULL)
    T.equal(w.last, nil)
end)
T.test("in the air it lets go", function()
    local w = bike(30)
    w.ride(2, FULL)
    w.ride(0.4, { back = 1, gas = 1, air = true })
    T.equal(w.s.phase, "down")
end)
