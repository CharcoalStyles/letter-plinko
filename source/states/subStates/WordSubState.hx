package states.subStates;

import entities.BigButton;
import entities.LengthLadder;
import entities.Rack;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import states.PlayState;
import utils.Bests;
import utils.GlobalState;
import utils.Letters;
import utils.Rules;
import utils.Run;
import utils.Relics;
import utils.Specials;
import utils.Sfx;

typedef PlayedWord =
{
	var word:String;
	var score:Int;
}

/**
 * The word phase, opened over the locked board. Tap rack letters in any order to spell a
 * word, SUBMIT to score it; its letters leave the rack, so a round can make several words.
 * The word being built is shown with its score worked out step by step. SHUFFLE mixes the
 * rack (as often as you like). FINISH adds the round to the score, shows
 * `RoundSummarySubState`, then closes this.
 */
class WordSubState extends FlxSubState
{
	static inline var C_OK = 0xff8be07a;
	static inline var C_BAD = 0xffe08b7a;

	/** Most played words listed before the list is cut short. */
	static inline var LIST_MAX = 7;

	public var roundWords(default, null):Array<PlayedWord> = [];
	public var roundTotal(default, null) = 0;

	/** Coins earned by gold tiles this round. */
	var goldCoins = 0;

	var play:PlayState;
	var rack:Rack;
	var globalState:GlobalState;
	var letters:Letters;
	var round:Int;

	var wordsText:FlxText;
	var totalText:FlxText;
	var shownTotal = 0.0;
	var totalTween:FlxTween;

	var wordText:FlxText;
	var pointsText:FlxText;
	var multText:FlxText;
	var ladder:LengthLadder;

	var clearButton:BigButton;
	var shuffleButton:BigButton;
	var submitButton:BigButton;
	var finishButton:BigButton;

	public function new(play:PlayState, round:Int)
	{
		super();
		this.play = play;
		this.round = round;
		rack = play.rack;
	}

