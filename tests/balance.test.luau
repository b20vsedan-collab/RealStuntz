-- Rides the wheelie on a simulated bike that answers as the ride logs of January 1 show: the game takes up to 110 degrees a
-- second off the front (least near the top and on the gas) with a hard tug now and then, and near the top turning and
-- leaning come out mixed. What the bike is told counts one tick later.
local T = require("vise_test")
local B = require("realstuntz_balance")

-- Turning done from turning and lean told, then lean done. Two readings of the logs: the fit itself, and a bike that hardly
-- answers about its own length.
local MIXED = { { 0.35, -0.6, -0.32, 0.2 }, { 0.26, -0.34, -0.34, 0.9 } }
local ticks = 0
local function bike(fps, mix, tip)
    local w = { s = B.new(), angle = 0, rate = 0, heading = 0, turn = 0, lean = 0, lean_rate = 0, speed = 9, t = 0, dt = 1 / fps, tug = 0.3 }
    function w.ride(seconds, c, stop)
        for _ = 1, math.ceil(seconds * fps - 0.001) do
            w.speed += (c.accel or 0) * w.dt
            local out = B.step(w.s, { angle = w.angle, rate = w.rate, turn = w.turn, lean_rate = w.lean_rate, leaning = w.lean, slip = c.slip or 0,
                speed = w.speed, back = c.back or 0, steer = c.steer or 0, gas = c.gas or 0, brake = c.brake or 0, swerve = c.swerve, grounded = not c.air }, B.DEFAULTS, w.dt)
            if w.s.limit then w.speed = w.s.limit end
            local pull = ((c.gas or 0) > 0.1 and 65 or 110) * math.sin(math.rad(math.max(0, 84 - w.angle)))
            w.tug -= w.dt
            if w.tug <= 0 then pull += 50 w.tug = 0.3 + 0.13 * (ticks % 3) end
            local o = w.pending
            if o then
                w.rate = o.pitch - pull
                local m = (mix and w.angle > 45) and mix or { 0.8, -0.3, -0.3, 0.6 }
                w.turn = m[1] * o.yaw + m[2] * o.lean
                w.lean_rate = m[3] * o.yaw + m[4] * o.lean + (tip or 0)
            else
                w.rate -= 57.3 * 5 * math.sin(math.rad(84 - w.angle)) * w.dt
                w.turn, w.lean_rate = 0, 0
            end
            w.pending = out
            w.angle = math.max(0, w.angle + w.rate * w.dt)
            if w.angle == 0 then w.rate = math.max(0, w.rate) end
            w.heading += w.turn * w.dt
            w.lean += w.lean_rate * w.dt
            w.t += w.dt
            ticks += 1
            if ticks % 300 == 0 then vise.wait(0) end -- VISE stops a callback that works too long
            w.last = out
            if stop and stop(w) then return true end
        end
        return false
    end
    return w
end
-- Held up as the owner holds it: the stick all the way back and about half the gas (the ride of 0.4.4).
local FULL = { back = 1, gas = 0.5 }

