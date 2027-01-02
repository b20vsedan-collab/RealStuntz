# Findings

What clips, ride logs and tests showed, oldest first. Measured facts and dead ends, so that nobody tries them twice. The plan, the rules and where
things stand now: [AGENTS.md](../AGENTS.md).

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

## Ride of 0.4.0 (January 1, 39 wheelies, a 265 kg sport bike)

- "Really close to 12 o clock". F4 works. Still pulls to the left.
- **The pull**: with the stick in the middle the bike turned left by 1.5 to 2.3 degrees a second at any time after letting the stick go, 2.5 seconds on
  too, leaning 0.3 to 0.5 degrees right. So not the end of a turn but a small steady push: 20 degrees in 10 seconds.
- Fitted from 3,200 readings above 60 degrees, one reading to the next: turning = 0.74 to 0.81 x turning before + 0.1 x turning told - 0.3 x lean told -
  0.7 to 1 x lean (degrees) + 0.4. Turning mostly runs on by itself, so halving it each frame never ends a steady push. 0.4.1 adds a slow, small, learned part.
- That bike in the tests: 20 degrees in 5 seconds without the learned part, 0 with it. It settles at about -7 degrees a second told.
- The learned part is kept to 12: on the fit of 0.2 and 0.3, where turning answers backwards, more of it would turn the bike by itself.
- The owner's sliders after this ride: height 79, lift 110, sink 17, drop 320, brake 90, the rest as it comes. "idk if it still feels natural or not yet".

## First person FOV (January 1)

- No native sets the game's own camera: `SET_CAM_FOV` wants a script camera, which would be a camera of ours. VISE's memory functions only read.
- 0.4.1 let the SqueeGTA launcher do it. Useless to everyone else, so taken out again.
- VISE plugins may hook game functions (ABI 1.6), on Windows, in every launcher VISE runs in. Our plugin sits on the function that makes a view out of a camera
  frame (+0x874E80) and only acts for the call at +0x4A24896. larp launchers redirect that call to widen the view themselves, but go on to the same function
  with the same return address, so both can be there; ours counts from the game's own number (+0xA02CF90) and has the last word.
- VISE takes the hook on this function in the real game (January 1). It then unloaded the plugin: `vise_plugin_info_v1` comes in as zeroes and its `size` has to be
  filled in, else "declared incompatible vise_plugin_info_v1 size 0". Our test had filled it in itself and so missed it. A made-up host has to be as
  strict as the real one: check a changed plugin against VISE's own `offline_core` too.

## Ride of 0.4.4 and the throttle loop of 0.5.0 (January 1)

- "everything feels like 12 o clock and fov works great". The FOV plugin works in the real game. Ridden at height 79, lift 110, sink 17, drop 320, brake 90: the defaults now.
- The gas in that ride: full on the way up, let go between 57 and 79 degrees, then 0.4 to 0.6 to keep it up. Full gas above 55 degrees for 0.6 s once, held by the mod.
- 0.5.0: gas and height decide the loop, the stick does not ("the throttle should be the majority of the weight"). At 15 degrees it takes 0.95 of the gas, at the top 0.55.
- Simulated, full gas until it is over: 1.0 to 1.3 s from 30 degrees, 0.8 from 60, 0.5 from the top; three quarters 0.8 from the top; half never. The spread is the
  stick, back to middle. Without a build-up it was 0.4 s from the top and a blip of 0.15 s looped: too quick to catch.
- Not known: whether the game throws the rider off between 79 and 87 degrees before it can be caught.

## The balance window of 0.5.1 (January 1, 0.5.0 was never ridden)

- The owner wants a window in which the bike feels weightless: a blip up to it, then light feathering, a sliding scale to the loop, rumble on the same scale.
- **Why the front stopped dead off the gas**: what is told is 1.5 x the wanted rate plus a learned part, so at a steady 90 degrees a second the learned part has
  settled near -40, and as soon as the wanted rate drops that pushes the front down. In the ride log of 0.4.4 too: let go at 57 degrees and 93 a second,
  up only 7 more. Now the learned part moves along with the wanted rate, and the front slows by 330 degrees a second per second.
- Simulated, pinned from the ground and let go: at 66 degrees it reaches 75 and sinks out, at 70 to 79 it lands in the window and is still at 73 to 82 after 1.5 s,
  from 81 on it can loop. At 25 to 30 frames a second it lands a few degrees lower and the limit is less sharp.