	override public function create()
	{
		super.create();
		globalState = FlxG.plugins.get(GlobalState);
		letters = globalState.letters;

		var x = PlayState.BOARD_X, y = PlayState.BOARD_Y, w = PlayState.BOARD_W, h = PlayState.BOARD_H;
		var dim = new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), 0xe0101218);
		dim.alpha = 0;
		FlxTween.tween(dim, {alpha: 1}, 0.25);
		add(dim);

		wordsText = new FlxText(x, y + 16, w, "", 20);
		wordsText.alignment = CENTER;
		add(wordsText);

		wordText = new FlxText(x, y + 262, w, "", 36);
		wordText.alignment = CENTER;
		add(wordText);
		pointsText = new FlxText(x + 10, y + 314, w - 20, "", 18);
		pointsText.alignment = CENTER;
		add(pointsText);
		multText = new FlxText(x + 10, y + 344, w - 20, "", 18);
		multText.alignment = CENTER;
		add(multText);
		var lengthLabel = new FlxText(x, y + 392, w, "LENGTH BONUS (LETTERS IN THE WORD)", 14);
		lengthLabel.alignment = CENTER;
		lengthLabel.color = PlayState.C_DIM;
		add(lengthLabel);
		add(ladder = new LengthLadder(x + 16, y + 414, w - 32, letters));

		totalText = new FlxText(x, y + h - 60, w, "", 30);
		totalText.alignment = CENTER;
		totalText.color = C_OK;
		add(totalText);

		add(new BigButton(x + w - 48, y + 8, 40, 40, "?", () -> openSubState(new HowToPlaySubState()), 20));
		// the play state's pause button doesn't update while this is open, so put one on top of it
		var p = play.pauseButton;
		add(new BigButton(p.x, p.y, p.width, p.height, "II", openPause, 20));

		var bw = (w - 12 * 3) / 4, bh = 64.0, by = y + h + 142;
		add(clearButton = new BigButton(x, by, bw, bh, "CLEAR", () ->
		{
			rack.clearSelection();
			refresh();
		}));
		add(shuffleButton = new BigButton(x + (bw + 12), by, bw, bh, "SHUFFLE", shuffle, 20));
		add(submitButton = new BigButton(x + (bw + 12) * 2, by, bw, bh, "SUBMIT", submit));
		add(finishButton = new BigButton(x + (bw + 12) * 3, by, bw, bh, "FINISH", finish));

		setStatus("Tap letters in any order, then SUBMIT.");
		refresh();
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		if (FlxG.keys.justPressed.ESCAPE)
		{
			openPause();
			return;
		}
		if (FlxG.mouse.justPressed)
		{
			var tile = rack.tileAtPointer();
			if (tile != null)
			{
				var adding = rack.selected.indexOf(tile) < 0;
				rack.toggle(tile);
				Sfx.play(adding ? "tap" : "untap", 0.6);
				refresh();
			}
		}
	}

	function openPause()
	{
		openSubState(new PauseState(globalState.controllerId));
	}

	/** True if `word` can be played. */
	function valid(word:String):Bool
		return word.length >= Rules.MIN_WORD_LENGTH && globalState.words.has(word);

	function submit()
	{
		var word = rack.selectedWord();
		if (!valid(word))
		{
			Sfx.play("invalid", 0.5);
			setStatus(word.length == 0 ? "Tap letters below to spell a word." : '${word.toUpperCase()} is not a word.');
			return;
		}
		var mods = rack.selectedMods();
		var score = scoreSelected(word).score;
		play.echo = false;
		var gold = Specials.goldCoins([for (m in mods) if (m.gold) m].length, score);
		goldCoins += gold;
		roundWords.push({word: word, score: score});
		roundTotal += score;
		Sfx.play("word", 0.7);
		popScore(score);
		rack.removeSelected();
		refresh();
		var best = Bests.recordWord(word, score);
		setStatus('${word.toUpperCase()} for $score!' + (gold > 0 ? ' +$gold coins!' : "") + (best ? " New best word!" : ""));
	}

	/** A "+N" that floats up from the word and fades. */
	function popScore(score:Int)
	{
		var t = new FlxText(wordText.x, wordText.y, wordText.width, '+$score', 40);
		t.alignment = CENTER;
		t.color = C_OK;
		add(t);
		FlxTween.tween(t, {y: t.y - 70, alpha: 0}, 0.8, {ease: FlxEase.quadOut, onComplete: _ -> remove(t, true).destroy()});
	}

	/** Score the round, show the summary, and close once it is dismissed. */
	function finish()
	{
		// Leftover tiles are worth half their points; using every tile earns the clean-rack coins.
		var extras = [];
		var leftover = Run.leftoverBonus(letters.pointsOf(rack.text()));
		if (leftover > 0)
			extras.push('Leftover letters   +$leftover');
		var total = roundTotal + leftover;

		var coins = 0;
		for (w in roundWords)
			coins += Run.wordCoins(w.word);
		if (coins > 0)
			extras.push('Long words   +$coins coins');
		if (goldCoins > 0)
		{
			coins += goldCoins;
			extras.push('Gold letters   +$goldCoins coins');
		}
		if (rack.tiles.length == 0 && roundWords.length > 0)
		{
			coins += Run.COINS_CLEAN_RACK;
			extras.push('Every letter used!   +${Run.COINS_CLEAN_RACK} coins');
		}
		var summary = new RoundSummarySubState(round, roundWords, extras, total, play.scoreRound(total, coins));
		summary.closeCallback = () ->
		{
			finished = true;
			close();
		};
		openSubState(summary);
	}

	/** Set once the summary is dismissed. PlayState only drops this substate on its next update, so skip drawing it meanwhile. */
	var finished = false;

	override public function draw()
	{
		if (!finished)
			super.draw();
	}

	function shuffle()
	{
		if (rack.tiles.length < 2)
			return;
		rack.shuffle();
		Sfx.play("shuffle", 0.6);
	}

	function setStatus(text:String)
	{
		play.status.text = text;
	}

	function refresh()
	{
		var word = rack.selectedWord();
		showBreakdown(word);
		submitButton.enabled = valid(word);
		shuffleButton.enabled = rack.tiles.length > 1;
		clearButton.enabled = word.length > 0;

		var list = [for (w in roundWords) '${w.word.toUpperCase()}   +${w.score}'];
		if (list.length > LIST_MAX)
			list = ['...and ${list.length - LIST_MAX + 1} more'].concat(list.slice(list.length - LIST_MAX + 1));
		wordsText.text = "WORDS THIS ROUND\n\n" + (list.length == 0 ? "(none yet)" : list.join("\n"));

		if (totalTween != null)
			totalTween.cancel();
		totalTween = FlxTween.num(shownTotal, roundTotal, 0.5, {ease: FlxEase.quadOut}, v ->
		{
			shownTotal = v;
			totalText.text = 'Round total ${Math.round(v)}';
		});
	}

	/**
	 * The word being built and how it scores: its letter points added up, then the length
	 * multiplier (also lit up on the ladder), then the total.
	 */
	function showBreakdown(word:String)
	{
		ladder.highlight(word.length);
		if (word.length == 0)
		{
			wordText.text = "";
			pointsText.text = "Tap letters below to build a word.";
			pointsText.color = PlayState.C_DIM;
			multText.text = "";
			return;
		}
		var mods = rack.selectedMods();
		var pts = [
			for (i in 0...word.length)
				letters.points(word.charAt(i)) + (mods[i].letterMult > 1 ? 'x${mods[i].letterMult}' : "")
		];
		var sum = letters.pointsWith(word, mods);
		wordText.text = word.toUpperCase();
		pointsText.text = (pts.length > 1 ? pts.join(" + ") + " = " : "") + '$sum ${sum == 1 ? "point" : "points"}';
		pointsText.color = FlxColor.WHITE;

		if (word.length < Rules.MIN_WORD_LENGTH)
		{
			wordText.color = PlayState.C_DIM;
			multText.text = 'Words need at least ${Rules.MIN_WORD_LENGTH} letters.';
			multText.color = PlayState.C_DIM;
		}
		else if (!globalState.words.has(word))
		{
			wordText.color = C_BAD;
			multText.text = 'Not in the dictionary';
			multText.color = C_BAD;
		}
		else
		{
			wordText.color = C_OK;
			var base = letters.baseFor(word.length);
			var scored = scoreSelected(word);
			multText.text = (base > 0 ? '($sum + $base) x' : '$sum x') + '${scored.lengthMult} length'
				+ [for (p in scored.parts) ' x${p.mult} ${p.name}'].join("") + ' = ${scored.score}';
			multText.color = C_OK;
		}
	}

	/**
	 * Scores the selected tiles as `word`: letter points (with letter multipliers and level-ups)
	 * plus any length base, times the length multiplier, times each other multiplier in `parts`
	 * (word tiles, echo, relics).
	 */
	function scoreSelected(word:String):{score:Int, lengthMult:Float, parts:Array<{name:String, mult:Float}>}
	{
		var run = globalState.run;
		var mods = rack.selectedMods();
		var n = word.length;
		var lengthMult = letters.multFor(n);
		if (run.has(LongHaul) && n >= Relics.LONG_HAUL_FROM)
			lengthMult += Relics.LONG_HAUL_MULT;
		var parts = [];
		var wordMult = Letters.wordMultOf(mods);
		if (wordMult != 1)
			parts.push({name: "word", mult: wordMult});
		if (play.echo)
			parts.push({name: "echo", mult: 2.0});
		if (run.has(Opener) && roundWords.length == 0)
			parts.push({name: "opener", mult: Relics.OPENER_MULT});
		if (run.has(LastWord) && rack.selected.length == rack.tiles.length)
			parts.push({name: "last word", mult: Relics.LAST_WORD_MULT});
		if (run.has(Combo))
		{
			var c = Relics.comboMult([for (t in rack.selected) play.shotHits[t.shot]]);
			if (c > 1)
				parts.push({name: "combo", mult: c});
		}
		var total = (letters.pointsWith(word, mods) + letters.baseFor(n)) * lengthMult;
		for (p in parts)
		{
			p.mult = Math.round(p.mult * 100) / 100;
			total *= p.mult;
		}
		return {score: Math.floor(total + 0.5), lengthMult: Math.round(lengthMult * 100) / 100, parts: parts};
	}
}
