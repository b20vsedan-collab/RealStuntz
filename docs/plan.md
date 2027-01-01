# Plan and findings

Our own code. We work from how wheelies behave in clips and ride logs, and never open or copy Twelve O'Clock's or Knee Down's scripts.

## Builds

1. **Base (0.1.0, written, not seen in the game):** lift, hold, steering, drop, float, brake, looping on a burst of gas, first person with a level
   horizon and its own field of view, test sliders, ride log.
2. **Skill:** clutch-up (hold L1, rev with R2, let go; agreed), danger starting before 12 with a brake save, rumble, death wobble, a camera that looks
   into corners. L1 must then be kept from the gun and the weapon wheel also with the front down while on the gas; build 1 does it with the front up.
3. **Stats and settings:** time, distance, best runs per bike; button remapping, camera strength, units.

Later: StuntzMode poses plugged in, public release, weaving, tail scrape, quads and bicycles, crew. StuntzMode already has a rev bomb on L1 with
the front up (`crates/larp-hle/src/clutch.rs` in the launcher's repository): build on it, do not do it twice.

## What the clips showed (December 31, ZX-6R, Twelve O'Clock at the user's settings)

- Flat to high in about a second. Very steady at the top, through a full turn at an intersection too.
- A slow hold (11 to 23 mph) never loops. All three loops in the clip with the dashboard came at 17, 20 and 27 mph, right after gaining about 3 mph in
  half a second or less with the stick held back: the burst does it, not the speed.
- The rider comes off the back while the bike is still about upright, and it rolls on without him.
- Stick back without gas: the front sinks from high to low in about 4 seconds. Let go at about 35 mph: down in about 1.5 seconds.

## To find out in the game

- Whether the bike follows `SET_ENTITY_ANGULAR_VELOCITY` on its rear wheel, and by world axes or its own (the script finds out and logs it).
- Whether `SET_VEHICLE_CHEAT_POWER_INCREASE` takes a negative number (softer power).
- Whether `IS_ENTITY_IN_AIR` stays false on the rear wheel alone. If not, lifts end after a quarter of a second.
- Whether the script camera sits well on the head bone, and whether the head shows in it.
