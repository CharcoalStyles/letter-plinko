package states.subStates;

import entities.BigButton;
import entities.Tape;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import states.PlayState;
import utils.GlobalState;
import utils.Letters;
import utils.Rules;

typedef PlayedWord =
{
	var word:String;
	var score:Int;
}

/**
 * The word phase, opened over the locked board. Tap tape letters (a word reads left to
 * right, skipping is allowed), SUBMIT to score it; its letters leave and the rest close up,
 * so a round can make several words. SHUFFLE reorders the tape a few times a round.
 * FINISH adds the round to the score, shows `RoundSummarySubState`, then closes this.
 */
class WordSubState extends FlxSubState
{
	static inline var C_OK = 0xff8be07a;

	public var roundWords(default, null):Array<PlayedWord> = [];
	public var roundTotal(default, null) = 0;

	var play:PlayState;
	var tape:Tape;
	var globalState:GlobalState;
	var letters:Letters;
	var round:Int;
	var shufflesLeft = Rules.SHUFFLES_PER_ROUND;

	/** Best word left on the tape (null if none), for the hint. */
	var best:Null<ScoredWord>;

	var wordsText:FlxText;
	var totalText:FlxText;
	var currentText:FlxText;

	var clearButton:BigButton;
	var shuffleButton:BigButton;
	var submitButton:BigButton;
	var finishButton:BigButton;

	public function new(play:PlayState, round:Int)
	{
		super();
		this.play = play;
		this.round = round;
		tape = play.tape;
	}

	override public function create()
	{
		super.create();
		globalState = FlxG.plugins.get(GlobalState);
		letters = globalState.letters;

		var x = PlayState.BOARD_X, y = PlayState.BOARD_Y, w = PlayState.BOARD_W, h = PlayState.BOARD_H;
		var dim = new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), 0xd0101218);
		dim.alpha = 0;
		FlxTween.tween(dim, {alpha: 1}, 0.25);
		add(dim);

		wordsText = new FlxText(x, y + 24, w, "", 24);
		wordsText.alignment = CENTER;
		add(wordsText);
		totalText = new FlxText(x, y + h - 60, w, "", 30);
		totalText.alignment = CENTER;
		totalText.color = C_OK;
		add(totalText);
		currentText = new FlxText(x, y + h + 106, w, "", 22);
		currentText.alignment = CENTER;
		add(currentText);

		var bw = (w - 12 * 3) / 4, bh = 64.0, by = y + h + 142;
		add(clearButton = new BigButton(x, by, bw, bh, "CLEAR", () ->
		{
			tape.clearSelection();
			refresh();
		}));
		add(shuffleButton = new BigButton(x + (bw + 12), by, bw, bh, "", shuffle, 18));
		add(submitButton = new BigButton(x + (bw + 12) * 2, by, bw, bh, "SUBMIT", submit));
		add(finishButton = new BigButton(x + (bw + 12) * 3, by, bw, bh, "FINISH", finish));

		findBest();
		refresh();
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		if (FlxG.keys.justPressed.ESCAPE)
		{
			openSubState(new PauseState(globalState.controllerId));
			return;
		}
		if (FlxG.mouse.justPressed)
		{
			var tile = tape.tileAtPointer();
			if (tile != null)
			{
				tape.toggle(tile);
				refresh();
			}
		}
	}

	/** The selected word and what it would score (0 if it isn't a word). */
	function current():PlayedWord
	{
		var word = tape.selectedWord();
		var valid = word.length >= Rules.MIN_WORD_LENGTH && globalState.words.has(word);
		return {word: word, score: valid ? letters.score(word, Letters.adjacentPairs(tape.selectedIndexes())) : 0};
	}

	function submit()
	{
		var c = current();
		if (c.score == 0)
		{
			setStatus(c.word.length == 0 ? "Tap letters below to spell a word." : '${c.word.toUpperCase()} is not a word.');
			return;
		}
		roundWords.push(c);
		roundTotal += c.score;
		tape.removeSelected();
		findBest();
		refresh();
		setStatus('${c.word.toUpperCase()} for ${c.score}!');
	}

	/** Score the round, show the summary, and close once it is dismissed. */
	function finish()
	{
		var summary = new RoundSummarySubState(round, roundWords, roundTotal, play.scoreRound(roundTotal));
		summary.closeCallback = close;
		openSubState(summary);
	}

	function shuffle()
	{
		if (shufflesLeft <= 0 || tape.tiles.length < 2)
		{
			setStatus("No shuffles left this round.");
			return;
		}
		shufflesLeft--;
		tape.shuffle();
		findBest();
		refresh();
		setStatus(shufflesLeft == 1 ? "Shuffled. 1 shuffle left." : 'Shuffled. $shufflesLeft shuffles left.');
	}

	function findBest()
	{
		best = letters.bestWord(globalState.words.words, tape.text(), Rules.MIN_WORD_LENGTH);
	}

	function setStatus(text:String)
	{
		play.status.text = text;
	}

	function refresh()
	{
		var c = current();
		currentText.text = c.word.length == 0 ? "" : c.word.toUpperCase() + (c.score > 0 ? '  +${c.score}' : "");
		currentText.color = c.score > 0 ? C_OK : PlayState.C_DIM;
		submitButton.enabled = c.score > 0;
		shuffleButton.enabled = shufflesLeft > 0 && tape.tiles.length > 1;
		shuffleButton.text = 'SHUFFLE\n$shufflesLeft LEFT';
		shuffleButton.centerLabel();

		wordsText.text = "WORDS THIS ROUND\n\n"
			+ (roundWords.length == 0 ? "(none yet)" : [for (w in roundWords) '${w.word.toUpperCase()}   +${w.score}'].join("\n"));
		totalText.text = 'Round total $roundTotal';
		setStatus(best != null ? 'Tap letters (left to right), then SUBMIT. Best: ${best.score}' : "No more words. Press FINISH.");
	}
}
