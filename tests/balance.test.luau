-- Rides the balance model on a simulated bike that fights back the way the ride log of January 1 shows: the game takes up
-- to 80 degrees a second off what it is told (less on the gas and near the top), turns the bike to the left, and what it
-- is told counts one tick later.
local T = require("vise_test")
local B = require("realstuntz_balance")

local ticks = 0
-- rough: as in the log of 0.2. Now and then one tick loses 50 degrees a second more, and it pulls less while speeding up.
-- top: turning and leaning mixed near the top, as fitted to the logs of 0.2 and 0.3.0: what is told as lean comes out as
-- turning the other way. `top` is how hard something tips it to the right, degrees a second.
-- Two ways of reading those logs: the fit itself, and a bike that hardly answers about its own length.
local MIXED = { { 0.35, -0.6, -0.32, 0.2 }, { 0.26, -0.34, -0.34, 0.9 } }
local function bike(fps, light, rough, top, mix)
    local w = { s = B.new(), angle = 0, rate = 0, heading = 170, yaw = 0, lean = 0, lean_rate = 0, speed = 9, t = 0, dt = 1 / fps, pending = nil }
    function w.ride(seconds, c, stop)
        for _ = 1, math.ceil(seconds * fps) do
            local out = B.step(w.s, { angle = w.angle, rate = w.rate, yaw = w.yaw, lean_rate = w.lean_rate, leaning = w.lean,
                speed = w.speed, accel = c.accel or 0, back = c.back or 0, steer = c.steer or 0,
                gas = c.gas or 0, brake = c.brake or 0, grounded = not c.air, light = light }, B.DEFAULTS, w.dt)
            local pull = ((c.gas or 0) > 0.1 and 65 or 115) * math.sin(math.rad(78 - w.angle))
            if rough then
                pull = 62 - 7 * (c.accel or 0)
                w.tug = (w.tug or 0.3) - w.dt
                if w.tug <= 0 then pull += 55 w.tug = 0.3 + 0.13 * (ticks % 3) end
            end
            if w.pending then
                w.rate, w.yaw, w.lean_rate = w.pending.pitch - pull, w.pending.yaw + (top and 0 or 15), w.pending.lean - (top and 0 or 10) -- (with `top`: it gets there upright, as in the logs)
                if top and w.angle > 45 then
                    w.yaw = mix[1] * w.pending.yaw + mix[2] * w.pending.lean
                    w.lean_rate = mix[3] * w.pending.yaw + mix[4] * w.pending.lean + top
                end
            else
                w.rate -= 57.3 * 5 * math.sin(math.rad(84 - w.angle)) * w.dt
                w.yaw, w.lean_rate = 0, 0
            end
            w.pending = out and { pitch = out.pitch, yaw = out.yaw, lean = out.lean }
            w.angle = math.max(0, w.angle + w.rate * w.dt)
            w.heading += w.yaw * w.dt
            w.lean += w.lean_rate * w.dt
            if w.angle == 0 then w.rate = math.max(0, w.rate) end
            w.t += w.dt
            ticks += 1
            if ticks % 400 == 0 then vise.wait(0) end -- VISE stops a callback that works too long
            w.last = out
            if stop and stop(w) then return true end
        end
        return false
    end
    return w
end
local FULL = { back = 1, gas = 0.6 }