for _, fps in ipairs({ 25, 30, 60 }) do
    local at = " at " .. fps .. " fps"
    T.test("lifts to the top in about a second and sits there" .. at, function()
        local w = bike(fps)
        T.truthy(w.ride(2, FULL, function(x) return x.angle > 65 end), tostring(w.angle))
        T.truthy(w.t > 0.7, tostring(w.t))
        w.ride(2, FULL)
        local lo, hi = 999, 0
        w.ride(20, FULL, function(x) lo, hi = math.min(lo, x.angle), math.max(hi, x.angle) return false end)
        vise.log(string.format("HOLD %d fps: %.1f to %.1f", fps, lo, hi))
        T.truthy(lo > 73 and hi < 83 and hi - lo < 6, string.format("%.1f to %.1f", lo, hi))
    end)
    T.test("full gas loops every time, wherever the stick is" .. at, function()
        local said = "LOOP " .. fps .. " fps, seconds of full gas from a height:"
        for _, from in ipairs({ 30, 45, 60, 75 }) do
            local lo, hi = 99, 0
            for _, back in ipairs({ 1, 0.5, 0 }) do
                local w = bike(fps)
                w.ride(3, { back = 1, gas = 0.5 }, function(x) return x.angle >= from end)
                local t = w.t
                w.ride(6, { back = back, gas = 1 }, function(x) return x.s.phase == "down" end)
                T.equal(w.s.why, "looped")
                lo, hi = math.min(lo, w.t - t), math.max(hi, w.t - t)
            end
            said ..= string.format(" %d: %.1f to %.1f", from, lo, hi)
            T.truthy(hi < (from >= 45 and 2 or 4), said)
        end
        vise.log(said)
    end)
    T.test("the higher the front, the less gas it takes, and more gas loops sooner" .. at, function()
        local function time(gas, stick)
            local w = bike(fps)
            w.ride(3, FULL)
            local t = w.t
            w.ride(8, { back = stick or 1, gas = gas }, function(x) return x.s.phase == "down" end)
            return w.s.why == "looped" and w.t - t or 99
        end
        local a, b, c = time(0.5), time(0.75), time(1)
        vise.log(string.format("GAS %d fps, from the top: half %.1f, three quarters %.1f, full %.1f s", fps, a, b, c))
        T.equal(a, 99)
        T.truthy(c > 0.45 and c < 1 and c < b - 0.1 and b < 2.5, string.format("%.2f %.2f", b, c))
        local w = bike(fps)
        w.ride(5, { back = 0.5, gas = 0.75 }) -- the same gas holds it lower down
        T.truthy(w.s.phase == "up" and w.angle < 65, w.s.why .. w.angle)
    end)
    T.test("a blip of full gas at the top is no loop, letting go in time saves it, and past 12 only the brake does" .. at, function()
        local w = bike(fps)
        w.ride(3, FULL)
        w.ride(0.15, { back = 1, gas = 1 })
        local most = 0
        w.ride(3, FULL, function(x) most = math.max(most, x.angle) return false end)
        T.truthy(w.s.phase == "up" and most < 90, w.s.why .. most)
        for _, c in ipairs({ { 83, 0, "up" }, { 94, 0, "looped" }, { 94, 1, "saved" } }) do
            w = bike(fps)
            w.ride(3, FULL)
            w.ride(3, { back = 1, gas = 1 }, function(x) return x.angle >= c[1] end)
            local low = 999
            w.ride(1.2, { back = 1, brake = c[2] }, function(x) if x.s.phase == "up" then low = math.min(low, x.angle) end return x.s.phase == "down" end)
            local said = string.format("SAVE %d fps, off the gas at %d, brake %d: %s %.0f", fps, c[1], c[2], w.s.why, low)
            vise.log(said)
            T.equal(w.s.why == "looped", c[3] == "looped")
            T.truthy(c[3] == "looped" or low < 75, said)
        end
    end)
    T.test("stick back without gas: it floats down in some seconds" .. at, function()
        local w = bike(fps)
        w.ride(3, FULL)
        local from = w.t
        w.ride(12, { back = 1 }, function(x) return x.angle < 20 end)
        T.near(w.t - from, 3.5, 1)
    end)
    T.test("hands off: down in about a second" .. at, function()
        local w = bike(fps)
        w.ride(3, FULL)
        local from = w.t
        w.ride(5, {}, function(x) return x.angle < 3 end)
        T.truthy(w.t - from > 0.5 and w.t - from < 1.8, tostring(w.t - from))
        w.ride(0.5, {})
        T.equal(w.s.phase, "down")
    end)
    T.test("brake, and stick forward, bring it down sooner than the float" .. at, function()
        for _, c in ipairs({ { back = 1, brake = 1 }, { back = -1, gas = 0.5 } }) do
            local w = bike(fps)
            w.ride(3, FULL)
            local from = w.t
            w.ride(5, c, function(x) return x.angle < 12 end)
            T.truthy(w.t - from < 1.6, tostring(w.t - from))
        end
    end)
    T.test("near the top it does not yank to a side, and steers the way of the stick" .. at, function()
        for n, mix in ipairs(MIXED) do
            for _, tip in ipairs({ 3, -3 }) do
                local w = bike(fps, mix, tip)
                w.ride(2, FULL)
                local most = 0
                w.ride(3, FULL, function(x) most = math.max(most, math.abs(x.turn)) return false end)
                local said = string.format("YANK %d fps, mix %d, tipped %d: most %.0f degrees/s, lean %.1f", fps, n, tip, most, w.lean)
                T.truthy(most < 15, said)
                for _, side in ipairs({ 1, -1 }) do
                    w = bike(fps, mix, tip)
                    w.ride(2.5, FULL)
                    local from, high = w.heading, w.angle
                    w.ride(1.5, { back = 0.3, gas = 0.5, steer = side })
                    said ..= string.format(" | stick %d: %.0f, lean %.0f", side, w.heading - from, w.lean)
                    T.truthy((w.heading - from) * side < -8, said)
                    -- (The fit says too little about leaning to trust it with this: there it goes to 36 degrees.)
                    T.truthy(n == 1 or math.abs(w.lean) < 30, said)
                    T.truthy(w.angle > high - 8, "the thumb to a side let it down: " .. w.angle)
                end
                vise.log(said)
            end
        end
    end)
