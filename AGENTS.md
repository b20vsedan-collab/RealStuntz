# RealStuntz: read this first

For any AI or person working on this repository. It holds the goal, the rules, the roadmap and where things stand.
**Update it in the same commit as every push** (see "Every push"). If it and the code disagree, the code is right: fix this file.

## Where things stand

- **Version:** 0.4.4 (January 1, 2027). On RealStuntz `main` and on the launcher's `alpha`; the launcher's tests passed on the owner's PC.
- **Working on:** build 1, the basics. With the wheel up it has to act like the mod Twelve O'Clock.
- **Waiting for:** the owner's first ride of 0.4.4 (the FOV plugin now starts). It passes the offline tests and has **not been ridden in the game yet**. 0.4.0: "feels way better, really close to
  12 o clock", but it still pulled to the left.
- **Open questions for the owner:** do their own slider values feel natural (then they become the defaults: height 79, lift 110, float 17, drop 320,
  brake 90)? Did the bike throw them off at 79 to 83 degrees, or did they get off?
- **Next step:** read the owner's feedback and the ride log, and fix what differs from Twelve O'Clock. Nothing new before the basics feel right.

| Part | State |
|---|---|
| Lift, height by stick, hold, float, drop, brake, steering, swerve, gentler power | 0.4.0 ridden: really close to Twelve O'Clock |
| Steady pull to the left | Taken away in 0.4.1, not ridden yet |
| First person FOV on our settings page, any launcher, every vehicle | Our own VISE plugin. In the real game it reached the camera function, but VISE unloaded it over a field left empty: fixed in 0.4.4 and started in VISE's real core. **The wider view itself is not seen in the game yet** |
| Settings page (F3), test sliders, ride log | The page and log worked in the game; the owner turned several up in 0.4.0 |
| First person on F4 (the game's own) | Confirmed by the owner on 0.4.0 |
| Smooth frame rate | Confirmed by the owner on 0.3.0 |
| Plug for add-ons (StuntzMode poses) | Written and tested offline; StuntzMode does not use it yet |
| Crash seen once on 0.2 | Cause unknown, not seen since |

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

1. **Base (now, 0.x):** acts like Twelve O'Clock with the wheel up. Done when the owner says it feels right. Then the test sliders go and the numbers
   are fixed in the code.
2. **Skill:** clutch-up (hold L1, rev with R2, let go of L1: the pop shoots the front up), loops that come easier with a rear brake save, balance and
   dirt bike behaviour as above, rumble, death wobble. L1 must then not bring up the gun or the weapon wheel, also with the front down while on the gas.
3. **Players:** time, distance and best runs per bike, a settings page for players, button remapping.
4. **Later, no order yet:** StuntzMode's poses on our plug, public release, weaving, tail scrape, quads and bicycles, a crew riding along.

Notes for these:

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
- As little compiled code as possible: one plugin, `plugins/realstuntz_fov.asi`, for the one thing scripts cannot do. Its source and build are in `plugin/`.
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
- Work on a branch of your own. When something is done and the owner should test or see it, push it to RealStuntz `main` too (their standing yes, January 1, 2027).
  Tests pass first, fast-forward only, never force. No pull request unless the owner asks.
- Test builds go out through the SqueeGTA launcher's `alpha` branch only. Never to its `beta` or `rtx3080-baseline` (Stable, others play on it) without the
  owner's clear yes.

## How it is built

| File | What it does |
|---|---|
| `scripts/realstuntz.luau` | Reads bike and controls, turns the bike, settings page, ride log, first person, the plug |
| `scripts/lib/realstuntz_balance.luau` | How a wheelie behaves. Numbers in, turning rates out, no game calls |
| `plugin/realstuntz_fov.cpp`, `plugin/test_plugin.cpp`, `plugin/build.sh` | The FOV plugin, its test and how both are built (MinGW-w64, Wine) |
| `plugins/realstuntz_fov.asi` | The plugin as built: what players put into VISE's `plugins` folder |
| `tests/balance.test.luau` | Rides the balance part on a simulated bike made from the ride logs |
| `tests/script.test.luau`, `tests/view.test.luau` | The whole script against a fake game |
| `tests/check_docs.py` | Fails when this file or the README is behind the version in the code |
| `docs/findings.md` | What was measured and what did not work. Read it before changing how the bike is turned |
| `README.md` | Controls, installing, the ride log's format, the plug for add-ons |

Keys: **F3** settings, **F4** first person, horn + steer swerves. The SqueeGTA launcher takes F2 and F5 to F12, so F7 is not ours.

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
  wheelies ended "off the bike" at 79 to 83 degrees: thrown off or got off, the log cannot tell. Ask.
- Stutter with VISE can come from script files dated in the future, which VISE reads again four times a second. The launcher corrects the dates at Play.

## Every push

1. Change `VERSION` in `scripts/realstuntz.luau` when the mod itself changed.
2. Run the tests (command in the README; `plugin/build.sh` too when the plugin changed) and `python3 tests/check_docs.py`. All have to pass.
3. Update this file: "Where things stand", the roadmap if something moved, a line in "History". New measurements go into `docs/findings.md`.
4. Commit, push your RealStuntz branch, then bring RealStuntz `main` up to it (`git push origin HEAD:main`).
5. For a test build: copy the two files from `scripts` and the one from `plugins` into `scripts/mods/realstuntz` of the launcher's repository, on `alpha`, and update its
   AGENTS.md there. Merge its Stable branch (`rtx3080-baseline`) first. If that conflicts, stop, show the owner what
   clashes and go on only with their yes; never push conflict markers. Run its tests, then push.
6. Tell the owner what changed, what to try, and what has not been seen in the game.

## History

| Version | What changed | What the owner found |
|---|---|---|
| 0.4.4 | The FOV plugin starts: 0.4.2 and 0.4.3 left the size of its info empty | Not ridden yet |
| 0.4.3 | The FOV is for cars and every other vehicle too | Not ridden |
| 0.4.2 | First person FOV works in every launcher, by a VISE plugin of our own, motorcycles only | "First Person FOV needs realstuntz_fov.asi": VISE had unloaded it. Wanted it in cars too |
| 0.4.1 | Learns away the steady pull to the left; first person FOV, in the SqueeGTA launcher only | Not ridden. The FOV had to work for VODKA and larp too |
| 0.4.0 | Balance and steering written anew to act like Twelve O'Clock; swerve; top at 78 degrees | Way better, really close to Twelve O'Clock; still pulls left; F4 works |
| 0.3.1, 0.3.2 | The game's clock, no learned lean, steering near the top | Not ridden |
| 0.3.0 | No answer to single tugs, no heading correction, F4, the plug for add-ons | Smooth, no crash, but yanked hard to the left |
| 0.2.0 | Makes up for the game's pull, sits at a balance point, the game's own first person | Bobbed, ran off to both sides, choppy, one crash |
| 0.1 | Lift, drop, brake, loop, settings, ride log, a camera of its own | Good lift; would not hold, pulled left, bad camera |
