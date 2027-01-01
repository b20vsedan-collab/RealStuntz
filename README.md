# RealStuntz

Mod For Stunting in Games. Right now: motorcycle wheelies for GTA VI's story mode (PC, build 1.0.2.1), a script for
[VISE](https://github.com/letilav0/VISE).

**0.2.0 is the second test build. What it changes has not been seen in the game yet.**

| Control | What it does |
|---|---|
| Stick back + gas | Lifts the front. How far back you hold it sets the height |
| Steady gas | Holds it there |
| A burst of gas with the stick all the way back | Tips it over |
| Stick back, no gas | It sits at the balance point (about 11 o'clock) while it rolls out, and comes down once nearly stopped. A dirt bike sinks: bounce the gas |
| Stick let go | The front drops |
| Brake | The front comes down, harder the longer you hold it |
| Stick left / right | Steers and leans with the front up |
| F7 | First person: the game's own, switched by the SqueeGTA launcher |
| F3, or RealStuntz on the Mods page | Settings and the test sliders |

Keyboard: Ctrl + W lifts, W is gas, S brakes, A and D steer, Shift pushes the front down.

From 45 to 65 mph the help fades, and above that the bike is the game's. Motorcycles only. It leaves the bike alone while
Twelve O'Clock is on: only one of them can turn it.

## Playing a test build

It comes with the SqueeGTA launcher's Alpha version: Update + reload, and RealStuntz on the Mods tab. Without the launcher: copy what is in
`scripts` into the `scripts` folder next to `vise.ini`, and turn Twelve O'Clock off.

## Giving out a change

Change and test it here, then copy `scripts/realstuntz.luau` and `scripts/lib/realstuntz_balance.luau` into `scripts/mods/realstuntz` of the
launcher's repository, on its branch `alpha` only, and push.

## Working on it

- `scripts/lib/realstuntz_balance.luau`: how a wheelie behaves. Only numbers, no game.
- `scripts/realstuntz.luau`: reads the bike and the pad, turns the bike, settings, ride log.
- `docs/plan.md`: the plan and what the clips showed.

Tests, with VISE's own offline runner (`vise-mod-test`, built from VISE with `-DVISE_BUILD_LUAU_PLUGIN=ON`):

```bash
python3 path/to/VISE/scripts/vise-manage.py test scripts --tests tests --runner path/to/vise-mod-test
```

The ride log goes to `vise.log` once the front is down: `RS start`, lines of readings, ten a second, and `RS end` with what every script cost in
milliseconds a frame. A reading: time, phase (u up, o over), angle, turning rate | what the game takes off: pitch, yaw | mph, speeding up (m/s per
second) | stick back, gas, brake, steer | lean, heading, which way it rolls against where it points | rear wheel on the ground.

Other mods can call `vise.exports.call("realstuntz.state")`: `riding`, `up`, `phase`, `angle`, `speed`, `time`.