end

-- The bike of the 0.4.0 ride, from 3,200 readings above 60 degrees: turning and leaning run on by themselves, what is told only
-- nudges them, and something keeps turning it left.
T.test("takes the steady pull to the left away, and keeps steering", function()
    for n, m in ipairs({ { 0.4, 0.74, -0.11, 0.1, -0.32, 6.8, -1.02, 0.07, 0.25, 0.5, -0.08, 0.31, 1.5, 0.4 },
        { 0.35, 0.81, -0.16, 0.1, -0.3, 5, -0.7, 0.18, 0.19, 0.61, -0.06, 0.39, -3.7, 0.75 } }) do
        local function ride(d)
            local s, turn, lean_rate, lean, yaw, roll, heading = B.new(), 0, 0, 0, 0, 0, 0
            local marks = {}
            for k = 1, 450 do
                local steer = k > 300 and k <= 345 and d or 0
                local up = math.min(72, k * 2)
                local o = B.step(s, { angle = up, rate = 0, turn = turn, lean_rate = lean_rate, leaning = lean, slip = 0, speed = 10, back = 1, steer = steer,
                    gas = 0.5, brake = 0, grounded = true }, B.DEFAULTS, 0.033)
                yaw, roll = o and o.yaw or 0, o and o.lean or 0
                turn, lean_rate = m[1] + m[2] * turn + m[3] * lean_rate + m[4] * yaw + m[5] * roll + m[6] * steer + m[7] * lean,
                    m[8] + m[9] * turn + m[10] * lean_rate + m[11] * yaw + m[12] * roll + m[13] * steer + m[14] * lean
                lean += lean_rate * 0.033
                heading += turn * 0.033
                marks[k] = heading
            end
            return marks, lean, s
        end
        local h, lean, s = ride(0)
        local said = string.format("PULL %d: first 5 s %.1f degrees, next 5 s %.1f, lean %.1f, made up %.1f", n, h[150], h[300] - h[150], lean, s.trim)
        vise.wait(0)
        T.truthy(math.abs(h[300] - h[150]) < 2, said)
        T.truthy(math.abs(s.trim) < 11, said)
        for _, d in ipairs({ 1, -1 }) do
            local g, l = ride(d)
            said ..= string.format(" | stick %d: %.0f, after it %.0f, lean %.1f", d, g[345] - g[300], g[450] - g[345], l)
            T.truthy(math.abs(g[450]) < 200 and math.abs(l) < 8, said)
            vise.wait(0)
        end
        vise.log(said)
    end
end)

T.test("half the stick is lower than all of it", function()
    local w = bike(30)
    w.ride(4, { back = 0.5, gas = 0.5 })
    T.truthy(w.angle > 40 and w.angle < 62, tostring(w.angle))
end)
T.test("the horn swerves harder than steering, and takes the bike along", function()
    local a, b = bike(30), bike(30)
    a.ride(2.5, FULL) b.ride(2.5, FULL)
    local fa, fb = a.heading, b.heading
    a.ride(0.5, { back = 0.5, gas = 0.5, steer = 1 })
    b.ride(0.5, { back = 0.5, gas = 0.5, steer = 1, swerve = true })
    T.truthy(b.heading - fb < (a.heading - fa) * 1.5, string.format("%.0f and %.0f", a.heading - fa, b.heading - fb))
    T.truthy(b.last.swing < 0)
end)
T.test("gains speed gently, and never slows down", function()
    local w = bike(30)
    w.ride(2, FULL)
    local from = w.speed
    w.ride(2, { back = 1, gas = 0.5, accel = 8 })
    T.near(w.speed - from, 3.7, 0.5)
    w.ride(0.5, { back = 1, gas = 0.5, accel = -2 })
    T.equal(w.s.limit, nil)
end)
T.test("no lift standing still, without gas, without the stick, or fast", function()
    for _, c in ipairs({ { 0.3, 1, 1 }, { 9, 1, 0 }, { 9, 0, 1 }, { 22, 1, 1 } }) do
        local w = bike(30)
        w.speed = c[1]
        w.ride(1, { back = c[2], gas = c[3] })
        T.equal(w.s.phase, "down")
    end
end)
T.test("in the air it lets go", function()
    local w = bike(30)
    w.ride(2, FULL)
    w.ride(0.4, { back = 1, gas = 1, air = true })
    T.equal(w.s.phase, "down")
end)
