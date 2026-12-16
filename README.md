# Letter Plinko

Drop lettered tiles through a peg board, then spell words from where they land.

## Features

- Peggle-style shots through lettered pegs, with a dotted ghost path that shows exactly where the next 2 bounces go.
- Spell words from the letters you hit. Several words a round, 3 shuffles a round.

## How to play

- [Click here to play](https://charcoalstyles.github.io/letter-plinko/)

## Project layout

A normal HaxeFlixel project: states, substates and entities, with Nape (through flixel-addons) for the physics.

- `source/states/PlayState.hx`: the game. A round starts in the collect phase: drag on the board to aim, fine-tune with the < > buttons, press FIRE. The first touch of each peg adds its letter to the tape; touched pegs fade out after the shot. After the last shot (or DONE) it opens the word phase.
- `source/states/subStates/WordSubState.hx`: the word phase, over the locked board. Tap letters (a word reads left to right, skipping is fine), SUBMIT, SHUFFLE (3 a round), FINISH.
- `source/states/subStates/RoundSummarySubState.hx`: the round's words and score.
- `source/entities/`: `Peg` and `Ball` (`FlxNapeSprite`s), `AimGuide` (the ghost path), `Tape` (the letter bar, a `FlxTypedGroup` of `LetterTile`s) and `BigButton` (a finger-sized `FlxButton`).
- `source/utils/Rules.hx`: every tuning number (target score, rounds, shots, peg count, speeds, bounciness, nudge size).
- `source/utils/Letters.hx` and `assets/data/letters.json`: letter points, pick weights and word scoring.
- `source/utils/GlobalState.hx`: a Flixel plugin that loads the dictionary and letters once.
- `source/words/WordList.hx`: the dictionary loader.
- `docs/seed.md`: the design brief. `tools/plinko/`: the original JS prototype and its balancing bots, kept for reference.

### The ghost path

`AimGuide` copies the board's static Nape bodies into a scratch space and flies a fresh ball body through it with the same step size and iterations as `FlxNapeSpace`. `Ball.fire()` uses a fresh body built the same way, so the guide matches the real shot step for step. Keep both going through `Ball.makeBody()` if you change the ball.

## Tests

```sh
haxe tests/test.hxml   # dictionary and scoring, plain Haxe
```

## Building

```sh
haxelib install lime 8.2.2 && haxelib install openfl 9.4.1 && haxelib install flixel 6.1.2 && haxelib install flixel-addons 3.3.2 && haxelib install nape-haxe4 2.0.22
haxelib git csHxUtils https://github.com/CharcoalStyles/csHxUtils.git
haxelib run lime test html5
haxelib run lime build android -debug   # needs the Android SDK, NDK r21e and JDK 17 set up with `lime setup android`
```

CI (`.github/workflows/build.yml`) runs the unit tests and builds HTML5 and an Android debug APK on every push and pull request.
