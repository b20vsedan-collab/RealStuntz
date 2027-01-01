# Plan and findings

Our own code. We work from how wheelies behave in clips and ride logs, and never open or copy Twelve O'Clock's or Knee Down's scripts.

## Builds

1. **Base (0.2.0):** lift, balance point, steering, drop, float, brake, looping on a burst of gas, test sliders, ride log. First person is the game's own.
2. **Skill:** clutch-up (hold L1, rev with R2, let go; agreed), danger starting before 12 with a brake save, rumble, death wobble, the clutch
   pop that shoots it up to 10 or 11 o'clock. L1 must then be kept from the gun and the weapon wheel also with the front down while on the gas; build 1 does it with the front up.
3. **Stats and settings:** time, distance, best runs per bike; button remapping, camera strength, units.

Later: StuntzMode poses plugged in, public release, weaving, tail scrape, quads and bicycles, crew. StuntzMode already has a rev bomb on L1 with
the front up (`crates/larp-hle/src/clutch.rs` in the launcher's repository): build on it, do not do it twice.

## What the clips showed (December 31, ZX-6R, Twelve O'Clock at the user's settings)

- Flat to high in about a second. Very steady at the top, through a full turn at an intersection too.
- A slow hold (11 to 23 mph) never loops. All three loops in the clip with the dashboard came at 17, 20 and 27 mph, right after gaining about 3 mph in
  half a second or less with the stick held back: the burst does it, not the speed.
- The rider comes off the back while the bike is still about upright, and it rolls on without him.
- Stick back without gas: the front sinks from high to low in about 4 seconds. Let go at about 35 mph: down in about 1.5 seconds.

## First ride of 0.1 (January 1, ZX-6R and Sanchez)

- Works: lift ("felt good"), drop, settings, turning by world axes, rear wheel counts as on the ground.
- Would not hold: the game takes 20 to 80 degrees a second off what the bike is told, most at low angles and without gas, none near 78 degrees. 0.2 measures
  that while riding and adds it.
- Pulled left: the user held the stick to the right about half the time. 0.2 keeps the heading while the stick is in the middle.
- A lift off the gas dragged the bike from 12 mph to 1. 0.2 keeps the speed for the first 0.8 s.
- The ZX-6R throws the rider off at 79 to 87 degrees by itself, so the balance point is at 66 and there is no return from 79.
- Full gas speeds the ZX-6R up by 5 to 9 m/s per second with the front up: full gas at the balance point loops, and should.
- Stutter every 10 seconds: the launcher's car names, not this mod.

## The user on how it should be

- Sport bike: one smooth roll-on, up to 10 or 11 o'clock, where it catches its balance and slows down by itself unless there is gas.
- Dirt bike: less power, the gas has to be bounced to keep it up.
- Loops are not as fast as in real life yet. The user looks for a clip: **remind them when gathering video references**.
- First person is the game's own, as it is. No camera of ours.

## To find out in the game

- Whether 0.2 holds, goes straight and keeps its speed in the lift (`SET_ENTITY_VELOCITY`).
- Whether `SET_VEHICLE_CHEAT_POWER_INCREASE` takes a negative number (softer power).