- Steady gas from 69 degrees: 0.3 holds it just under the window, 0.4 creeps over in 2 s, 0.5 in 1.3, full in 0.5. Blips of 0.35 with a reaction time of 0.2 s keep it at 74 to 84.
- **The brake never came down faster than 58 degrees a second**, however hard it was squeezed: the front may not be aimed more than 16 degrees below where it is. Now it goes by the squeeze alone.

## Ride of 0.5.1 and the fall of 0.6.0 (January 1, 9 wheelies, about 27 frames a second)

- Off the gas with the stick back the front hardly came down: 17 degrees a second was asked, on average -3 to +8 came between 30 and 70 degrees, also at 8 mph.
  The fall was only ever asked through an aim sinking just below the bike. Now it is asked as a rate that grows, with no aim in between.
- Simulated, 60 to 10 degrees off the gas: 0.4 s at 2 mph, 0.55 at 15, 0.75 at 25, 1.3 at 38, the same with the stick back or not. Let go at 72 in the window at 20 mph: coasts to about
  82 and is at 45 to 69 after 1.5 s. The engine is a guess from the gas (up in 0.15 s, down in 0.8): no script can read the real one.
- Steady gas on the way up from low down: 0.1 holds 23 degrees, 0.2 holds 42, 0.3 holds 56. Carried into the window by a blip, 0.2 holds 78 and 0.3 loops after 2 s.
- Six of nine ended "off the bike", four of them at 80 to 85 degrees with little or no gas: the game seems to throw the rider off. `PED::SET_PED_CAN_BE_KNOCKED_OFF_VEHICLE` with 1 (never)
  is now on between 55 and 90 degrees and given back (0) after. Not seen in the game yet whether that is enough.

## Ride of 0.6.0 and the light gas of 0.6.1 (January 1, 7 realistic wheelies)

- Steady gas had two meanings: 0.2 held 40 degrees low down, but in the window it crept up 3 to 5 degrees a second and on into a loop, at any speed. At 89 to 90 degrees 0.12 held
  the front dead still for a second, then it went over: the gas that holds it still went to 0 at 86, and nothing brought it back.
- Now a light gas has its own height in the window (72 to 80) and the front comes back to it. The limit is 0.25 at 79 degrees at up to 10 mph, 0.375 at 40, and less than half of that at 90.
- Simulated, steady gas from 10 to 45 mph: 0.1 to 0.2 stay at 72 to 79 for 22 s, 0.3 loops after about 4.5 s, 0.4 after 3, 0.5 after 1.5. At 25, 30 and 60 frames a second alike.
- The ride log kept the first 450 readings, so how long rides ended was lost. It keeps the last now.

## Ride of 0.6.1 and the chase of 0.7.0 (January 1, one wheelie of 17.7 s, about 16 readings a second)

- Chasing gained nothing: 0.36 to 0.41 of the gas took it from 50 to 78 degrees in 2.4 s and from 10 to 17 mph, which is the limit "Softer Power" set (1 m/s per second and a little).
- Off the gas in the balance it went from 18 to 13 mph in about a second: the game's engine brakes 2 to 3 m/s per second. 0.13 to 0.16 of the gas kept 13 mph and 76 to 77 degrees for 4 s.
- Out of the balance it fell from 70 to 35 degrees in 0.45 s at 13 mph: no time to catch it.
- **The kick**: what is made up for while falling had grown to its limit of 110, and all of it was still there when the gas came back: 120 to 130 degrees a second up from a little gas.
  45 of it now goes as soon as the gas is back, and the rest twice as fast while the front comes up quicker than wanted.
- In real life, held still below the balance a bike has to speed up by g x tan(how far below): 20 degrees is 8 mph a second, 45 is 22. Far too much to play with, so it is a slider (Chase).
- Simulated at 25, 30 and 60 frames a second: a chase gains 2.7 mph a second at 34 degrees on 0.15 of the gas and 6.9 at 56 on 0.3. In the balance 0.12 keeps the speed, none loses 0.9, 0.28 gains 1.8,
  a light brake with some gas loses 4 with the front about where it was. Let fall to 37 degrees and caught with 0.45: back at the top after 1.3 s and 6 mph faster.
