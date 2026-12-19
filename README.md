# Letter Plinko

Drop lettered tiles through a peg board, then spell words from where they land.

## Features

- Roguelite runs: 5 acts of 4 boards. Reach each board's target in 3 rounds, then pick 1 of 3 upgrade cards. Miss a target and you lose a life (3 to start). Board 4 of each act is a boss with a rule change: beat it for a relic, lose and the run ends. After act 5 you can carry on into endless. Coins buy a 2nd or 3rd card from a pick, level-ups of upgrades you own, a lost life back, more cards in a pick, or a reroll. Each upgrade has its own price by power, and every coin purchase adds 3 to the next. The run saves after every board.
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
- `source/states/PickState.hx`: after a board. Shows how it went and the coins it paid, then two tabs. PICK: upgrade cards (the first is free, a 2nd and 3rd cost coins, FREEZE keeps one for the next pick) or relics after a boss, with coin buttons for +1 card, reroll and +1 life. YOUR UPGRADES: every upgrade owned, with coins to level it up.
- `source/states/subStates/RoundSummarySubState.hx`: the round's words and score.
- `source/states/subStates/HowToPlaySubState.hx`: rules and scoring, shown on the first game and from the menus.
- `source/entities/`: `Peg` and `Ball` (`FlxNapeSprite`s), `AimGuide` (the ghost path), `PegInfo` (the tapped peg's info box), `Rack` (the collected letters, a `FlxTypedGroup` of `LetterTile`s), `LengthLadder` (the length bonus table) and `BigButton` (a finger-sized `FlxButton`).
- `source/utils/Run.hx`: the run: acts, boards, lives, targets (50 x 2.2 per act x 1.5 per board, the boss x1.3 on board 3), coins and prices, card levels and what they add up to, the pending pick, and saving to and loading from JSON. Plain Haxe, unit tested.
- `source/utils/Cards.hx`: the upgrade cards (letters, vowels, word length rows, special pegs, more pegs), their levels and top levels, and how a pick's cards are drawn.
- `source/utils/Bosses.hx`: the boss rules (board, word and letter rules) and their target changes. Board rules are applied in `PlayState.startRound`, word rules in `WordSubState`.
- `source/utils/Specials.hx`: the special pegs (letter and word multipliers, gold, extra ball, bomb, bumper, multiball): names, colours and how their tiles score.
- `source/utils/Relics.hx`: the twelve relics (passive, run-long), offered after each boss. Scoring relics are applied in `WordSubState.scoreSelected`, the rest where they act (`PlayState`, `Run`).
- `source/utils/Rules.hx`: every tuning number (target score, rounds, shots, peg count, speeds, bounciness, nudge size).
- `source/utils/Letters.hx` and `assets/data/letters.json`: letter points, pick weights and word scoring.
- `source/utils/Sfx.hx`: sound effects. `source/sfxr/`: sfxr (vendored from [jobf/sfxr-hx](https://github.com/jobf/sfxr-hx)), the peg-note settings in `PegTone.hx` (16 notes of C major pentatonic, C4 to C7, 6 variants each), the other sounds' settings in `SfxBank.hx` (tap, untap, button, fire, invalid, shuffle, word, round), and `SynthSound.hx`, which turns synthesized samples into a `Sound` on HTML5 and native. `source/utils/Bests.hx`: best score, best word and the first-launch flag, in an `FlxSave`.
- `source/utils/GlobalState.hx`: a Flixel plugin that loads the dictionary and letters once, and saves and loads the run.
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

### Run logs and versions

Pause, then **Export Run Log** to copy out a JSON record of the run (every shot, word, score, pick, boss and relic), stamped with the game version and commit. See [docs/run-log.md](docs/run-log.md). Bump the version in `Project.xml` when the rules change.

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

Debug builds have cheat keys for testing the run: T tops the board score up to its target, C adds 50 coins, P puts one of every special peg in the pool and re-deals the board, R gives every relic (Heavy Ball, Steady Hand and Spare Ball start next board), B jumps to this act's boss with the next boss rule.

CI (`.github/workflows/build.yml`) runs the unit tests and builds HTML5 and an Android debug APK on every push and pull request.
