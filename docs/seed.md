# Letter Plinko: seed brief for a standalone game

Source: prototype in [PR 4](https://github.com/CharcoalStyles/Literary-Cannon/pull/4) (branch `claude/project-thread-dm3jzh`): `assets/plinko/engine.js` (~300 lines, no DOM), `assets/plinko/index.html`, bots in `tools/plinko/`. Everything under "As built" is from that code. Everything under "Recommendations" is opinion. Human feel is untested; only bots have played it.

## 1. The pitch

Physics plinko where the pegs or balls carry letters, and you turn what the physics gives you into words. Skill goes into aiming or dropping, then you finish with a word-spelling decision. The prototype's useful insight is that the physics is **deterministic**, so the game can show an exact ghost path. How far ahead you can see is a tuning knob and a natural upgrade.

## 2. As built

### Shared engine
- Fixed-step physics at 240 Hz, gravity 900, restitution 0.5 to 0.66, ball vs capsule collisions (pegs are zero-length capsules, slot walls are long ones). Seeded RNG (mulberry32), so every run is reproducible.
- `trace()` clones the world and simulates a shot with the same steps the real shot uses. That is the ghost path, and it can stop after N bounces.
- Letters: Scrabble-style values (a=1 … q,z=10) and English-frequency weights.
- Word score = sum of letter values × length multiplier. Multipliers by length: 2 → 0.5, 3 → 1, 4 → 1.5, 5 → 2, 6 → 3, 7+ → 4. Minimum word length is 3.
- Dictionary: the Scrabble list from the Literary Cannon repo (`assets/data/words.json`), as a `Set`.
- A battle is a number of pages (turns) against a score target. Reach the target in time and you win.

### Mode A: Ricochet
- 560×660 board with 34 random lettered pegs, regenerated each page from a seed. Vowels get a 1.5× weight boost.
- Aim a cannon at the top and fire a ball at speed 560. The first time the ball touches a peg, that peg's letter is added to a **tape**. Hitting the same peg again is only a bounce.
- You pick a word from the tape left to right, skipping letters if you want. Adjacent tape letters multiply the score: `base × lenMult × (1 + adjacent/(len-1))`, up to ×2.
- 2 balls per page, 5 pages, target 200. You can stop early once the tape has 3 or more letters.
- Default ghost path: 2 bounces.

### Mode B: Drop-rack
- 9 slots at the bottom, 5 rows of staggered pegs. The player holds a 7-tile rack drawn from a bag with a frequency-weighted shuffle.
- Pick a tile and an x position, then drop it. It lands in a slot, and a tile that lands on an occupied slot replaces it. You get 3 mid-fall **nudges** per page (a sideways velocity kick of 130).
- **Fire** finds the best dictionary word in any contiguous run of filled slots. Those slots clear and the rest stay for the next page. Score is `base × lenMult`.
- 5 pages, target 60. Default ghost path: 3 bounces.

### What the bots showed (20 seeded battles per row; bots never use nudges)
| Mode | Random bot | Greedy bot (full ghost path) |
|---|---|---|
| A Ricochet | 0% wins | 100% wins |
| B Drop-rack | 0% wins | 45% wins |

- Both modes reward skill, since random play never wins. A is too easy once the player has the full ghost path. B is a real puzzle.
- B's landing slot is very sensitive to the drop x. With a short ghost path it is close to luck. With the full path it becomes a planning puzzle.
- The Scrabble list lets bots spell words like "ajog" and "juju". Human players will find common words and probably score lower.
- Greedy B play leaves some passes (turns with no valid word), which suggests slot width, the rack size or the bag distribution still needs tuning.

### Open design questions from the prototype
1. Should the word come from the **path** (A) or from the **landing cluster** (B)? B reads as word-building. A reads as Peglin with letters.
2. How much ghost path is the default, and is more of it an upgrade?
3. Do leftover letters persist between pages (B does) or reset?
4. In A, should the tape be any subsequence, or contiguous runs only? Subsequence is very lenient.
5. How should long words be rewarded compared with high-value letters? Currently both stack, so Q/Z/J words dominate.

## 3. Tech and mobile porting

- The engine is plain JS with no DOM, and it runs in both browser and node. It is also deterministic and small. That is a good base: the port is mostly a renderer and input layer.
- Plain JS is a good fit for mobile. The cheapest route to the Play Store is to keep the JS and wrap it: **Capacitor** (or a TWA/PWA wrapper) around a canvas page. A rewrite in Godot or Unity is possible but unnecessary at this size.
- Things to fix before shipping:
  - Frame-rate independence. `update(dt)` already steps at a fixed DT, but cap the number of steps per frame to avoid spiral-of-death stalls on slow devices.
  - Touch input: drag-to-aim with the ghost path as live feedback. Replace nudge buttons with a swipe or tap zone on each side of the screen.
  - Cross-device determinism: JS floating point is consistent enough for the ghost path to match the real shot on the same device. Do not rely on it for cross-device replays or shared daily seeds without testing. `Math.imul` and the integer RNG are safe. Float physics could drift across engines in rare cases.
  - Layout: the boards are fixed 560×660 and 504×640. Portrait phones need a scaled canvas and larger tap targets for the tape and rack.
  - Audio, haptics and juice are missing entirely. This kind of game lives on feel, so budget real time for them.
- Dictionary data (`words.json`) needs a size check and likely a packed trie or sorted list for mobile load time.

## 4. Recommendations for a lean standalone

### Single best mode: Drop-rack, with the Ricochet "tape" idea dropped
- It has the clearest loop (choose tile, choose x, watch, spell), the best skill ceiling and the best bot data. It also stays a puzzle, not a reflex test.
- Ricochet is more arcade-like and reads as a Peglin clone. Fold it in later as a bonus round or alternate board only if the core is working.
- Open to change: if early human play finds drop-rack fiddly, run Ricochet's aim-and-shoot as the fallback.

### MVP feature list (target: a few weeks of spare time)
1. One board, one mode (drop-rack), portrait, one-thumb play.
2. Drag to set drop x, with a live ghost path. Default ghost length short, so reading it is a skill.
3. Tap a tile to select it, release to drop. A nudge swipe zone.
4. Fire button, clearly scored word readout, and an animated clear.
5. A run structure: a series of battles with rising targets, each with 5 pages (see hooks below). Lose a battle and the run ends.
6. Local best score and run history. No accounts, no server.
7. Settings: sound, haptics, colour-blind-safe tile palette, reduced motion.
8. A cleaned, common-word dictionary (see risks).
Out of MVP: daily challenge, leaderboards, cosmetic shop, multiple boards, any online features.

### Progression and roguelite hooks
Cheap to build because the engine already has the knobs:
- **Ghost path length** as a relic. Start with 1 bounce, upgrade to full path. This is the signature hook.
- **Peg-board mutators**: bumper pegs, sticky pegs, a gap in a wall, a slot-width upgrade. Offered between battles in a pick-one-of-three.
- **Tile modifiers**: gold tiles (×2 letter), wildcard tile, "heavy" tile that falls straighter, "bouncy" tile with higher restitution.
- **Nudge economy**: more nudges, stronger nudges, or nudge that can also pull back.
- **Word scoring relics**: bonus for words of a given length, bonus for vowel-less words, repeated-letter bonus, bonus for placing letters in neighbouring slots.
- **Rack control**: bigger rack, one free swap per page, keep tiles across battles.
- Meta progression can stay out of v1. If wanted, a simple unlock list (new relics added to the pool) is enough.

### Theme-neutral naming ideas
Avoid anything tied to Literary Cannon. Candidates: **Wordfall**, **Lettersplash**, **Pegword**, **Clackle**, **Tumblewords**, **Spellfall**, **Plinkword**, **Cascade of Letters**. Check the Play Store, app stores and trademark databases before attaching to one, since several common word-game names are taken.

## 5. Risks for a Play Store release

- **Scope creep.** The biggest risk is turning a small physics-word toy into a full roguelite. Pick the MVP list above and cut anything else. Set a hard stop date.
- **Dictionary and licensing.** The prototype uses a Scrabble list. Word lists like TWL, SOWPODS/Collins are commercially licensed, and Collins in particular is actively enforced. Before shipping, use a clearly open list (for example ENABLE, public-domain, or a permissively licensed list such as SCOWL/Wordnik-derived). Verify the licence of the exact file, and filter slurs and obscure words. This matters for player experience too: obscure Scrabble words feel unfair in a casual game.
- **Fun is unproven.** Only bots have played it. Put it in front of 5 to 10 people with a phone-sized build before investing in polish. Watch whether the ghost path feels powerful or tedious.
- **Balance.** B's greedy win rate (45%) means a human would likely land around 20 to 60%. Target scores need tuning on real play. Q/Z/J dominance needs a cap or a smarter value table.
- **Physics feel on devices.** Peg collisions, stuck balls (the engine has a kick fix) and frame drops need testing on a low-end Android phone. Determinism across devices should be tested if you plan shared seeds.
- **Store requirements.** Play Console developer account (one-time fee), privacy policy URL, content rating questionnaire, data safety form, target SDK level requirements, and a closed test period for new personal accounts (recent Play policy requires testers for a minimum time before production, so check current rules early). I have not verified the current numbers, so check Google's docs.
- **Monetization** is your call. The design is friendly to a paid-once or a rewarded-ad-for-extra-nudge model. Ads add SDK, privacy and consent work.
- **Discoverability.** Word games are a crowded category. The physics ghost-path hook is the differentiator, so lead with it in screenshots and the store listing.

## 6. Suggested first steps in the new project
1. Copy `assets/plinko/engine.js`, `assets/plinko/index.html` and `tools/plinko/` as the starting point. Add this brief as `docs/seed.md`.
2. Swap the dictionary for an open-licensed one and re-run `tools/plinko/sim.js` for a baseline.
3. Build the portrait touch UI for drop-rack, with a live ghost path.
4. Playtest by hand with a few people. Decide: keep drop-rack, or return to Ricochet.
5. Add the run structure and 5 to 8 relics. Then juice, then store prep.