- The speed is set with `SET_ENTITY_VELOCITY`, now up as well as down. Known to work for a lift (since 0.2); not known how the tyre takes it for longer.
- 0.7.1: the chase fades evenly up to the window. First try, simulated: 5.8 mph a second at 20 degrees and still 4.6 at 60, as more gas is needed the higher it is held and that gas gave speed too.
  So only gas beyond what holds it counts now: 6.1 at 20 degrees, 5.1 at 31, 4.1 at 45, 3.4 at 60, alike at 25, 30 and 60 frames a second.

## Ride of 0.7.1 and the balance of 0.8.0 (January 1, 18 wheelies, 4,076 readings, up to 24 s long)

- "It does feel alot better". A third of the time was spent at 70 to 80 degrees, another third at 60 to 70.
- **It still sped up in the balance**: at 66 to 80 degrees 0.5 mph a second on 0.05 to 0.2 of the gas, 3 to 4 on 0.2 to 0.4, 6 to 8 on more. Only the chase part ended there, not what the gas gives. Now both do, within 6 degrees.
- **Off the gas it sank 3 to 5 degrees a second at any height from 66 to 84.** Being higher was worth nothing. Now 4 where the balance starts, evenly less to nothing at 90. It did 1 mph a second less speed: kept.
- **A hole in the gas**: at 72 degrees 0.42 of the gas lifted the front at 12 degrees a second, 0.6 at 1 to 5, as the lift of a light gas was taken away above what holds it still and the push that takes over was hardly there yet.
  A simulated rider on blips of 0.6 had the gas or brake on for 62 to 90 % of the time just to stay up, 21 to 48 % without the hole.
- Tried and dropped: adding 40 to the made-up part as the gas goes, against the game's harder pull. After a fast blip it took the front from 76 degrees right over.
- Simulated at 25, 30 and 60 frames a second: hands off from 82 degrees it takes 2 to 3 s to 76 and 1.4 to 2 more to 70, at 10, 20 and 40 mph. A 0.3 squeeze at 84 or 88 puts it at about 75 in half a second, 0.5 at 91 saves it too.
- Five of 18 went over (92 to 105 degrees), four of them without any brake in the whole wheelie; those ended with the rider off the bike at 92 to 100. In the fifth the brake was used at some point, when was not looked at.

## Ride of 0.8.0 and the clutch of 0.9.0 (January 1, 11 wheelies, 3,580 readings, up to 50 s long)

- "Actuallly realllly close now", but the very top a little too hard to loop. In the log: at 78 to 86 degrees 0.2 to 0.5 of the gas did not even hold it, it sank 5 degrees a second. Now what holds it there gets less sooner (a quarter of it at 88), and more than that pushes harder.
- The speed stays: -0.4 to 0 mph a second on up to half the gas from 70 degrees up, 0.8 less off the gas. Most used: 66 to 74 degrees, half the time. 3 of 11 ended over the back, at 90 to 100.
- **The pop of the clutch:** asked for 165 degrees a second it went to 108 degrees: low down the game pulls so hard that it gets half of that, the part that makes up for the pull fills up, and throws the front over at the top, where the pull is gone.
  Asked for 120, slower near its height, and with what is too much taken off at once, it stops at 77 from 10 to 35 mph (simulated, 25 to 60 frames a second).
- **The game's clutch** (build 1.0.2.1): the step of a vehicle's engine works out the clutch, then calls `+0x5199b70` with the gearbox. Before that call `+0x54`, `+0x58` and `+0x60` go to 0 and the byte at `+0x6c` to 1; all three, or the engine does not rev.
  The game closes it again in its own time. Its own brake on X/A opens the same clutch and brakes the wheel too, so that is off while the clutch is on that button.

## Ride of 0.9.1 (January 2, 3,726 readings)

- Speed lost off the gas in the balance: 0.4 to 0.7 mph a second at 20 mph, of 0.9 asked for. The code only held it to that with gas on or the clutch in, and never under the speed it had. Now about 2 at 15 mph, 3 at 30, 4 at 50 at the top, half with a light gas, a quarter with the clutch in (simulated).
- With L1 in and full gas at 14 mph the revs the script counts went to 0.97 and the front stayed at 70 to 75 degrees. The owner heard no engine. The plugin had logged "the clutch is open", so its hook ran.
- L1 was let go four times at 0 revs while the front sank, 69 to 50 degrees: nothing happened, as no revs gave no pop. Letting go after 0.2 s now counts as 0.42 revs up there, less from 76 degrees up, none at 82.
  By the clutch alone it stays up from 22 down to about 8 mph (simulated).
