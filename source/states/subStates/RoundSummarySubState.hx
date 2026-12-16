package states.subStates;

import flixel.FlxG;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import states.subStates.WordSubState.PlayedWord;

/** Full-screen round score after FINISH. Tap to close. */
class RoundSummarySubState extends FlxSubState
{
	var round:Int;
	var words:Array<PlayedWord>;
	var total:Int;
	var hint:String;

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
		add(centred(180, words.length == 0 ? "No words this round." : [for (w in words) '${w.word.toUpperCase()}   +${w.score}'].join("\n"), 24));
		var score = centred(600, '+$total', 72, 0xff8be07a);
		score.scale.set(0.3, 0.3);
		FlxTween.tween(score.scale, {x: 1, y: 1}, 0.4, {ease: FlxEase.backOut});
		add(score);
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
		if (FlxG.mouse.justPressed)
			close();
	}
}
