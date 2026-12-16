package states.subStates;

import flixel.FlxG;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import states.subStates.WordSubState.PlayedWord;
import utils.Sfx;

/** Full-screen round score after FINISH: the words, then the total counting up. Tap to close. */
class RoundSummarySubState extends FlxSubState
{
	var round:Int;
	var words:Array<PlayedWord>;
	var total:Int;
	var hint:String;

	/** Ignore taps for a moment so the FINISH tap doesn't close this straight away. */
	var wait = 0.4;

	public function new(round:Int, words:Array<PlayedWord>, total:Int, hint:String)
	{
		super(0xf0101218);
		this.round = round;
		this.words = words;
		this.total = total;
		this.hint = hint;
	}

	override public function create()
	{
		super.create();
		add(centred(120, 'ROUND $round', 28));
		var lines = [for (w in words) '${w.word.toUpperCase()}   +${w.score}'];
		if (lines.length > 14)
			lines = lines.slice(0, 13).concat(['...and ${lines.length - 13} more']);
		add(centred(180, words.length == 0 ? "No words this round." : lines.join("\n"), 24));

		var score = centred(600, "+0", 72, 0xff8be07a);
		add(score);
		FlxTween.num(0, total, total == 0 ? 0.01 : 0.9, {
			ease: FlxEase.quadOut,
			onComplete: _ ->
			{
				score.scale.set(1.3, 1.3);
				FlxTween.tween(score.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.backOut});
				if (total > 0)
					Sfx.play("round", 0.7);
			}
		}, v -> score.text = '+${Math.round(v)}');
		add(centred(720, hint, 20, 0xffb8c0d0));
	}

	function centred(y:Float, text:String, size:Int, color = 0xffffffff):FlxText
	{
		var t = new FlxText(0, y, FlxG.width, text, size);
		t.alignment = CENTER;
		t.color = color;
		return t;
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		wait -= elapsed;
		if (wait <= 0 && FlxG.mouse.justPressed)
			close();
	}
}
