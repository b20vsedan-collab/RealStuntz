# Plan and findings

Our own code. We work from how wheelies behave in clips and ride logs. On January 1 the user said Twelve O'Clock may be looked at for its
methods, never copied. It was read once, for 0.3.1. Knee Down's script is not opened at all.

## Builds

1. **Base (0.4.0):** with the wheel up it acts like Twelve O'Clock, in our own code (the user, January 1: "1:1 is fine for version 1, we dont need to go ham on
   realism until the basic mechanisms are in place"). Lift, hold, float, drop, brake, steering, swerve, gentler power. No loops of our own, no balance
   "catch", no dirt bike difference until that feels right.
2. **Skill:** clutch-up (hold L1, rev with R2, let go; agreed), danger starting before 12 with a brake save, rumble, death wobble, the clutch
   pop that shoots it up to 10 or 11 o'clock. L1 must then be kept from the gun and the weapon wheel also with the front down while on the gas; build 1 does it with the front up.
3. **Stats and settings:** time, distance, best runs per bike; button remapping, camera strength, units.

Later: StuntzMode poses plugged in (the plug is there since 0.3, see the README; StuntzMode still has to be made to use it), public release, weaving, tail scrape, quads and bicycles, crew. StuntzMode already has a rev bomb on L1 with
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
- Stutter: first blamed on the launcher's car names. Wrong, see below.

## Ride of 0.2 (January 1, a 260 kg sport bike)

- Holds now (6 to 13 s, top 66 to 73) and keeps its speed, but **bobs**: 57 to 67 degrees. Every few frames the game tugs the front 50 degrees a
  second harder for one frame, and 0.2 answered each. 0.3 leaves single tugs alone and knows that speeding up holds the front up.
- **Ran off to either side**: with the front above about 55 degrees the heading turned against what it was told (told +60, did -20), so making up for the
  difference fed itself. 0.3 tells it 0 with the stick in the middle and logs told and done. Steering at the top may have the same trouble.
- **Choppy**: VISE reads a script file again four times a second while its date is less than 2 seconds old or in the future. Its libraries came out of the
  ZIP dated 09:13 at 01:40, as the ZIP has UTC. The stops were 28 ms, in VISE's script plugin and in no script's own time. The launcher sets such dates
  back now. Not proven until a log is without the stops.
- Crash in the middle of a ride: null read in the game's code at +0x311EA1, in VISE's script stage, just after a landing. No mod or VISE code on the crashing thread's stack (all 9 frames the game's own). Seen once in 354 game logs; nine others crashed elsewhere in the game's code before this mod existed. Cause not known.

## Ride of 0.3.0 (January 1, 0.3.1 came too late for it)

- **No more stutter**: the file dates were it. No stops of 28 ms in the log after the start.
- **Yanks to a side**, up to 60 degrees a second with the stick in the middle. Fitted from the logs of 0.2 and 0.3.0, which agree: above 58 degrees
  turning done = 0.35 x turning told - 0.6 x lean told, and lean done = -0.32 x turning told + 0.1 to 0.3 x lean told. So near the top there is in
  effect one thing to command, not two, and leaning it left turns it right. 0.3.0 learned a lean correction for a tilt of 2 degrees until it was at its
  limit, and that all became turning. 0.3.1 has no such part. Never learn corrections for turn or lean near the top.
- The same mix turned steering round: lean a little past what the stick asks, and taking that lean back turned the bike against the stick. 0.3.2 hardly
  takes it back until it is 10 degrees too far, and asks for more turning near the top.
- Not settled: on the simulated bike the yank of 0.3.0 is weaker (11 degrees a second, not 60), so something more tips the bike in the game. 0.3.2 logs
  lean told and done, every frame, to work that out.

## What Twelve O'Clock does differently (read for its methods, nothing copied)

- Times every step by the game's own clock (`GET_GAME_TIMER`), not by VISE's time between ticks. 0.3.1 does too, and logs how far the two come apart.
- Stick in the middle: only calms the turning, never steers back to a heading. Ours tells it 0 since 0.3.
- Lean: straight to the wanted lean, nothing learned. Ours too since 0.3.1.
- The same as ours already: world axes, heading from the axle, making up slowly for what the game takes off the pitch.
- Softer power: limits how fast the speed grows, by setting the speed. Worth trying if the game ignores our negative power.

## 0.4.0

- The balance part is written anew. Behaviour and strengths follow Twelve O'Clock, code our own. Top 78 degrees instead of 66.
- Gone: what 0.1 to 0.3 tried (learning the pull as such, loop trigger, throwing the rider, power native).
- Kept of ours: a lift keeps the speed it came with.
- **No trial rounds on the basics**: the user's time is the scarce thing. Compare with how Twelve O'Clock does it first.

## The user on how it should be

- Sport bike: one smooth roll-on, up to 10 or 11 o'clock, where it catches its balance and slows down by itself unless there is gas.
- Dirt bike: less power, the gas has to be bounced to keep it up.
- Loops are not as fast as in real life yet. The user looks for a clip: **remind them when gathering video references**.
- First person is the game's own, as it is. No camera of ours.

## To find out in the game

- Whether 0.4.0 feels like Twelve O'Clock, and whether F4 works (`CAMERA::_SET_VIEW_MODE_FIRST_PERSON`; the log says a second later what the game made of it).
