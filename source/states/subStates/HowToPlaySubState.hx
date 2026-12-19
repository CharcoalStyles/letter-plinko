package states.subStates;

import entities.Label;
import entities.LengthLadder;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.Bests;
import utils.Colors;
import utils.GlobalState;
import utils.Letters;
import utils.Rules;

/** One screen of rules and scoring. Shown on the first game, and from the menus. Tap to close. */
class HowToPlaySubState extends FlxSubState
{
	static inline var MARGIN = 30.0;

	/** Ignore taps for a moment so the tap that opened this doesn't close it. */
	var wait = 0.3;

	public function new()
	{
		super(0xf2101218);
	}

	override public function create()
	{
		super.create();
		Bests.markHowToPlaySeen();
		var w = FlxG.width - MARGIN * 2;
		var y = 40.0;

		y = text(y, "HOW TO PLAY", 30, FlxColor.WHITE, CENTER) + 16;
		y = text(y, "1. Swipe left or right on the board to turn the cannon (lift and swipe again to turn further). Fine-tune with < and >, then press FIRE. Tap a peg to see its letter and what it does.", 18) + 10;
		y = text(y, 'Every peg the ball touches gives you its letter. You get ${Rules.SHOTS_PER_ROUND} shots a round.', 18) + 10;
		y = text(y, "2. Spell words with your letters, in any order. Tap letters, then SUBMIT. Make as many words as you like.", 18) + 10;
		y = text(y, "SHUFFLE mixes your letters up to help you spot words. FINISH ends the round.", 18) + 26;

		y = text(y, "SCORING", 26, FlxColor.WHITE, CENTER) + 12;
		y = text(y, "Add up the letter points (the small number on each tile), then multiply by the length bonus for the number of letters:", 18) + 12;
		var ladder = new LengthLadder(MARGIN, y, w, FlxG.plugins.get(GlobalState).letters);
		ladder.highlight(4);
		add(ladder);
		y += 58 + 14;
		var quiz = Math.floor(22 * Letters.lengthMultiplier(4) + 0.5);
		y = text(y, 'QUIZ = (10 + 1 + 1 + 10) x${Letters.lengthMultiplier(4)} = $quiz', 20, Colors.GOOD, CENTER) + 10;
		y = text(y, "Longer words multiply more, so a long word of cheap letters can beat a short word of rare ones.", 18) + 26;

		y = text(y, 'Each board has a target score to reach in ${Rules.ROUNDS} rounds. Clear it to pick an upgrade. Miss it and you lose a life. Every ${utils.Run.BOARDS}th board is a boss with a twist: beat it for a relic, lose and the run is over. Beat ${utils.Run.ACTS} bosses to win, then keep going in endless mode.', 18, FlxColor.WHITE, CENTER) + 30;
		text(FlxG.height - 70, "Tap to continue", 18, Colors.DIM, CENTER);
	}

	/** Adds a wrapped line of text and returns the y below it. */
	function text(y:Float, s:String, size:Int, color:FlxColor = 0xffd8dde8, align:FlxTextAlign = LEFT):Float
	{
		var t = new Label(MARGIN, y, FlxG.width - MARGIN * 2, s, size, color, align);
		add(t);
		return y + t.height;
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		wait -= elapsed;
		if (wait <= 0 && (FlxG.mouse.justPressed || FlxG.keys.justPressed.ANY))
			close();
	}
}
