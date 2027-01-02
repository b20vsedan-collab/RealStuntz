-- Rides the wheelie on a simulated bike that answers as the ride logs of January 1 show: the game takes up to 110 degrees a
-- second off the front (least near the top and on the gas) with a hard tug now and then, and near the top turning and
-- leaning come out mixed. What the bike is told counts one tick later.
local T = require("vise_test")
local B = require("realstuntz_balance")

-- Turning done from turning and lean told, then lean done. Two readings of the logs: the fit itself, and a bike that hardly
-- answers about its own length.
local MIXED = { { 0.35, -0.6, -0.32, 0.2 }, { 0.26, -0.34, -0.34, 0.9 } }
local ticks = 0
local steps = 0
local function bike(fps, mix, tip)
    local w = { s = B.new(), angle = 0, rate = 0, heading = 0, turn = 0, lean = 0, lean_rate = 0, speed = 9, t = 0, dt = 1 / fps, tug = 0.3, tugs = 0 }
    function w.ride(seconds, c, stop)
        for _ = 1, math.ceil(seconds * fps - 0.001) do
            steps += 1
            if steps % 15 == 0 then vise.wait(0) end -- (the work of one tick is counted)
            if c.feather then c.gas = math.clamp(0.16 + 0.05 * (c.feather - w.angle) - 0.008 * w.rate, 0, 0.7) end
            -- (The way up takes all of the gas since 0.12.0. Where a test is about what comes after, that part is done for it.)
            local asked = c.gas or 0
            if not c.exact and not w.s.risen and (c.back or 0) > 0.9 and asked > 0 and w.angle < 46 then c.gas = 1 end
            -- (The ride log of 0.6.1: the game's engine, and 2 to 3 m/s per second lost without gas or with little.)
            local own = c.engine and 9 * (c.gas or 0) - 2.5 - 8 * (c.brake or 0) or 0
            w.speed = w.fixed or math.max(0, w.speed + (c.accel or own) * w.dt)
            local out = B.step(w.s, { angle = w.angle, rate = w.rate, turn = w.turn, lean_rate = w.lean_rate, leaning = w.lean, slip = c.slip or 0,
                speed = w.speed, back = c.back or 0, steer = c.steer or 0, gas = c.gas or 0, brake = c.brake or 0, swerve = c.swerve, grounded = not c.air, clutch = c.clutch, revving = c.revving, pop = c.pop }, B.DEFAULTS, w.dt)
            c.pop = nil -- (on one tick only)
            c.gas = asked
            if w.s.limit then w.speed = w.s.limit end
            local pull = ((c.gas or 0) > 0.1 and 65 or 110) * math.sin(math.rad(math.max(0, 84 - w.angle)))
            w.tug -= w.dt
            if w.tug <= 0 then pull += 50 w.tug = 0.3 + 0.13 * (w.tugs % 3) w.tugs += 1 end -- (the same for every bike, so that two can be compared)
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
            if ticks % 100 == 0 then vise.wait(0) end -- VISE stops a callback that works too long
            w.last = out
            if stop and stop(w) then return true end
        end
        return false
    end
    return w
end
-- Up there and still: for what happens next, not how it came there.
local function place(w, angle, c)
    w.ride(4, { back = 1, gas = 1, engine = c and c.engine }, function(x) return x.angle >= 50 end)
    w.angle, w.rate = angle, 0
    w.s.rate, w.s.fall, w.s.go, w.s.over, w.s.front, w.s.pop = 0, 0, nil, 0, 100 * math.sin(math.rad(math.max(0, 84 - angle))), nil
    return w
end
-- Held up the way a rider does: the stick back, and light gas that follows the height. (Steady gas at the top loops.)
local FULL = { back = 1, feather = 66 }

for _, fps in ipairs({ 25, 30, 60 }) do
    local at = " at " .. fps .. " fps"
    T.test("the engine alone lifts it to the balance point in some two seconds, and it sits there" .. at, function()
        local w = bike(fps)
        T.truthy(w.ride(3, FULL, function(x) return x.angle > 60 end), tostring(w.angle))
        T.truthy(w.t > 1.1, tostring(w.t))
        w.ride(2, FULL)
        local lo, hi = 999, 0
        w.ride(20, FULL, function(x) lo, hi = math.min(lo, x.angle), math.max(hi, x.angle) return false end)
        vise.log(string.format("HOLD %d fps: %.1f to %.1f", fps, lo, hi))
        T.truthy(lo > 58 and hi < 74 and hi - lo < 6, string.format("%.1f to %.1f", lo, hi))
    end)
    T.test("full gas loops every time, wherever the stick is" .. at, function()
        local said = "LOOP " .. fps .. " fps, seconds of full gas from a height:"
        for _, from in ipairs({ 30, 45, 60, 75 }) do
            local lo, hi = 99, 0
            for _, back in ipairs({ 1, 0.5, 0 }) do
                local w = bike(fps)
                w.ride(3, { back = 1, gas = 0.5 }, function(x) return x.angle >= from end) -- on the way up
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
    T.test("in the window it is nearly weightless, and the closer to the top the less gas takes it over" .. at, function()
        local said = "WINDOW " .. fps .. " fps:"
        local function up_to(angle) -- a blip up and off the gas, as the owner rides
            local w = bike(fps)
            w.ride(3, { back = 1, gas = 1 }, function(x) return x.angle >= angle - 5 end)
            w.ride(0.4, { back = 1 })
            return w
        end
        local w = up_to(66)
        local from = w.angle
        w.ride(1, { back = 1 })
        said ..= string.format(" off the gas %.0f, a second later %.0f;", from, w.angle)
        T.truthy(from > 60 and from < 84 and from - w.angle < 13, said)
        local last = 99
        for _, gas in ipairs({ 0.55, 0.75, 1 }) do
            w = up_to(66)
            local t = w.t
            w.ride(8, { back = 1, gas = gas }, function(x) return x.s.phase == "down" end)
            said ..= string.format(" gas %.2f: %s %.1f s,", gas, w.s.why, w.t - t)
            T.equal(w.s.why, "looped")
            T.truthy(w.t - t < last, said)
            last = w.t - t
        end
        T.truthy(last > 0.3, said)
        vise.log(said)
    end)
    T.test("a steady light gas settles in the window, also while gaining speed from 10 to 45 mph" .. at, function()
        local said = "STEADY " .. fps .. " fps:"
        for _, gas in ipairs({ 0.1, 0.15, 0.2, 0.3, 0.4, 0.5 }) do
            local w = bike(fps)
            w.speed = 10 / 2.23694
            w.ride(3, { back = 1, gas = 1 }, function(x) return x.angle >= 58 end)
            w.ride(1.5, { gas = 0.18 })
            local t, lo, hi = w.t, 999, 0
            w.ride(22, { gas = gas }, function(x)
                w.fixed = math.min(45, 10 + 1.6 * (x.t - t)) / 2.23694
                if x.t - t > 2 then lo, hi = math.min(lo, x.angle), math.max(hi, x.angle) end
                return x.s.phase == "down"
            end)
            said ..= string.format(" %.2f: %.0f to %.0f%s,", gas, lo, hi, w.s.phase == "up" and "" or string.format(" %s %.1f s", w.s.why, w.t - t))
            if gas <= 0.2 then T.truthy(w.s.phase == "up" and lo > 30 and hi < 78, said) end
            if gas == 0.5 then T.equal(w.s.why, "looped") end
        end
        vise.log(said)
    end)
    T.test("small blips keep it in the window, far too big ones loop" .. at, function()
        for _, c in ipairs({ { 0.35, true }, { 1, false } }) do
            local w = bike(fps)
            w.ride(3, { back = 1, gas = 1 }, function(x) return x.angle >= 58 end)
            w.ride(0.3, { back = 1 })
            local lo, hi = 999, 0
            -- On the gas when it sinks below 64, off it above 66, a fifth of a second late as a person is.
            local seen = {}
            w.ride(0.01, { back = 1 })
            local gas = 0
            local most = 12 * fps
            for _ = 1, most do
                table.insert(seen, w.angle)
                local then_ = seen[math.max(1, #seen - math.floor(0.2 * fps))]
                if then_ < 64 then gas = c[1] elseif then_ > 66 then gas = 0 end
                w.ride(1 / fps, { back = 1, gas = gas })
                if w.s.phase == "down" then break end
                lo, hi = math.min(lo, w.angle), math.max(hi, w.angle)
            end
            local said = string.format("FEATHER %d fps, blips of %.2f: %.0f to %.0f %s", fps, c[1], lo, hi, w.s.why)
            vise.log(said)
            T.equal(w.s.phase == "up", c[2])
            T.truthy(not c[2] or lo > 50 and hi < 78, said)
        end
    end)
    T.test("off the gas in time catches it, past the loop point only a hard squeeze of the rear brake does, and not for long" .. at, function()
        for _, c in ipairs({ { 60, 0, false }, { 78, 0.6, false }, { 88, 0, true }, { 84, 1, false }, { 90, 0.2, true }, { 100, 1, true } }) do
            local w = bike(fps)
            w.ride(3, { back = 1, gas = 1 }, function(x) return x.angle >= c[1] end)
            local high = 0
            w.ride(2, { back = 1, brake = c[2] }, function(x) high = math.max(high, x.angle) return x.s.phase == "down" end)
            local said = string.format("SAVE %d fps, off the gas at %d, brake %.1f: top %.0f %s", fps, c[1], c[2], high, w.s.why)
            vise.log(said)
            T.equal(w.s.why == "looped", c[3])
        end
    end)
    T.test("off the gas it falls, the slower the harder, and the stick held back does not stop it" .. at, function()
        local said, last = "FALL " .. fps .. " fps, seconds from 60 to 10:", 0
        for _, mph in ipairs({ 2, 8, 15, 25, 38 }) do
            local times = {}
            for _, back in ipairs({ 1, 0 }) do
                local w = bike(fps)
                w.speed = 9
                w.ride(3, { back = 1, gas = 0.3 }, function(x) return x.angle >= 50 end)
                w.s.revs = 0
                w.fixed = mph / 2.23694
                local from = w.t
                w.ride(12, { back = back }, function(x) return x.angle < 10 end)
                table.insert(times, w.t - from)
            end
            said ..= string.format(" %d mph %.2f and %.2f,", mph, times[1], times[2])
            T.truthy(math.abs(times[1] - times[2]) < 0.15, said)
            T.truthy(times[1] >= last - 0.05, said)
            last = times[1]
            if mph == 2 then T.truthy(times[1] < 0.9, said) end
        end
        T.truthy(last > 0.9, said)
        vise.log(said)
    end)
    T.test("at walking pace nothing hangs, not even at the top" .. at, function()
        local w = bike(fps)
        w.ride(3, FULL)
        w.fixed = 2 / 2.23694
        local from = w.t
        w.ride(6, { back = 1 }, function(x) return x.angle < 10 end)
        T.truthy(w.t - from < 1.6, tostring(w.t - from))
    end)
    T.test("once up the gas sets the height, the stick does not" .. at, function()
        local said, last = "HEIGHT " .. fps .. " fps:", 0
        for _, gas in ipairs({ 0.1, 0.2, 0.3 }) do
            local at_ = {}
            for _, back in ipairs({ 1, 0 }) do
                local w = bike(fps)
                w.ride(2, { back = 1, gas = 0.4 }, function(x) return x.angle > 47 end)
                w.ride(5, { back = back, gas = gas })
                table.insert(at_, w.s.phase == "up" and w.angle or 0)
            end
            said ..= string.format(" gas %.1f: %.0f and %.0f,", gas, at_[1], at_[2])
            T.truthy(at_[1] > last + 4 and math.abs(at_[1] - at_[2]) < 4, said)
            last = at_[1]
        end
        vise.log(said)
    end)
    T.test("the rear brake goes by pressure, whatever the stick does" .. at, function()
        local said, last = "BRAKE " .. fps .. " fps, seconds down to 20:", 99
        for _, b in ipairs({ 0.3, 0.6, 1 }) do
            local times = {}
            for _, back in ipairs({ 1, 0.5 }) do
                for _, gas in ipairs({ 0, 0.3 }) do
                    local w = bike(fps)
                    w.ride(3, FULL)
                    local from = w.t
                    w.ride(6, { back = back, gas = b == 0.3 and 0 or gas, brake = b }, function(x) return x.angle < 20 end)
                    table.insert(times, w.t - from)
                end
            end
            table.sort(times)
            said ..= string.format(" squeeze %.1f: %.2f to %.2f,", b, times[1], times[#times])
            T.truthy(times[#times] < last and times[#times] - times[1] < 0.35, said)
            last = times[1]
        end
        T.truthy(last < 1.3, said)
        local w = bike(fps)
        w.ride(3, FULL)
        local from = w.angle
        w.ride(0.5, { back = 1, brake = 0.15 }) -- a light drag only settles it
        said ..= string.format(" a light drag for half a second: %.0f to %.0f", from, w.angle)
        vise.log(said)
        T.truthy(from - w.angle > 1 and from - w.angle < 14, said)
    end)
    T.test("near the top it does not yank to a side, and steers the way of the stick" .. at, function()
        for n, mix in ipairs(MIXED) do
            for _, tip in ipairs({ 3, -3 }) do
                local w = bike(fps, mix, tip)
                w.fixed = 9 -- (steering goes by speed, and holding it up gains some)
                w.ride(2, FULL)
                local most = 0
                w.ride(3, FULL, function(x) most = math.max(most, math.abs(x.turn)) return false end)
                local said = string.format("YANK %d fps, mix %d, tipped %d: most %.0f degrees/s, lean %.1f", fps, n, tip, most, w.lean)
                T.truthy(most < 15, said)
                for _, side in ipairs({ 1, -1 }) do
                    w = bike(fps, mix, tip)
                    w.fixed = 9
                    w.ride(2.5, FULL)
                    local from, high = w.heading, w.angle
                    w.ride(1.5, { back = 0.3, feather = 66, steer = side })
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
                    gas = s.phase == "up" and 0.5 or 1, brake = 0, grounded = true }, B.DEFAULTS, 0.033)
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

T.test("the horn swerves harder than steering, and takes the bike along", function()
    local a, b = bike(30), bike(30)
    a.ride(2.5, FULL) b.ride(2.5, FULL)
    local fa, fb = a.heading, b.heading
    a.ride(0.5, { back = 0.5, feather = 66, steer = 1 })
    b.ride(0.5, { back = 0.5, feather = 66, steer = 1, swerve = true })
    T.truthy(b.heading - fb < (a.heading - fa) * 1.5, string.format("%.0f and %.0f", a.heading - fa, b.heading - fb))
    T.truthy(b.last.swing < 0)
end)
T.test("a chase gains speed, the balance keeps it, gas and brake choose it", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "SPEED " .. fps .. " fps:"
        local function gained(w, seconds, c)
            local from = w.speed
            w.ride(seconds, c)
            return (w.speed - from) * 2.23694 / seconds
        end
        for _, c in ipairs({ { 0.15, 2.5, 7 }, { 0.25, 1, 5 } }) do -- held below the balance
            local w = bike(fps)
            w.speed = 15 / 2.23694
            w.ride(3, { back = 1, gas = 0.5, engine = true }, function(x) return x.angle > 40 end)
            local g = gained(w, 2, { gas = c[1], engine = true })
            said ..= string.format(" chase at %.0f degrees, gas %.2f: %.1f mph a second,", w.angle, c[1], g)
            T.truthy(w.s.phase == "up" and w.angle < 72 and g > c[2] and g < c[3], said)
        end
        local function behind(c) -- level forks and further: nothing drives it, it rolls and slows down
            local w = bike(fps)
            w.speed = 25 / 2.23694
            w.ride(3, { back = 1, gas = 0.8, engine = true }, function(x) return x.angle >= 60 end)
            w.angle, w.rate = 78, 0
            w.s.rate, w.s.fall, w.s.go, w.s.over, w.s.front = 0, 0, nil, 0, 0
            return gained(w, 1.2, c), w
        end
        local g, w = behind({ engine = true })
        said ..= string.format(" behind the balance point to %.0f, no gas: %.1f,", w.angle, g)
        T.truthy(w.s.phase == "up" and g < -2 and g > -8, said)
        g, w = behind({ gas = 0.2, brake = 0.2, engine = true })
        said ..= string.format(" light brake and gas: %.1f, to %.0f", g, w.angle)
        T.truthy(w.s.phase == "up" and g < -0.5, said)
        vise.log(said)
        vise.wait(0)
    end
end)
T.test("the chase gains most low down and evenly less the higher, with some left where the balance starts", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said, last = "CHASE " .. fps .. " fps, mph a second:", 99
        for _, gas in ipairs({ 0.09, 0.14, 0.19, 0.24 }) do -- each holds its own height
            local w = bike(fps)
            w.speed = 12 / 2.23694
            w.ride(3, { back = 1, gas = 0.5, engine = true }, function(x) return x.angle > 47 end)
            w.ride(1.5, { gas = gas, engine = true })
            local from = w.speed
            w.ride(1.5, { gas = gas, engine = true })
            local g = (w.speed - from) * 2.23694 / 1.5
            said ..= string.format(" %.1f at %.0f,", g, w.angle)
            T.truthy(w.s.phase == "up" and g < last - 0.2 and g > 1.2, said)
            last = g
        end
        vise.log(said)
        vise.wait(0)
    end
    for _, window in ipairs({ 12, 20, 24 }) do -- it goes along with the window
        local t = table.clone(B.DEFAULTS)
        t.window = window
        local low = 86 - window
        local function g(angle) return B.gain(angle, 0.1, t) * 2.23694 end
        T.near(g(low / 2), (g(0) + g(low)) / 2, 0.01) -- evenly
        T.truthy(g(low) > 1 and g(low) < 0.3 * g(0), tostring(g(low)))
        T.truthy(g(low + 6) < -0.3 and math.abs(B.gain(low + 6, 0.5, t) * 2.23694 - g(low + 6)) < 0.01, tostring(g(low + 6)))
    end
end)
T.test("a little too much gas at the edge, and a dab of the brake puts it back in the balance or the chase", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "DAB " .. fps .. " fps:"
        for _, at in ipairs({ 84, 88, 91 }) do
            for _, squeeze in ipairs({ 0.3, 0.5 }) do
                if at < 90 or squeeze == 0.5 then -- (past the edge it takes more than a dab)
                    local w = bike(fps)
                    w.ride(3, { back = 1, gas = 1 }, function(x) return x.angle >= 68 end)
                    w.ride(5, { gas = 0.55 }, function(x) return x.angle >= at end)
                    local high, t = w.angle, w.t
                    w.ride(3, { brake = squeeze }, function(x) high = math.max(high, x.angle) return x.angle < 76 or x.s.phase == "down" end)
                    local took = w.t - t
                    w.ride(0.15, { brake = squeeze }) -- a person lets go that late
                    w.ride(0.4, { gas = 0.2 })
                    said ..= string.format(" over at %d, squeeze %.1f: top %.0f, %.1f s, then %.0f%s,", at, squeeze, high, took, w.angle, w.s.phase == "up" and "" or " " .. w.s.why)
                    T.truthy(w.s.phase == "up" and w.angle > 45 and w.angle < 80, said)
                    w.ride(3, {}, function(x) return x.angle < 62 end)
                    w.ride(3, { gas = 0.22 })
                    T.truthy(w.s.phase == "up" and w.angle > 50, said .. " afterwards " .. w.angle)
                end
            end
        end
        vise.log(said)
        vise.wait(0)
    end
end)
T.test("the clutch let go pops the front up by the revs: a hop, or about to the balance; hard from 60 mph, over at 100", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "POP " .. fps .. " fps:"
        local function pop(mph, revs, gas)
            local w = bike(fps)
            w.fixed = mph / 2.23694
            local high, at = 0, 0
            w.ride(3, { pop = revs, gas = gas or 0 }, function(x) if x.angle > high then high, at = x.angle, x.t end return x.s.phase == "down" end)
            return high, at, w
        end
        for _, mph in ipairs({ 0, 3, 6, 10, 20, 35 }) do -- (no least speed, also from a stop)
            local high, at = pop(mph, 1)
            said ..= string.format(" %d mph to %.0f in %.1f s,", mph, high, at)
            T.truthy(high > 62 and high < 86 and at < 1.3, said)
        end
        local hop, _, w = pop(20, 0.25)
        said ..= string.format(" little revs to %.0f %s,", hop, w.s.why)
        T.truthy(hop > 2 and hop < 30 and w.s.phase == "down", said)
        local half = pop(20, 0.6)
        local sixty, hundred, none = pop(60, 1), pop(100, 1), pop(20, 0.15)
        said ..= string.format(" half to %.0f, at 60 mph %.0f, at 100 %.0f;", half, sixty, hundred)
        T.truthy(half > 54 and half < 72 and sixty > 20 and sixty < 60 and hundred < 1 and none < 1, said)
        local _, _, full = pop(20, 1, 1)
        said ..= string.format(" gas left on: %s %.1f s", full.s.why, full.t)
        T.equal(full.s.why, "looped")
        T.truthy(full.t < 1.5, said)
        for _, part in ipairs({ 0.5, 0.65, 0.8 }) do -- the same with part of the gas: it slows down into the balance, and there is time to let off
            local w = bike(fps)
            w.speed = 20 / 2.23694
            w.ride(1.5, { pop = part, gas = part, engine = true })
            said ..= string.format("; on %.2f of the gas at %.0f after 1.5 s", part, w.angle)
            T.truthy(w.s.phase == "up" and w.angle > 54 and w.angle < 80, said)
            w.ride(1.5, { engine = true })
            T.truthy(w.s.phase == "up" and w.angle > 40, said .. " then " .. w.angle)
        end
        vise.log(said)
        vise.wait(0)
    end
end)
T.test("the clutch in: it rolls on without the engine and comes down, sooner out of the chase than near the top, and cuts a loop that began", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "CLUTCH " .. fps .. " fps:"
        local function up_to(angle, gas)
            local w = bike(fps)
            w.speed = 20 / 2.23694
            w.ride(3, { back = 1, gas = 1, engine = true }, function(x) return x.angle >= math.min(angle, 70) end)
            w.ride(4, { gas = gas or 0.5, engine = true }, function(x) return x.angle >= angle end)
            return w
        end
        local function turned(w, seconds) -- setting its speed would tie the engine to the wheel (0.10.0)
            w.ride(seconds, { clutch = true, revving = true }, function(x) T.equal(x.s.limit, nil) return false end)
        end
        local w = up_to(80)
        w.ride(0.5, { clutch = true })
        local speed, from = w.speed, w.angle
        turned(w, 2)
        said ..= string.format(" 2 s in the balance %.0f to %.0f, %.1f to %.1f mph;", from, w.angle, speed * 2.23694, w.speed * 2.23694)
        T.truthy(w.s.phase == "up" and w.angle > 30 and w.angle < from - 4 and math.abs(w.speed - speed) * 2.23694 < 4, said)
        w = up_to(50)
        w.ride(0.1, { clutch = true })
        local high = w.angle
        w.ride(1.5, { clutch = true })
        said ..= string.format(" from %.0f in the chase to %.0f;", high, w.angle)
        T.truthy(w.angle < high - 20, said)
        w = up_to(80, 0.7)
        high = 0
        w.ride(1.5, { clutch = true }, function(x) high = math.max(high, x.angle) end)
        said ..= string.format(" too much gas to 80, clutch: top %.0f, then %.0f;", high, w.angle)
        T.truthy(w.s.phase == "up" and high < 92, said)
        w = up_to(70)
        w.ride(1, { clutch = true })
        from, high = w.angle, 0
        w.ride(1.5, { pop = 0.45 }, function(x) high = math.max(high, x.angle) end)
        said ..= string.format(" a small pop from %.0f: top %.0f", from, high)
        T.truthy(w.s.phase == "up" and high > from + 3 and high < 88, said)
        vise.log(said)
        vise.wait(0)
    end
end)
T.test("up in the balance it slows down, more at speed and least with the clutch in, and letting go of it catches a fall", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said, before = "ROLL " .. fps .. " fps, mph a second:", 0
        local function up_to(mph)
            local w = bike(fps)
            w.speed = mph / 2.23694
            return place(w, 79, { engine = true })
        end
        for _, mph in ipairs({ 15, 30, 50 }) do
            local lost = {}
            for k, c in ipairs({ { engine = false, accel = 0 }, { engine = false, accel = 0, clutch = true } }) do -- (a game that lets it roll for ever)
                local w = up_to(mph)
                local from, t0 = w.speed, w.t
                w.ride(1.5, c)
                lost[k] = (from - w.speed) * 2.23694 / (w.t - t0)
                T.equal(w.s.phase, "up")
            end
            said ..= string.format(" %d mph %.1f, clutch in %.1f;", mph, lost[1], lost[2])
            T.truthy(lost[1] > before - 0.5 and lost[1] > 2 and lost[1] < 10 and lost[2] > 0.5 and lost[2] < 0.7 * lost[1], said)
            before = lost[1]
        end
        local w = up_to(12) -- held up at 12 mph with the clutch alone: in, let go as it sinks, in again
        local low, high, t0 = 99, 0, w.t
        while w.s.phase == "up" and w.t - t0 < 20 and w.speed * 2.23694 > 10 do
            w.ride(0.3, { clutch = true })
            w.ride(3, { clutch = true }, function(x) return x.angle < 73 and x.rate < 0 end)
            w.ride(0.6, { pop = 0, engine = true }, function(x) low, high = math.min(low, x.angle), math.max(high, x.angle) return false end)
        end
        said ..= string.format(" by the clutch alone %.1f s, %.0f to %.0f degrees, down to %.1f mph", w.t - t0, low, high, w.speed * 2.23694)
        T.truthy(w.s.phase == "up" and w.t - t0 > 4 and low > 55 and high < 84, said)
        vise.log(said)
        vise.wait(0)
    end
end)
T.test("at the edge a rider teeters with little touches of gas and brake, and gains no speed", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        for _, mph in ipairs({ 10, 20, 35 }) do
            local w = bike(fps)
            w.speed = mph / 2.23694
            place(w, 74, { engine = true })
            local from, lo, hi, gas, brake, seen, on = w.speed, 999, 0, 0, 0, {}, 0
            for _ = 1, 12 * fps do -- a touch too much gas now and then, the brake against it, a fifth of a second late
                table.insert(seen, w.angle)
                local a = seen[math.max(1, #seen - math.floor(0.2 * fps))]
                gas = a < 75 and 0.5 or 0
                brake = a > 82 and 0.4 or 0
                if gas + brake > 0 then on += 1 end
                w.ride(1 / fps, { gas = gas, brake = brake, engine = true })
                if w.s.phase == "down" or w.speed * 2.23694 < 6 then break end -- (out of speed it comes down)
                lo, hi = math.min(lo, w.angle), math.max(hi, w.angle)
            end
            local said = string.format("TEETER %d fps, %d mph: %.0f to %.0f, %.0f to %.0f mph, on gas or brake %.0f%% %s", fps, mph, lo, hi, from * 2.23694, w.speed * 2.23694, 100 * on / (12 * fps), w.s.why)
            vise.log(said)
            T.truthy(w.s.phase == "up" and lo > 56 and hi < 90 and (w.speed - from) * 2.23694 < 2, said)
            vise.wait(0)
        end
    end
end)
T.test("out of the balance there is time to catch it with the gas, and chase it back up", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local w = bike(fps)
        w.speed = 15 / 2.23694
        place(w, 62, { engine = true })
        local t, from, mph = w.t, w.angle, w.speed * 2.23694
        w.ride(4, { engine = true }, function(x) return x.angle < 45 end)
        local slow = w.t - t
        w.ride(0.2, { engine = true }) -- a person is that late
        local low = w.angle
        w.ride(4, { gas = 0.45, engine = true }, function(x) return x.angle > 58 end)
        local said = string.format("CATCH %d fps: %.0f to 45 in %.2f s, on the gas at %.0f, back at %.0f after %.1f s, %.0f to %.0f mph", fps, from, slow, low, w.angle, w.t - t, mph, w.speed * 2.23694)
        vise.log(said)
        T.truthy(slow > 0.4 and w.t - t > 1.3 and w.angle > 58 and w.speed * 2.23694 > mph + 0.5, said)
        w.ride(6, { gas = 0.2, engine = true })
        T.truthy(w.s.phase == "up" and w.angle > 48 and w.angle < 76, said .. ", then " .. w.angle)
        vise.wait(0)
    end
end)
T.test("a chase goes on at highway speed, and is over before 100 mph", function()
    local w = bike(30)
    w.speed = 50 / 2.23694
    w.ride(4, { back = 1, gas = 1, engine = true }, function(x) return x.angle > 42 end)
    T.truthy(w.s.phase == "up" and w.angle > 35, tostring(w.angle))
    w.ride(30, { gas = 0.3, engine = true }, function(x) return x.s.phase == "down" or x.speed * 2.23694 > 100 end)
    T.equal(w.s.phase, "down")
end)
T.test("a wall stops it", function()
    local w = bike(30)
    w.ride(2, FULL)
    w.speed = 2
    w.ride(0.2, FULL)
    T.truthy(w.speed < 3, tostring(w.speed))
end)
T.test("never more speed than the gas asks for", function()
    local w = bike(30)
    w.ride(2, FULL)
    local from = w.speed
    w.ride(2, { back = 1, feather = 66, accel = 8 })
    T.truthy(w.speed - from > -1.5 and w.speed - from < 4, tostring(w.speed - from))
end)
T.test("no lift standing still, without gas, without the stick, or fast", function()
    for _, c in ipairs({ { 0.3, 1, 1 }, { 9, 1, 0 }, { 9, 0, 1 }, { 28, 1, 1 } }) do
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
T.test("the teeter totter: it rolls on at the balance point, falls below it, loops above it, and a tap of the brake puts it back", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local function at(angle, mph)
            local w = bike(fps)
            w.speed = mph / 2.23694
            return place(w, angle, { engine = true })
        end
        local said = "TIP " .. fps .. " fps, hands off:"
        for _, from in ipairs({ 70, 74, 78, 83, 87, 89 }) do
            vise.wait(0)
            local w = at(from, 22)
            local t0 = w.t
            w.ride(2, { engine = true }, function(x) return x.s.phase == "down" or x.angle < 62 end)
            said ..= string.format(" %d to %.0f in %.1f s%s,", from, w.angle, w.t - t0, w.s.phase == "down" and " " .. w.s.why or "")
            if from <= 78 then T.truthy(w.angle < from - 1 and w.angle > 60, said) end
            if from == 83 then T.truthy(w.s.phase == "up" and w.angle > 68 and w.angle < 92, said) end
            if from >= 87 then T.truthy(w.s.why == "looped" and w.t - t0 > 0.35, said) end
        end
        said ..= " tap of LT:"
        for _, c in ipairs({ { 88, 1, 0.15 }, { 88, 1, 0.25 }, { 88, 0.5, 0.25 }, { 91, 1, 0.3 } }) do
            vise.wait(0)
            local w = at(c[1], 22)
            if c[1] < 90 then w.ride(0.15, { engine = true }) end
            w.ride(c[3], { brake = c[2], engine = true })
            w.ride(0.15, { engine = true })
            said ..= string.format(" %d, %.1f for %.2f s: %.0f,", c[1], c[2], c[3], w.angle)
            T.truthy(w.s.phase == "up" and w.angle > (c[1] > 90 and 45 or 60) and w.angle < 87, said)
        end
        vise.log(said)
        vise.wait(0)
    end
end)
T.test("a rider with the brake stays up, the same rider without it loops", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        for _, mph in ipairs({ 15, 25, 35 }) do
            local said = string.format("RIDER %d fps, %d mph:", fps, mph)
            for _, brakes in ipairs({ true, false }) do
                local w = bike(fps)
                w.speed = mph / 2.23694
                w.ride(3, { back = 1, gas = 1, engine = true }, function(x) return x.angle >= 60 end)
                local seen, gas, brake, taps, blips, lo, hi, t0 = {}, 0, 0, 0, 0, 999, 0, w.t
                while w.t - t0 < 20 and w.s.phase == "up" and w.speed * 2.23694 > 6 do -- sees it a fifth of a second late, blips 0.8, taps 0.7
                    table.insert(seen, { w.angle, w.rate })
                    if #seen % 100 == 0 then vise.wait(0) end
                    local a = seen[math.max(1, #seen - math.floor(0.2 * fps))]
                    local g, b = a[1] + 0.15 * a[2] < 76 and 0.8 or 0, brakes and a[1] + 0.15 * a[2] > 81 and 0.7 or 0
                    if g > 0 and gas == 0 then blips += 1 w.since = w.t elseif gas > 0 and w.t - w.since < 0.2 then g = gas end -- (no finger is quicker)
                    if b > 0 and brake == 0 then taps += 1 end
                    gas, brake = g, b
                    w.ride(1 / fps, { gas = gas, brake = brake, engine = true })
                    if w.t - t0 > 1.5 then lo, hi = math.min(lo, w.angle), math.max(hi, w.angle) end
                end
                said ..= string.format(" %s: %.1f s, %.0f to %.0f degrees, %d blips, %d taps, %.0f to %.0f mph %s;", brakes and "with brake" or "without", w.t - t0, lo, hi, blips, taps, mph, w.speed * 2.23694, w.s.why)
                w.brakes = brakes
                if brakes then T.truthy(w.s.phase == "up" and taps > 1, said) end
            end
            vise.log(said)
            vise.wait(0)
        end
    end
end)
T.test("hands off it does not hang at the balance point for ever: within some seconds it comes down or goes over", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "HANG " .. fps .. " fps, hands off from:"
        for _, from in ipairs({ 81, 82, 83, 84, 85 }) do
            vise.wait(0)
            local w = bike(fps)
            w.fixed = 11
            place(w, from, { engine = true })
            local t0 = w.t
            w.ride(15, { engine = true }, function(x) return x.s.phase == "down" or x.angle < 62 end)
            said ..= string.format(" %d %.1f s %s,", from, w.t - t0, w.s.phase == "down" and "over" or "down")
            T.truthy(w.t - t0 > 1 and w.t - t0 < 14, said)
        end
        vise.log(said)
    end
end)

T.test("the clutch throws it up, the engine alone does not, least of all from a stop", function()
    for _, fps in ipairs({ 25, 60 }) do
        local said = "UP " .. fps .. " fps, seconds to 30 and 60 degrees:"
        local took = {}
        for _, c in ipairs({ { 20, 0.9 }, { 2 }, { 12 }, { 20 }, { 45 } }) do
            local w = bike(fps)
            w.fixed = c[1] / 2.23694
            w.ride(6, { back = 1, gas = c[2] and 0 or 1, pop = c[2] }, function(x) return x.angle >= 30 end)
            local t = w.t
            w.ride(6, { back = 1, gas = c[2] and 0 or 1 }, function(x) return x.angle >= 60 end)
            said ..= string.format(" %s %d mph %.1f %.1f,", c[2] and "clutch" or "gas", c[1], t, w.t)
            table.insert(took, w.t)
        end
        vise.log(said)
        T.truthy(took[1] < 0.9 and took[2] > 1.7 and took[3] > 1.2 and took[3] < 2.2 and took[5] > took[4], said)
    end
end)
T.test("a tap of the brake is a tap, held it brings it down, and the gas after it catches it without a kick", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "TAP " .. fps .. " fps:"
        for _, c in ipairs({ { 0.5, 0.15, 1, 12 }, { 1, 0.15, 3, 15 }, { 1, 0.5, 12, 40 } }) do
            local w = bike(fps)
            w.speed = 20 / 2.23694
            w.ride(4, { back = 1, gas = 0.8, engine = true }, function(x) return x.angle >= 64 end)
            w.ride(0.3, { engine = true })
            local from, mph = w.angle, w.speed
            w.ride(c[2], { brake = c[1], engine = true })
            w.ride(0.2, { engine = true })
            local low = w.angle
            said ..= string.format(" %.1f for %.2f s: %.0f to %.0f, %.1f mph,", c[1], c[2], from, low, (mph - w.speed) * 2.23694)
            T.truthy(from - low > c[3] and from - low < c[4], said)
            local high = 0
            w.ride(3, { gas = 0.25, engine = true }, function(x) high = math.max(high, x.angle) return false end)
            said ..= string.format(" caught: %.0f to %.0f;", w.angle, high)
            T.truthy(w.s.phase == "up" and high < 74 and w.angle > 45, said)
        end
        vise.log(said)
    end
end)
T.test("behind the balance point a touch of gas takes it over, below it the same gas does not, and the rumble comes well before", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "BEHIND " .. fps .. " fps:"
        for _, c in ipairs({ { 56, false }, { 78, true }, { 82, true } }) do
            local w = bike(fps)
            w.speed = 20 / 2.23694
            w.ride(4, { back = 1, gas = 0.8, engine = true }, function(x) return x.angle >= 54 end)
            w.angle, w.rate = c[1], 0
            w.s.rate, w.s.fall, w.s.go, w.s.over, w.s.front = 0, 0, nil, 0, 0
            local felt, strong, t
            w.ride(6, { gas = 0.2, engine = true }, function(x)
                local d = B.danger(x.s, x.angle)
                if d > 0.02 and not felt then felt = x.t end
                if d > 0.9 and not strong then strong = x.t end
                return x.s.phase == "down"
            end)
            t = w.t
            said ..= string.format(" %d: %s %.0f, rumble %.1f s before, full %.1f;", c[1], w.s.why, w.angle, t - (felt or t), t - (strong or t))
            T.equal(w.s.why == "looped", c[2])
            if c[2] then T.truthy(t - felt > 0.35 and t - strong > 0.3, said) end
        end
        vise.log(said)
    end
end)

T.test("the owner's own blip, full gas for 0.18 s, lifts it a little from the chase and does not throw it up to 12", function()
    for _, fps in ipairs({ 25, 30, 60 }) do
        local said = "BLIP " .. fps .. " fps:"
        for _, from in ipairs({ 45, 55, 64 }) do
            local w = bike(fps)
            w.speed = 20 / 2.23694
            w.ride(4, { back = 1, gas = 0.8, engine = true }, function(x) return x.angle >= 64 end)
            w.ride(3, { engine = true }, function(x) return x.angle <= from and x.rate < 0 end)
            local at, high = w.angle, 0
            w.ride(0.18, { gas = 1, engine = true })
            w.ride(1, { engine = true }, function(x) high = math.max(high, x.angle) return false end)
            said ..= string.format(" %.0f to %.0f,", at, high)
            T.truthy(high > at - 3 and high - at < 17, said)
        end
        vise.log(said)
    end
end)

T.test("the engine alone lifts it on all of the gas only, and once it is up a little holds it", function()
    for _, fps in ipairs({ 25, 60 }) do
        for _, gas in ipairs({ 0.3, 0.6, 0.85 }) do
            local w = bike(fps)
            w.ride(2, { back = 1, gas = gas, exact = true })
            T.truthy(w.s.phase == "down" and w.angle < 3, string.format("%.2f: %.0f", gas, w.angle))
        end
        local w = bike(fps)
        w.ride(0.5, { back = 1, gas = 1, exact = true })
        w.ride(2, { back = 1, gas = 0.6, exact = true })
        T.truthy(w.angle < 5, "let off on the way up: " .. w.angle)
        w = bike(fps)
        w.ride(3, { back = 1, gas = 1, exact = true }, function(x) return x.angle > 50 end)
        w.ride(3, { gas = 0.2, exact = true })
        T.truthy(w.s.phase == "up" and w.angle > 50 and w.angle < 75, "a little gas in the chase: " .. w.angle)
    end
end)
T.test("off the gas it never gains speed, at no height and no speed; with the clutch in it rolls furthest from the balance point", function()
    for _, fps in ipairs({ 25, 60 }) do
        local said = "OFF " .. fps .. " fps, mph a second:"
        for _, mph in ipairs({ 12, 25, 45 }) do
            for _, angle in ipairs({ 50, 58, 66, 78 }) do
                vise.wait(0)
                local w = bike(fps)
                w.speed = mph / 2.23694
                w.ride(4, { back = 1, gas = 1, engine = true }, function(x) return x.angle >= 47 end)
                w.angle, w.speed = angle, mph / 2.23694
                w.ride(0.1, { gas = 1, engine = true }) -- just let off, and the game would let it run on
                local from, most = w.speed, 0
                w.ride(0.6, { accel = 1 }, function(x) most = math.max(most, x.speed - from) return false end)
                said ..= string.format(" %d at %d: %.1f,", mph, angle, (w.speed - from) * 2.23694 / 0.6)
                T.truthy(most < 0.06 and w.speed < from - 0.1, said)
            end
        end
        for _, mph in ipairs({ 15, 30, 50 }) do
            local w = bike(fps)
            w.speed = mph / 2.23694
            place(w, 68, { engine = true })
            w.speed = mph / 2.23694
            local t0, far = w.t, 0
            w.ride(20, { clutch = true, accel = -0.5 }, function(x) far += x.speed * x.dt return x.angle < 50 end)
            said ..= string.format(" clutch in at %d mph: %.1f s, %.0f m, %.0f mph left;", mph, w.t - t0, far, w.speed * 2.23694)
            T.truthy(w.t - t0 > 4, said)
        end
        vise.log(said)
    end
end)