for _, fps in ipairs({ 25, 30, 60, 120 }) do
    local at = " at " .. fps .. " fps"
    T.test("lifts to the top in about a second" .. at, function()
        local w = bike(fps)
        T.truthy(w.ride(1.6, FULL, function(x) return x.angle > 58 end))
        T.truthy(w.t > 0.5)
    end)
    T.test("a long steady hold never loops and stays still" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local lo, hi = 999, 0
        w.ride(30, FULL, function(x) lo, hi = math.min(lo, x.angle), math.max(hi, x.angle) return false end)
        T.truthy(lo > 62 and hi < 72, string.format("%.1f to %.1f", lo, hi))
        T.truthy(hi - lo < 2)
    end)
    T.test("the game's tugs do not make it bob" .. at, function()
        local w = bike(fps, false, true)
        w.ride(2, { back = 1, gas = 0.6, accel = 3 })
        local lo, hi, turns, before = 999, 0, 0, 0
        for round = 1, 8 do
            w.ride(1, round % 2 == 0 and { back = 1, gas = 0.6, accel = 3 } or { back = 1 }, function(x)
                lo, hi = math.min(lo, x.angle), math.max(hi, x.angle)
                turns += math.max(0, x.rate - before) -- how much it is thrown back up
                before = x.rate
                return false
            end)
        end
        vise.log(string.format("BOB %d fps: %.1f to %.1f, thrown %.0f", fps, lo, hi, turns))
        T.truthy(hi - lo < 6.5, string.format("%.1f to %.1f", lo, hi))
    end)
    T.test("near the top it does not yank to a side, and steers the way of the stick" .. at, function()
        for n, mix in ipairs(MIXED) do
            for _, tip in ipairs({ 3, -3 }) do
                local w = bike(fps, false, false, tip, mix)
                w.ride(1, FULL)
                local most = 0
                w.ride(3, FULL, function(x) most = math.max(most, math.abs(x.yaw)) return false end)
                local said = string.format("YANK %d fps, mix %d, tipped %d: most %.0f degrees/s, lean %.1f", fps, n, tip, most, w.lean)
                T.truthy(most < 12, said)
                for _, side in ipairs({ 1, -1 }) do
                    w = bike(fps, false, false, tip, mix)
                    w.ride(2, FULL)
                    local from = w.heading
                    w.ride(1, { back = 1, gas = 0.6, steer = side })
                    said ..= string.format(" | stick %d: %.0f, lean %.0f", side, w.heading - from, w.lean)
                    T.truthy((w.heading - from) * side < -10, said)
                    T.truthy(math.abs(w.lean) < 35, said)
                end
                vise.log(said)
            end
        end
    end)
    T.test("full steady gas and mild speeding up hold too" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        T.equal(w.ride(10, { back = 1, gas = 1, accel = 3.9 }, function(x) return x.angle > 79 end), false)
    end)
    T.test("a burst with the stick back loops in about half a second" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local from = w.t
        T.truthy(w.ride(1.5, { back = 1, gas = 1, accel = 7.5 }, function(x) return x.s.phase == "thrown" end))
        T.truthy(w.t - from > 0.3)
    end)
    T.test("the same burst with half the stick does not" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        T.equal(w.ride(4, { back = 0.5, gas = 1, accel = 7.5 }, function(x) return x.angle > 79 end), false)
    end)
    T.test("no gas: it sits at the balance point while it rolls out" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local lo, hi = 999, 0
        w.ride(0.5, { back = 1 })
        w.ride(10, { back = 1, accel = -1 }, function(x) lo, hi = math.min(lo, x.angle), math.max(hi, x.angle) return false end)
        T.truthy(lo > 58 and hi < 70, string.format("%.1f to %.1f", lo, hi))
    end)
    T.test("nearly stopped, it floats down in about four seconds" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        w.speed = 1
        local from = w.t
        w.ride(8, { back = 1 }, function(x) return x.angle < 8 end)
        T.near(w.t - from, 4, 1) -- (this bike pulls harder near standstill than the log's 5 to 20)
    end)
    T.test("a dirt bike does not sit there without gas, but bouncing the gas holds it" .. at, function()
        local w = bike(fps, true)
        w.ride(2, FULL)
        w.ride(1.5, { back = 1 })
        T.truthy(w.angle < 52, tostring(w.angle))
        w.ride(1, FULL)
        for _ = 1, 10 do w.ride(0.3, { back = 1 }) w.ride(0.3, FULL) end
        T.truthy(w.angle > 55 and w.angle < 75, tostring(w.angle))
    end)
    T.test("the bike stays upright, and leans into a turn" .. at, function()
        local w = bike(fps)
        w.ride(8, FULL)
        T.near(w.lean, 0, 2)
        local from = w.heading
        w.ride(1, { back = 1, gas = 0.6, steer = 1 })
        T.truthy(w.heading < from - 10, tostring(w.heading - from))
        T.truthy(w.lean > 7, tostring(w.lean))
    end)
    T.test("letting go drops it in about a second and a half" .. at, function()
        local w = bike(fps)
        w.ride(2, FULL)
        local from = w.t
        w.ride(5, {}, function(x) return x.angle < 3 end)
        T.truthy(w.t - from > 0.25 and w.t - from < 1.8, tostring(w.t - from))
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
        T.truthy(w.ride(2, { back = 1, gas = 1, accel = 7.5 }, function(x) return x.s.phase == "over" end))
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
    T.truthy(w.angle > 30 and w.angle < 58, tostring(w.angle))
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
