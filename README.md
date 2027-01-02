# RealStuntz

Mod For Stunting in Games. Right now: motorcycle wheelies for GTA VI's story mode (PC, build 1.0.2.1), a script for
[VISE](https://github.com/letilav0/VISE).

**0.12.0 is a test build. The realistic ride is the default and is still being tuned: this version has not been
ridden in the game yet. Easy Mode, on the settings page, rides like Twelve O'Clock.**

| Control | What it does |
|---|---|
| Stick back + full gas | A power-up: the engine alone lifts it, in about a second and a half at low speed. It takes all of the gas; once the front is past half past nine a little is enough. The clutch is quicker |
| Gas with the front up | Sets the height: a little gas a little up, half the trigger or more right to the top. The stick no longer matters |
| Gas near the top | The balance point is where the forks are level with the ground (66 degrees). A light steady gas holds the front anywhere up to there. Behind it a touch of gas soon takes it over backwards, wherever the stick is. Full gas always loops |
| Speed | Below the balance point you chase it: it takes a light gas, and the bike gains speed, most low down and less the higher it is. Behind it nothing drives it: it rolls and slows down, more the higher. Off the gas it never gains speed |
| Rolling out lower | Off the gas around the balance point the front weighs nothing and hardly moves. Below it falls slowly and gathers way down to half past nine, and from there it drops. A light gas catches it, and you chase it back up |
| Off the gas behind the balance point | Nearly up to 12 o'clock it rolls back down by itself, slowly. Further over it loops unless you tap the rear brake |
| Rumble | Starts behind the balance point, harder and harder, and all the pad has at the edge. Can be switched off; Test Rumble on our settings page tries it |
| No gas | It falls, also with the stick held back: the slower the bike and the engine, the harder. At walking pace straight to the ground |
| Clutch (L1 / LB, Space on a keyboard; another button on our settings page) | Hold it and the gas only revs the engine: the bike rolls on with the speed it has. With the front up it cuts a loop that is starting, and below the window the front falls. On L1 the gun and the weapon wheel are off while you sit on a motorcycle (not in Easy Mode, there only with the front up); in a car and on foot L1 is the game's |
| Let go of the clutch with the revs up | Pops the front up. On half to four fifths of the gas it settles around the balance point; on full gas it is thrown up fast and goes over unless you let off or brake in time. Little revs are a hop. Hard from 60 mph, nothing at 100 |
| Stick forward | Pushes it down |
| Brake (LT) | The rear brake: a tap only lowers the front a little and saves it from looping, held it brings it down, also with the stick held back |
| Stick left / right | Steers and leans with the front up |
| Horn + stick left / right | Swerves |
| F4, or First Person on our settings page | The game's own first person, on and off. Needs no particular launcher |
| First Person FOV on our settings page | How wide first person is in any vehicle, cars too, in any launcher. Needs `realstuntz_fov.asi` (below) |
| F3, or RealStuntz on the Mods page | Settings and the test sliders |

**Easy Mode** (off by default): the stick sets the height up to 79 degrees, gas never loops it, stick back without gas floats it down, hands off drops it.

Keyboard: Ctrl + W lifts, W is gas (held it builds up, tap it to hold a wheelie), S brakes, A and D steer, Shift pushes the front down.

A wheelie starts below 60 mph. From 75 to 95 mph the help fades, and above that the bike is the game's. Motorcycles only. It leaves the bike alone while
Twelve O'Clock is on: only one of them can turn it.

## Playing a test build

It comes with the SqueeGTA launcher's Alpha version: Update + reload, and RealStuntz on the Mods tab. In VODKA, larp or any
other launcher with [VISE](https://github.com/letilav0/VISE): copy what is in `scripts` into the `scripts` folder next to `vise.ini`, and
`plugins/realstuntz_fov.asi` into the `plugins` folder there. Turn Twelve O'Clock off and start the game again.

The plugin is for First Person FOV, for the engine to rev with the clutch in and for the rumble (PlayStation pads on a cable, and Xbox pads; others get what the game gives them); without it the rest works the same. It is a small program file, so an antivirus may ask about it: its source is in
`plugin`. Windows and game build 1.0.2.1 only; on anything else it does nothing.

## Giving out a change

Change and test it here, then copy `scripts/realstuntz.luau`, the two files in `scripts/lib` and `plugins/realstuntz_fov.asi` into `scripts/mods/realstuntz` of the
launcher's repository, on its branch `alpha` only, and push.

## Working on it

- `scripts/lib/realstuntz_balance.luau`: how a wheelie behaves. Only numbers, no game. `realstuntz_easy.luau` is the same for Easy Mode.
- `scripts/realstuntz.luau`: reads the bike and the pad, turns the bike, settings, ride log.
- `plugin`: the source of the plugin: FOV, clutch and rumble. `plugin/build.sh path/to/VISE` builds and tests it (MinGW-w64, and Wine on Linux).
- `AGENTS.md`: goals, rules, roadmap and where things stand. Read it first; updated with every push.
- `docs/findings.md`: what clips and ride logs showed, and what did not work.

Tests, with VISE's own offline runner (`vise-mod-test`, built from VISE with `-DVISE_BUILD_LUAU_PLUGIN=ON`):

```bash
python3 path/to/VISE/scripts/vise-manage.py test scripts --tests tests --runner path/to/vise-mod-test
```

The ride log goes to `vise.log` once the front is down: `RS start`, lines of readings, up to 30 a second, and `RS end` with what every script cost in
milliseconds a frame. A reading: time | angle, where it
should be, rate, rate told, what is made up for | turning told and done, lean rate told and done, steady pull made up for | mph | stick back, gas, brake, steer | lean, heading,
way it travels against where it points | rear wheel on the ground, s: swerving, how hard the gas pushes it over (0 to 1), the revs while the clutch is in, the engine's real revs a minute.

Other mods can pick the FOV with `vise.exports.call("realstuntz.set_fov", 110)` (80 to 130, 0 for the game's own) and switch Easy Mode with `vise.exports.call("realstuntz.set_easy", true)`, and call `vise.exports.call("realstuntz.state")`: `easy`, `riding`, `up`, `phase`, `angle`, `speed`, `time`.

## Plugging in an add-on (the StuntzMode poses)

A script of its own can read the state above. One that has to see the same frame as the ride goes in as `scripts/lib/realstuntz_addon.luau`: a table with

- `tick(dt, now)`: every frame. `now` has `bike` (the vehicle), `riding`, `up`, `phase`, `angle`, `slope`, `speed` (m/s), `time`, `hold` (the
  balance point) and `menu` (a settings page is open). Returning `{ gas = 0.5 }` holds the front as with that gas, for a clutch held in.
- `rows(UI)`: rows for a tab of its own on our settings page, named `name`.
- `reset()`: when the script stops.

Without the file nothing changes, and an add-on that fails is switched off while the ride goes on.
