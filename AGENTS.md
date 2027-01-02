# RealStuntz: read this first

For any AI or person working on this repository. It holds the goal, the rules, the roadmap and where things stand.
**Update it in the same commit as every push** (see "Every push"). If it and the code disagree, the code is right: fix this file.

## Where things stand

- **Version:** 0.12.0 (January 2, 2027). On RealStuntz `claude/adoring-galileo-e4yp3d` and on the launcher's `alpha`. RealStuntz `main` is at 0.7.1 (see "Git").
- **Working on:** build 2, the skill, in the default (realistic) ride. Build 1 is done and kept as **Easy Mode**, off by default.
- **Waiting for:** the owner's first ride of 0.12.0. It passes the offline tests and has **not been ridden in the game yet**. Loop clips of real riders are still wanted.
- **Open questions for the owner:** Do the zones sit right now (chase, weightless, slowing down, 12)? Is looping easy enough, and is a clutch-up on part of the gas safe enough? Does it roll far enough with the clutch in?
- **Next step:** tune the teeter totter on sport bikes from their ride. Then a tuning of its own per kind of bike, dirt bikes first.

| Part | State |
|---|---|
| Lift, height by stick, hold, float, drop, brake, steering, swerve, gentler power | Before 0.5: confirmed by the owner on 0.4.4: feels like Twelve O'Clock |
| Rear brake by pressure, stick does not work against it | Confirmed by the owner on 0.5.1 |
| Balance window, loop by the gas, rumble | Ridden on 0.5.1: "starting to feel nice"; still being tuned |
| Once up the gas sets the height; off the gas it falls, harder the slower the bike and the engine, whatever the stick does | Ridden on 0.6.0: "feeling really good", "not quite there" |
| A steady light gas settles in the balance, more of it needed at speed | In the log of the 0.6.1 ride: 0.13 to 0.16 of the gas held 76 to 77 degrees for 4 s |
| Chase and balance: speed gained below the balance, kept in it; catching it with the gas; the brake saves a loop; help up to 75 to 95 mph | Ridden on 0.7.1: "does feel alot better". Still gained speed in the balance |
| No drive in the balance; off the gas it comes back the slower the higher; more gas lifts it there; a dab of the brake at the edge | Ridden on 0.8.0: "realllly close now". The very top a little too hard to loop |
| The clutch: rolls, cuts a loop, pops the front up; letting go catches a fall | Ridden on 0.9.3: with it in, the front hung still at 68 to 70 degrees at full gas, "weird". Comes down since 0.10.0, **not ridden yet** |
| The engine revs with the clutch in, in the air too | **Confirmed on 0.11.0:** "clutch and rev bom works"; 13,700 revs in the air. Setting the bike's speed is what held it: never do that while the engine is revved with the clutch in |
| It slows down in the balance | Ridden on 0.9.3: "didnt feel much different" |
| The teeter totter, a balance point at 83 degrees | Ridden on 0.10.0: far too high, no rumble felt before a loop, a tap of LT slams it down, gas throws it back up. "its clooose but it still needs that last polish" |
| Balance point with the forks level (66 degrees), softer gas and brake, a gentle roll-down | Ridden on 0.11.0: "closer but still slightly off", "all the zones are just slightly off somehow"; looping was too hard |
| **Zones by the owner's words:** chase, weightless around 66, slowing down up to 12, over from there; off the gas it never gains speed | New in 0.12.0, **not ridden yet** |
| **Power-up on all of the gas only; a wild clutch-up on full gas, one that settles on part of it; looping easier** | New in 0.12.0, **not ridden yet** |
| **Clutch in on one wheel: only momentum, and it hangs around the balance point** | New in 0.12.0, **not ridden yet** |
| Rumble from just past the balance point, all it has at the edge, by our plugin (USB PlayStation pads, XInput pads); else the game's native | 0.11.0: the plugin reached the owner's pad, "the rumble before the loop is better" |
| The clutch-up from the ground | Ridden on 0.10.0: "the way it was working actually looks really good" |
| The game may not throw the rider off between 55 and 99 degrees | Since 0.6.0; on 0.7.1 nobody came off below 92 degrees |
| Easy Mode: the ride of 0.4.4 in a file of its own, a switch on the Ride page | Confirmed by the owner on 0.6.0: "still feels like 12 oclock" |
| Keyboard: the gas key builds up | New in 0.5.0, not ridden yet |
| Steady pull to the left | Taken away in 0.4.1; on 0.4.4 the owner had no complaint |
| First person FOV on our settings page, every vehicle | Our own VISE plugin. Confirmed by the owner on 0.4.4, in the SqueeGTA launcher; **not tried in VODKA or larp yet** |
| Settings page (F3), test sliders, ride log | The page and log worked in the game; the owner turned several up in 0.4.0 |
| First person on F4 (the game's own) | Confirmed by the owner on 0.4.0 |
| Smooth frame rate | Confirmed by the owner on 0.3.0 |
| StuntzMode's poses on our plug, in both rides | New in 0.6.0, loads offline, **poses not seen in the game yet**. In the SqueeGTA launcher only: its files live there |
| Crash on 0.2 and again on 0.8.0 | The same place, on one of the game's drawing threads, no mod code in it. On 0.8.0 the owner was on the 636 in a livery of our making and blames that; which bike it was on 0.2 is not known. **Likely cause found and put right on the owner's PC on January 2**, in the launcher's repository: our livery pictures lay in blocks four times as large as any of the game's. Not seen in the game yet |

## What it is

Motorcycle wheelies for GTA VI's story mode on PC (game build 1.0.2.1): a Luau script mod for [VISE](https://github.com/letilav0/VISE).
Two script files, and one small compiled VISE plugin for the first person FOV; the wheelies work without it. For free roam, not for missions.

## The goal

As realistic as possible, yet fun and a challenge: hard at first, easy once you have learned it. Long term, a full stunt riding mod.

In the owner's words: "1:1 is fine for version 1, we dont need to go ham on realism until the basic mechanisms are in place." So first a base that
simply works as well as Twelve O'Clock, then the realism on top.

How it should feel in the end:

- **Sport bike:** one smooth roll-on. It shoots up to 10 or 11 o'clock, catches its balance there and slows down by itself unless there is gas.
- **Dirt bike:** less power. The gas has to be bounced to keep it up.
- **Loops:** as fast as in real life.
- **First person:** the game's own camera, never one of ours. Its FOV can be set on our settings page (the owner asked, January 1) and has to work in
  every launcher and in cars too ("120 fov in the car was sick"); theirs is 120.

## Roadmap

1. **Base (done, 0.4.4):** acts like Twelve O'Clock with the wheel up. The owner's slider values are the defaults. The test sliders stay until build 2 is tuned. Since 0.6.0 it is Easy Mode.
2. **Skill (now, 0.9):** loops by the gas and a balance window (0.5.1), height by the gas and the fall off it (0.6.0), chase and balance speeds and the rear brake save (0.7.0), clutch and clutch-up (0.9.0), rev bombs, balance and
   dirt bike behaviour as above, death wobble. Whatever button the clutch gets must not do its normal job then, also with the front down while on the gas.
   Then **each kind of bike its own tuning** (the owner, January 2: "right now our tuning is how sport bikes work"), once sport bikes are right: sport and naked sport bikes together, dirt bikes (less power, mostly
   2-strokes, the gas has to be bounced), cruisers, tourers. On 0.9.3 a dirt bike "feels unnatural".
3. **Players:** time, distance and best runs per bike, a settings page for players, button remapping.
4. **Later, no order yet:** StuntzMode's poses on our plug, public release, weaving, tail scrape, quads and bicycles, a crew riding along.

Notes for these:

- **Loops, the owner's rules:** full gas with the wheel up loops every time; the trigger counts by how far it is pulled; the higher the front, the bigger the
  window; the stick hardly matters, "the throttle should be the majority of the weight".
- **Balance, the owner's rules:** near the top a window in which the front is nearly weightless; a quick blip gets it there, feathering at low gas keeps it there.
  A sliding scale: the closer to the top, the easier too much gas takes it over. The rumble follows the same scale.
- **Height, the owner's rules (0.5.1 ride):** stick back and gas, or the clutch-up, only *start* a wheelie. Once the front is up the throttle controls how high it is.
  Without throttle it must not float, also with the stick held back: it falls, faster the slower the mph and the engine speed, on a sliding scale; at 2 mph "it should just go to the ground".
- **Easy Mode, the owner's wish:** the build that "felt and acted exactly like 12 o clock" (0.4.4) as a profile, with StuntzMode on it. Off by default. Do not tune it.
- **Speed, the owner's rule (0.6.0 ride):** a steady throttle of about 20% to go forward must not end in a loop just because the speed picks up.
- **Chase and balance, the owner's explanation (0.6.1 ride), the model to follow:** the engine does all the lifting. From about 9:30 to 11 o'clock the rider *chases*: it takes
  gas to stay up, and the bike always gains speed and cannot be slowed without coming down. From about 11 to 12 it is balanced: it rolls on at the speed it had, and gas and brake choose the speed.
  Out of the balance it falls slowly and can be caught with the gas, which is a chase again. "its not that stuff is too hard or too easy currently, its that its slightly unaccurate".
- **Speed in the chase, the owner's rule (January 2):** most low down, evenly less on the way up, still a little at the start of the balance, "or at least enough to keep momentum
  at slower speeds". Clock times they give are rough: "use the zones you picked in the code". So it goes by the window.
- **In the balance, the owner's rules (0.7.1 ride):** "balance point and further is no acceleration at all"; a rider in control holds it at all speeds. Off the gas it comes back the slower the further up, evenly.
  Right at the edge he teeters: throttle, off the throttle, maybe a touch of the rear brake, "only depressed enough to slightly lower the bike back into the safety of the chase zone".
- **The teeter totter, the owner's rules (0.9.3 ride), the heart of it:** "riders using the gas to get to 12 and then tapping the brake to not loop". "95+% of the time riders are actively utilizing their rear brake regardless of pose"; with amazing control of gas and LT it may go without.
  It is a balance *point*: "there are some points in there where i can just stay up at 12 and roll without looping". "its all about control". The strongest rumble the pad has at the border of looping: tap the brake or it loops, in place of what a rider feels. The gas has to be fine enough to bob with.
- **Where the balance point is, the owner's rules (0.10.0 ride), these win over older numbers:** "when the front forks of the sport bike are parallel to the horizon/ground that is balance point. 12 o clock is when the bike should be 'slowing down' from being behind the weightless point".
  "that deep into the balance point any little touch on the throttle should loop because it should be getting 'rolled out' to lower down or the brake is being pressed". Forks are raked by about 24 degrees, so that is about 66.
- **Smooth, the owner's rules (0.10.0 ride):** rolling out lower is gradual all the way, it must not slam at 10 to 10:30, and there has to be a way to catch it without panic gas that launches it to 12. "it should be a smooth balance back and forth, gas, break, and then allow a 'chase' to gain speed, and past balance point to 'slow' and 'roll'".
  A quick tap of the brake must not slam it. Gas: "id be bareeeely touching it in order to actually chase the wheelie and gain more speed".
- **Power-up and clutch-up, the owner's rules (0.10.0 ride):** the quick lift is the clutch-up's alone, the standard way up. The engine alone is slow, above all from a stop: full gas at low speed in a low gear, then chase it up. Experts do it as a flex.
- **The zones off the gas, the owner's rules (0.11.0 ride), the newest word on all of this:** never accelerating. "i should either be rolling in the weightless zone, slowing down in the balance point zone, or falling slowly down from under balance point to like 930, gradually until it then slams down".
  12 o'clock is not the balance point but "basically the 'maximum' a bike goes before looping".
- **Clutch in on one wheel, the owner's rules (0.11.0 ride):** "the bike rolls with no engine or brake to stop it or accelerate it, its just momentum"; how it slows goes by the zone. At the top of the balance that is not enough to bring it down: "people can find the perfect balance point pull the clutch in on and roll pretttty far". At all speeds.
- **Going up, the owner's rules (0.11.0 ride):** a power-up "should only happen if the throttle is at 100%"; once it is up in the chase they let off to have the fine gas. Clutch-up on 100%: "a violent fast wheelie up with high risk of loop"; on about 40 to 80% it goes up and "slows you down into balance point".
- **Looping "should be 'easier' so that when stunts are pulled off and we know it was skill".** On 0.11.0: "i feel like i have to try to loop".
- **Rolling in the balance, the owner's rules (0.9.1 ride):** "the bike still rolls forward to fast like its under engine load still". Weightless you "just roll with momentum"; clutch in, you keep rolling at the balance, and as it starts to fall from slowing down you let the clutch go to keep it up. At medium speed and up "getting the bike up to 12 and rolling is how you slow down". How long it stays up there is right.
- **What real riders do (the owner's clips, January 2):** they gain speed slowly at 55 to 62 degrees, take it up past 12, lose about a third of the speed there in some 2 s, come down and catch it with the gas. "bikes can be slowed down, sped up, at the riders control based on throttle, balance point, teeter totering, rear brake, and clutch work".
  Those who stand on the seat have a second rear brake lever on the left grip: that hand is not always the clutch.
- **Loop save:** "the way you save a loop is the rear brake" (the owner, January 2). Before that they wanted none. In since 0.7.0: a hard squeeze up to 99 degrees.
- **Rear brake:** LT, by pressure like the gas, and it cancels the stick held back.
- **Clutch (0.9.0).** **On L1/LB (the owner, January 2: "yes its L1"; this ends the "not L1" of January 1).** What the game has there, the gun and the weapon wheel, is off the whole time on a motorcycle and "only disabled when youre sitting on a bike": in a car L1 has to pull the gun. No least speed, also from a stop (0.9.2). On January 2: "lets start clutch control integration"; clutch in, the bike rolls "with momentum instead of acceleration and that should also be able to help control the top of the wheelie".
- **Clutch-up:** clutch in with the front down, revs build with R2, let go: the pop lifts the front by how high the revs were.
  The owner: it usually takes the bike straight to about the balance, from 10 to 35 mph; really hard from 60, and over at 100.
  Little revs only hop, full revs loop if the gas stays on. No native opens the clutch, so our plugin does, in every launcher. Without it the ride is the same and the engine stays quiet.
- StuntzMode (the owner's own pose mod, in the launcher's repository) already has a rev bomb on L1. Build on that, do not make it twice.
- Loop speed needs real clips. **Remind the owner to look for loop clips when video references are gathered.**

## Rules

**Code**

- All code here is our own. Twelve O'Clock is "all rights reserved": its behaviour and methods may be looked at (the owner said so), its code is never
  copied. Do not open Knee Down's script: its licence is unknown.
- 0.4.0 follows Twelve O'Clock's behaviour and strengths closely. **Before a public release** look at that again, and choose a licence: none is chosen yet.
- It must work in any launcher that runs VISE. Keys are our own; never lean on one launcher's keys or features.
- **Players on VODKA, larp and every other launcher count exactly as much as the owner.** The owner, on a FOV setting that only worked in their launcher: "that
  shit is NOT going to help vodka and larp users". If something works in one launcher only, it is not done. No exceptions: what a script cannot do goes
  into our own small VISE plugin, not into a launcher.
- As little compiled code as possible: one plugin, `plugins/realstuntz_fov.asi`, for what scripts cannot do: the FOV, the game's clutch and the pad's motors. Its source and build are in `plugin/`.
- It must cost next to nothing: about 0.25 ms a frame now. On foot or in a car it only looks around four times a second.
- Players get no sliders for the feel. Sliders are for testing.

**Working with the owner**

- The owner rides and reports; you build. Their time is the scarce thing: **no rounds of guess and test.** Look at how it has been solved before, try it
  on the simulated bike, and only then ask for a ride.
- Short, plain answers. A short numbered list of what to try. Say clearly what has not been seen in the game.
- Ride notes name the version: a ride may have been on an older one than you just pushed. `vise.log` says which ("RealStuntz 0.4.1 | ready").
- This repository is public: no names, e-mail addresses, paths of anyone's PC, keys or tokens.

**Git**

- Two repositories are in play. **Name the repository with every branch** when talking to the owner: "RealStuntz `main`", "launcher `alpha`" (their wish).
- Work on a branch of your own. **Do not push to `main`, in either repository, without a yes for that push** (the owner, January 2: "stop pushing the damn app to main
  youre making alpha fckin useless"; their standing yes of January 1 is over). Tests pass first, fast-forward only, never force. No pull request unless the owner asks.
- **RealStuntz is on the launcher's Alpha alone.** Its files used to stay behind in the mods' folder after a switch to Stable and ran there too; since January 2 the switch
  takes them out. A new file of ours has to go into that list as well (`$script:sqAlphaFiles` in the launcher's Versions.ps1).
- Test builds go out through the SqueeGTA launcher's `alpha` branch only. Never to its `beta` or `rtx3080-baseline` (Stable, others play on it) without the
  owner's clear yes.

## How it is built

| File | What it does |
|---|---|
| `scripts/realstuntz.luau` | Reads bike and controls, turns the bike, settings page, ride log, first person, the plug |
| `scripts/lib/realstuntz_balance.luau` | How a wheelie behaves in the realistic ride. Numbers in, turning rates out, no game calls |
| `scripts/lib/realstuntz_easy.luau` | The same for Easy Mode: the balance of 0.4.4 with the owner's numbers. Done, leave it alone |
| `plugin/realstuntz_fov.cpp`, `plugin/test_plugin.cpp`, `plugin/build.sh` | The plugin (FOV, clutch and rumble), its test and how both are built (MinGW-w64, Wine) |
| `plugins/realstuntz_fov.asi` | The plugin as built: what players put into VISE's `plugins` folder |
| `tests/balance.test.luau`, `tests/easy.test.luau` | Ride the two balance parts on a simulated bike made from the ride logs |
| `tests/script.test.luau`, `tests/view.test.luau` | The whole script against a fake game |
| `tests/check_docs.py` | Fails when this file or the README is behind the version in the code |
| `docs/findings.md` | What was measured and what did not work. Read it before changing how the bike is turned |
| `README.md` | Controls, installing, the ride log's format, the plug for add-ons |

Keys: **F3** settings, **F4** first person, horn + steer swerves, L1/LB or Space the clutch. The SqueeGTA launcher takes F2 and F5 to F12, so F7 is not ours.

## What to know before touching the ride

- The bike is turned with `SET_ENTITY_ANGULAR_VELOCITY` in **world axes**, every frame. The game pulls the front down against it all the time, with a
  hard tug every few frames. Do not answer single tugs: that made it bob (0.2).
- Time steps by the game's clock (`GET_GAME_TIMER`), not by VISE's frame time.
- **Near the top, leaning and turning are mixed**: what is told as lean comes out as turning the other way. Never steer it back to a heading there (0.2
  ran off to both sides) and never learn a lean correction (0.3.0 yanked hard to one side). With the stick in the middle calm the
  turning, and learn at most a small steady correction of the turning rate (0.4.1: 12 degrees a second, about 7 needed).
- **FOV:** the plugin hooks the game function that makes each picture's view (1.0.2.1 only, checked by the build's stamp) and changes the main picture only. It starts
  from the game's own number, so a launcher that widens the view too does not add up with ours. 120 means what it means in the larp launchers' option.
  The script tells it the width with the event `realstuntz.fov` twice a second; silent for 1.5 s and the view goes back.
- `IS_ENTITY_IN_AIR` is false while on the rear wheel.
- A sport bike threw its rider off by itself somewhere between 79 and 87 degrees in 0.1. 0.4.0 holds at 78. With it set to 79 and Lift at 110, five of 39
  wheelies ended "off the bike" at 79 to 83 degrees, and on 0.5.1 six of nine, four of them at 80 to 85. 0.6.0 tells the game not to knock the rider off up there.
- Stutter with VISE can come from script files dated in the future, which VISE reads again four times a second. The launcher corrects the dates at Play.

## Every push

1. Change `VERSION` in `scripts/realstuntz.luau` when the mod itself changed.
2. Run the tests (command in the README; `plugin/build.sh` too when the plugin changed) and `python3 tests/check_docs.py`. All have to pass.
3. Update this file: "Where things stand", the roadmap if something moved, a line in "History". New measurements go into `docs/findings.md`.
4. Commit and push your RealStuntz branch. Not `main`, unless the owner says so for that push.
5. For a test build: copy the three files from `scripts` and the one from `plugins` into `scripts/mods/realstuntz` of the launcher's repository, on `alpha`, and update its
   AGENTS.md there. Merge its Stable branch (`rtx3080-baseline`) first. If that conflicts, stop, show the owner what
   clashes and go on only with their yes; never push conflict markers. Run its tests, then push.
6. Tell the owner what changed, what to try, and what has not been seen in the game.

## History

| Version | What changed | What the owner found |
|---|---|---|
| 0.12.0 | Zones by the owner's words; off the gas it never gains speed, and full gas gains a third less; power-up on full gas only; wild or settled clutch-ups by the gas; easier to loop; clutch in it rolls on its momentum and hangs at the balance point | Not ridden yet |
| 0.11.0 | The balance point is where the forks are level, and behind it it slows down and any gas takes it over; slow power-ups, quick clutch-ups; soft gas, brake and roll-down; rumble by our plugin with a test button; nothing of ours holds the engine with the clutch in | "Closer but still slightly off". L1 revs in the air, the rumble is better. Runs on after letting off; partial gas lifts it; has to try to loop |
| 0.10.0 | The teeter totter: a balance point, over it loops without a tap of LT, under it it falls; gas carries it further; taps are finer; full rumble at the edge; the clutch in no longer holds the front | No rumble before it loops; L1 in the air does not rev; every lift is as quick as a clutch-up; brake and gas too touchy, slams at 10 to 10:30. The clutch-up "looks really good" |
| 0.9.3 | From clips of real riders: off the gas it slows harder the nearer the top, and the chase gains less just below the balance | "Didnt feel or look much different"; should have to tap the brake and loop without; a dirt bike feels unnatural |
| 0.9.2 | Slows down in the balance; letting go of L1 catches a fall; pops from a stop too; the plugin is asked until it answers, and the log tells | Not ridden yet |
| 0.9.1 | The clutch is on L1, and L1's gun and weapon wheel are off on a motorcycle only | L1 "just doesnt engage the clutch to rev bomb"; still rolls too fast in the balance, but stays up the right time |
| 0.9.0 | The clutch, on X/A: in, it only rolls and a loop that began is cut; let go with revs up, it pops the front up. A little easier to loop at the very top | Not ridden yet |
| 0.8.0 | No acceleration in the balance; off the gas the slower down the higher it is, still at the edge; no more hole in the gas there; a finer brake, and half a squeeze saves it just past the edge | "Actuallly realllly close now"; the very top should loop a little easier. The game crashed once |
| 0.7.1 | The chase gains most low down and evenly less the higher; gas that holds the front up gives no speed of its own | "Does feel alot better". Too much speed gained at the top, and has to rev to keep it up there |
| 0.7.0 | Holding it up below the balance gains speed, the balance keeps it; slow fall out of the balance; no kick back on the gas; brake saves a loop; help to 75 mph | Not ridden |
| 0.6.1 | Light gas settles in the balance instead of creeping over, more needed at speed; the ride log keeps the last 15 s | Slows to a stop in the air, never gains speed in a chase, gas too twitchy at the balance. "Slightly unaccurate", not too hard or easy |
| 0.6.0 | The gas sets the height once it is up, off the gas it falls by speed and engine; Easy Mode is 0.4.4; StuntzMode plugged in; not thrown off in the balance | "Feeling really good actually, not QUITE there"; Easy Mode is right, off "opens the skill gap"; steady 20% gas loops once speed picks up |
| 0.5.1 | A weightless window near the top, blips carry the front on, rumble near the loop, LT is a rear brake by pressure, no brake save | "Starting to feel nice", the brake is good. Floats without gas; wants the gas to set the height, and 0.4.4 back as Easy Mode |
| 0.5.0 | Too much gas loops, by gas and height; the brake saves it; the owner's numbers are the defaults | Not ridden |
| 0.4.4 | The FOV plugin starts: 0.4.2 and 0.4.3 left the size of its info empty | "Everything feels like 12 o clock and fov works great" |
| 0.4.3 | The FOV is for cars and every other vehicle too | Not ridden |
| 0.4.2 | First person FOV works in every launcher, by a VISE plugin of our own, motorcycles only | "First Person FOV needs realstuntz_fov.asi": VISE had unloaded it. Wanted it in cars too |
| 0.4.1 | Learns away the steady pull to the left; first person FOV, in the SqueeGTA launcher only | Not ridden. The FOV had to work for VODKA and larp too |
| 0.4.0 | Balance and steering written anew to act like Twelve O'Clock; swerve; top at 78 degrees | Way better, really close to Twelve O'Clock; still pulls left; F4 works |
| 0.3.1, 0.3.2 | The game's clock, no learned lean, steering near the top | Not ridden |
| 0.3.0 | No answer to single tugs, no heading correction, F4, the plug for add-ons | Smooth, no crash, but yanked hard to the left |
| 0.2.0 | Makes up for the game's pull, sits at a balance point, the game's own first person | Bobbed, ran off to both sides, choppy, one crash |
| 0.1 | Lift, drop, brake, loop, settings, ride log, a camera of its own | Good lift; would not hold, pulled left, bad camera |
