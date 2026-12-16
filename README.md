# Letter Plinko

Drop lettered tiles through a peg board, then spell words from where they land.

## Features

- Physics plinko with lettered tiles and an exact ghost path (the physics is deterministic).
- Spell words from runs of filled slots.

## How to play

- [Click here to play](https://charcoalstyles.github.io/letter-plinko/)

## Project layout

- `source/plinko/`: the deterministic engine, ported from the JS prototype (`tools/plinko/engine.js`). No Flixel imports, so it runs headless and in tests.
  - `Rng.hx`: mulberry32 seeded RNG (bit-identical to the JS one).
  - `World.hx`: fixed-step ball vs capsule physics (pegs are zero-length capsules, slot walls are long ones).
  - `Engine.hx`: 240 Hz step constant and `FixedStep`, which carries leftover frame time and caps steps per frame (16) to avoid spiral-of-death stalls.
  - `Trace.hx`: `Trace.shot()`, the ghost path. It clones the world and runs the same steps the real shot will, optionally stopping after N bounces and replaying nudges.
  - `Letters.hx`: letter values, frequency weights, length multipliers and word scoring.
  - `DropRack.hx` / `Ricochet.hx`: the two prototype game modes.
  - `Dict.hx`: word lookup.
- `source/states/PlayState.hx`: the playable Ricochet screen. Each round is a collect phase (drag to aim with a live 2-bounce ghost path, fine-tune with the < > buttons, press Fire) and then a word phase (board locked; spell words from the letter bar in left-to-right order, Shuffle the bar up to 3 times, Submit each one, its letters leave and the rest close up; Finish shows the round score).
- `source/states/DropRackState.hx`: the Drop-rack screen (drag to aim, release to drop, tap a side to nudge, Fire/Pass).
- `docs/seed.md`: the design brief.
- `tools/plinko/engine.js`, `tools/golden.js`: the original JS engine and the script that turns its output into `tests/GoldenData.hx`.

## Tests

The engine tests need only Haxe (no Flixel):

```sh
haxe test.hxml                                          # interpreter
haxe test-js.hxml && node export/tests/tests.js         # JS, same as HTML5
haxe test-cpp.hxml && ./export/tests/cpp/TestMain       # C++, same as Android (needs hxcpp)
```

They check that the port is bit-identical to the JS prototype (RNG, boards, ghost paths) and that the ghost path matches the real shot exactly, at any frame rate, with per-frame step caps, and with nudges.

## Building

```sh
haxelib install lime 8.2.2 && haxelib install openfl 9.4.1 && haxelib install flixel 6.1.2 && haxelib install flixel-addons 3.3.2
haxelib git csHxUtils https://github.com/CharcoalStyles/csHxUtils.git
haxelib run lime test html5
haxelib run lime build android -debug   # needs the Android SDK, NDK r21e and JDK 17 set up with `lime setup android`
```

CI (`.github/workflows/build.yml`) runs the engine tests and builds HTML5 and an Android debug APK on every push and pull request.