- On the ground L1 was let go at 0.64 revs and 1 mph: under the 1.5 mph it took then.

## Four clips of real riders, and 0.9.3 (January 2)

- Sport bikes at about 13 to 31 mph, two clips filmed from a bike riding alongside with its speedometer (km/h) in the picture. They stay in one gear, so the engine's note follows the speed.
- **The cycle, four times in one clip:** at 55 to 62 degrees the note climbs for 4 to 8 s (1.5 to 2 mph a second; about 5 from 45 to 50 degrees), then the rider takes it past 12, to about 95, and the note drops by 25 to 40 % in about 2 s:
  4 to 7 mph a second, tail or bar on the ground and surely the brake with it. Then 95 to 55 degrees in 1.5 s, and the gas catches it there. Angles are read by eye from the side, to about 5 degrees.
- Another rider feathers it for 20 s and the note stays within 7 %: light gas keeps the speed, slowing down is for the top. It swings up and down every 2 to 4 s.
- **Clutch-ups** show as a spike of about 0.3 s in the engine's note, and the front is at 45 degrees half a second after it leaves 20. It stops at about 55, and the gas takes it on from there. Clutch in on the ground, the note goes to three times as high.
- Hands and feet: a finger or two stay on the lever at the left grip all the time; one foot stays on the right peg at the brake while the other hangs free or stands on the tail. Whether a lever or pedal is pressed cannot be seen at this size.
- The game's own rear brake in the balance, from the ride of 0.9.1 (few readings): 3 to 4 mph a second lost on a light squeeze, 7 to 10 on half. That fits, so it stays.
- So 0.9.3 (simulated, off the gas at the top): 2.9 mph a second at 15 mph, 3.5 at 30, 4.5 at 50. With light gas about 1, with the clutch in 0.6 to 1. First try: the same share for all three; light gas and the clutch then lost speed too. The chase gains 3.0 at 60 degrees instead of 3.4, still more than the real ones.

## Ride of 0.9.3, and 0.10.0 (January 2, 16 wheelies, three bikes)

- **It held itself up.** Off the gas and the brake the front stayed at 88 to 89 degrees for over a second, at 84 to 90 for 2.5 s. The rear brake was used in two wheelies of 16, and a squeeze of 0.64 or more took it from 70 to 86 degrees down to 34 to 46 in 0.3 s.
  Cause: off the gas it came back from everywhere, ever slower up to 90 degrees, and nothing at all there. Numbers could not put that right, the rule had to change.
- **Since 0.10.0 the top is unstable:** nothing at 83 degrees, down below it, over above it, faster the further off. Simulated, the same rider with the same blips of gas, seen a fifth of a second late: with taps of the brake it stays up until it is out of speed (6 to 14 taps),
  without them it loops in 2 to 3.5 s, at 15, 25 and 35 mph and at 25, 30 and 60 fps. Hands off at 81 to 85 degrees: down or over within 2 to 6 s. A tap of 0.25 s from 88 degrees ends at 69 to 85. A steady gas of 0.2 still settles; 0.3 loops after some seconds.
- Tried: carrying a blip on twice as far. Then the first lift looped although the gas was let go in time.
- **The clutch does free the engine.** The dial in the recording: L1 in and full gas, 25 mph, second gear: about 6,700 revs, steady; the same gear and speed off the gas 4,200. Our notes before this said it did not.
  For 2.3 s of that the front stood at 68 to 70 degrees and the speed at 24 to 25 mph. That looked as if nothing was pulled in.
- `VEHICLE::GET_VEHICLE_ENVEFF_SCALE` gives the engine's revs a minute, whatever its name says (VISE's notes). Last number of each log reading now. Not seen in the game yet.

## Ride of 0.10.0, and 0.11.0 (January 2, 30 wheelies, 5,040 readings)

- **Rumble:** 4 s in all above 81 degrees, where it began; the loops went through that in about a second. But 2 s at 86 to 90 in one go were not felt either, while a crash was: the game's native most likely does not reach the pad.
  So the plugin runs the motors itself. PlayStation pads over Bluetooth are left out: that report would switch how the pad talks to everybody else.
