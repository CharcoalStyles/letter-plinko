package states.subStates;

import entities.Label;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import states.subStates.WordSubState.PlayedWord;
import utils.Colors;
import utils.Sfx;

/** Full-screen round score after FINISH: the words, then the total counting up. Tap to close. */
class RoundSummarySubState extends FlxSubState
{
	var round:Int;
	var words:Array<PlayedWord>;

	/** Bonus lines under the words (leftover points, coins). */
	var extras:Array<String>;

	var total:Int;
	var hint:String;

	/** Ignore taps for a moment so the FINISH tap doesn't close this straight away. */
	var wait = 0.4;

	/** Global tween: cancel on destroy, or it fires on the destroyed score text if closed early. */
	var countUp:FlxTween;

	public function new(round:Int, words:Array<PlayedWord>, extras:Array<String>, total:Int, hint:String)
	{
		super(0xff101218);
		this.round = round;
		this.words = words;
		this.extras = extras;
		this.total = total;
		this.hint = hint;
	}

	override public function create()
	{
		super.create();
		add(centred(120, 'ROUND $round', 28));
		var lines = [for (w in words) '${w.word.toUpperCase()}   +${w.score}'];
		if (lines.length > 10)
			lines = lines.slice(0, 9).concat(['...and ${lines.length - 9} more']);
		var list = centred(180, words.length == 0 ? "No words this round." : lines.join("\n"), 24);
		add(list);
		if (extras.length > 0)
			add(centred(list.y + list.height + 20, extras.join("\n"), 20, Colors.TILE));

		var score = centred(600, "+0", 72, Colors.GOOD);
		add(score);
		countUp = FlxTween.num(0, total, total == 0 ? 0.01 : 0.9, {
			ease: FlxEase.quadOut,
			onComplete: _ ->
			{
				score.scale.set(1.3, 1.3);
				FlxTween.tween(score.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.backOut});
				if (total > 0)
					Sfx.play("round", 0.7);
			}
		}, v -> score.text = '+${Math.round(v)}');
		add(centred(720, hint, 20, Colors.DIM));
	}

	function centred(y:Float, text:String, size:Int, color = FlxColor.WHITE):FlxText
		return new Label(0, y, FlxG.width, text, size, color, CENTER);

	override public function destroy()
	{
		if (countUp != null)
			countUp.cancel();
		super.destroy();
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		wait -= elapsed;
		if (wait <= 0 && FlxG.mouse.justPressed)
			close();
	}
}
