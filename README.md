# Letter Plinko

Drop lettered tiles through a peg board, then spell words from where they land.

## Features

- Runs of stages: reach each stage's target score in 5 rounds (50, 80, 125, 200, 300), earn coins, and spend them in the shop between stages. After stage 5 it's endless.
- Peggle-style shots through lettered pegs, with a dotted ghost path that shows exactly where the next 2 bounces go. Its dots start flowing along the path a quarter second after you stop aiming.
- Spell words from the letters you hit, in any order. Several words a round; shuffle as often as you like.
- The word you're building shows its score worked out live: letter points added up, times the length bonus.
- Sound effects, all synthesized with sfxr when the game starts, with 6 slightly different takes of each, a How to Play screen on the first game, and saved best score and best word.

## How to play

- [Click here to play](https://charcoalstyles.github.io/letter-plinko/)

## Project layout

A normal HaxeFlixel project: states, substates and entities, with Nape (through flixel-addons) for the physics.

- `source/states/PlayState.hx`: the game. A round starts in the collect phase: swipe left and right on the board to turn the cannon (relative, so lift and swipe again to go further), fine-tune with the < > buttons, press FIRE. Tapping a peg opens `PegInfo`, a box with its letter, points and what it does. The first touch of each peg adds its letter to the rack; touched pegs fade out and are destroyed after the shot. After the last shot (or DONE) it opens the word phase.
- `source/states/subStates/WordSubState.hx`: the word phase, over the locked board. Tap letters in any order (the word is in tap order), SUBMIT, SHUFFLE, FINISH. Shows the score breakdown and the length bonus ladder.
- `source/states/ShopState.hx`: between stages. Pays out the stage-clear coins, then sells three special pegs, letter and length level-ups, consumables, a relic (all different each visit) and board upgrades (+4 pegs, +1 shot, +1 round).
- `source/states/subStates/RoundSummarySubState.hx`: the round's words and score.
- `source/states/subStates/HowToPlaySubState.hx`: rules and scoring, shown on the first game and from the menus.
- `source/entities/`: `Peg` and `Ball` (`FlxNapeSprite`s), `AimGuide` (the ghost path), `PegInfo` (the tapped peg's info box), `Rack` (the collected letters, a `FlxTypedGroup` of `LetterTile`s), `LengthLadder` (the length bonus table) and `BigButton` (a finger-sized `FlxButton`).
- `source/utils/Run.hx`: the run: stage targets (and the endless ramp), coins and their payouts, upgrades and prices. Plain Haxe, unit tested.
- `source/utils/Specials.hx`: the special pegs (letter and word multipliers, gold, extra ball, bomb, bumper, multiball): names, prices, shop weights, colours and how their tiles score.
- `source/utils/Items.hx`: consumables (used from buttons by the pause button while aiming) and the letter and length level-up offers. Level-ups are applied through `Letters.bonus` and `Letters.lengthLevels`.
- `source/utils/Relics.hx`: the ten relics (passive, run-long). The shop offers one a visit. Scoring relics are applied in `WordSubState.scoreSelected`, the rest where they act (`PlayState`, `ShopState`, `Run.buyRelic`).
- `source/utils/Rules.hx`: every tuning number (target score, rounds, shots, peg count, speeds, bounciness, nudge size).
- `source/utils/Letters.hx` and `assets/data/letters.json`: letter points, pick weights and word scoring.
- `source/utils/Sfx.hx`: sound effects. `source/sfxr/`: sfxr (vendored from [jobf/sfxr-hx](https://github.com/jobf/sfxr-hx)), the peg-note settings in `PegTone.hx` (16 notes of C major pentatonic, C4 to C7, 6 variants each), the other sounds' settings in `SfxBank.hx` (tap, untap, button, fire, invalid, shuffle, word, round), and `SynthSound.hx`, which turns synthesized samples into a `Sound` on HTML5 and native. `source/utils/Bests.hx`: best score, best word and the first-launch flag, in an `FlxSave`.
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

### Fonts

The game uses two PixelType fonts (JustaDev101), Hearth Grand for text and a lightly edited Hearth Bold for the letters on pegs and tiles. The licence lets you embed them in a build but not redistribute the TTFs, so `assets/fonts/*.ttf` is git-ignored. Put `PixelType-HearthGrand.ttf` and `PixelType-HearthBold-Custom.ttf` there to build locally. CI writes them from the repository secrets `FONT_HEARTH_GRAND_B64` and `FONT_HEARTH_BOLD_CUSTOM_B64` (`base64 -w0 file.ttf`) with `tools/add-fonts.sh`. The small numbers on tiles use the Hearth Bold again, at its native 8 px. Without the two secrets a build still works, in Flixel's default font. The font is only registered if the file exists at build time.

### Before pushing: play it in a browser

Build a debug HTML5 version and play a normal game (both shots, a word, FINISH, through to the end of round 5) to make sure nothing crashes. `tools/playtest/` drives the game with Playwright:

```sh
haxelib run lime build html5 -debug
python3 -m http.server 8099 -d export/html5/bin &
node tools/playtest/server.js &        # opens the game in headless Chromium, listens on :9300
tools/playtest/c.sh tap x=270 y=505    # taps in game pixels (540x960); also drag, wait, key, shot n=name, errs
tools/playtest/c.sh errs               # any page errors so far (should be empty)
```

Screenshots go to `$SHOTS` (default `/tmp`).

Debug builds have cheat keys for testing the run: T tops the stage score up to its target, C adds 50 coins, P puts one of every special peg in the pool and re-deals the board, R gives every relic (Heavy Ball and Steady Hand start next stage).

CI (`.github/workflows/build.yml`) runs the unit tests and builds HTML5 and an Android debug APK on every push and pull request.