- **Clutch in the air:** L1 and full gas at 12 mph, revs 2,700 to 2,900, tied to the wheel; on the ground 12,700 to 13,700. Up there we set the speed nearly every frame, on the ground never; one stretch in the air without it went to 7,900.
- **The owner's gas was a switch:** 115 blips above 40 degrees, 82 of them at 0.8 or more, 0.18 s long (median), each good for 10 to 20 degrees and more; light gas in 14 % of the readings. The recording's engine note is all spikes, a real rider's goes up and down in waves of seconds.
- **The brake:** full for half a second took it from 89 to 44 degrees and from 9 to 5 mph.
- Lifts to 60 degrees: 0.45 to 0.8 s with the clutch, 0.55 to 0.7 s without. The same, which is wrong.
- **A fifth clip of a real rider** (28 s, one gear by the sound of it): the note doubles in about 3 s with the front low, 35 to 50 degrees, and halves in about 4.5 s with it high. In between it is held within some 10 % for 6 s.
- So 0.11.0 (simulated): power-up to 60 degrees 1.4 s at 12 to 20 mph, 2.3 s from 2 mph, clutch-up 0.8 s. From 62 to 45 degrees off the gas 1.2 s. The same blip of 0.18 s lifts it by 3 to 7 degrees. A full tap of 0.15 s costs 7 to 8 degrees from 62, half a second 31.
  Steady gas: 0.10 holds 36 degrees, 0.15 47, 0.20 57, 0.30 66; 0.40 loops after 3 to 4 s. Chase 1.8 to 4.4 mph a second; off the gas behind the balance point it loses 4 to 6. At 78 degrees a gas of 0.2 loops in 0.8 s with the full rumble on. The same rider loops without the brake and stays up with it.

## Ride of 0.11.0, and 0.12.0 (January 2, 21 wheelies)

- **It did run on after letting off,** by our own code: below the balance point nothing held it to losing speed, and the pop of the clutch went on pushing for half a second without gas (0.2 to 0.4 mph gained). Above it lost 1.7 mph a second at 60 to 70 degrees, 2.4 at 70 to 80, 4 above.
- **Full gas in the chase gained 19 mph a second,** the game's engine and ours together; a real rider 7. Every blip of the owner's put 2 mph on top.
- **Looping took a second of full gas** from 57 degrees. Off the gas the front stopped within a tenth of a second wherever it was.
- The clutch in the air: 13,700 revs for 1.2 s, 1.2 mph a second lost. So it was our setting of the speed that held the engine.
- So 0.12.0 (simulated): off the gas 62 to 45 degrees in 1.5 s, then it drops; 62 to 70 hardly moves (2 to 3 degrees in 2 s). Hands off at 81 to 83 it is back down after 10 s. Full gas loops from 60 degrees in 0.6 s. Steady 0.10 to 0.30 settles, 0.40 loops after 3 to 4 s, 0.50 after 2.
  Clutch-up: full gas kept on loops in 0.8 s; on 0.50 to 0.80 of the gas it stands between 54 and 80 degrees after 1.5 s. Clutch in at 68 degrees and 15 mph: 8 s and 37 m before it is down at 50.
- Tried: a harder push (130 degrees a second instead of 95) and letting the front carry on twice as far. Then a power-up let off at 60 degrees looped, which nobody could have saved.
- With the clutch in and the engine revved nothing slows it behind the balance point but the game's own roll, as setting the speed would take the revs away.

## The crash on 0.2 and 0.8.0

- Null read at `+0x311ea1` and `+0x311eb4`, a few instructions apart, with the same calls above it: one of the game's drawing threads on a texture that is not there. No mod or VISE code in it; what `vise.log` calls the stage is only what VISE did last.
- In the minute before the second one the launcher's guard had to put the game's list of textures to load together again 2, 24, 83 and 199 times. It says so in four play logs in all, two of them with this crash.
- On 0.8.0 the owner was on the 636 in a livery of our making, and is sure it is those: the 636 crashed in the shop too while scrolling through them (December 31, at other places in the game's texture loading). Which bike it was on 0.2 is not known. Not proven. It belongs to the launcher's repository, not here.
