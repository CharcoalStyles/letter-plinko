package entities;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.Colors;
import utils.Letters;
import utils.Rules;

/**
 * The length bonus table as a row of boxes ("3 letters x1", "4 letters x1.2", ..., from Rules.SCORE_RAMP).
 * `highlight(n)` lights up the box a word of `n` letters scores in.
 */
class LengthLadder extends FlxSpriteGroup
{
	static inline var GAP = 8.0;

	/** One box per word length from the shortest allowed to the last "or longer" row. */
	static inline function rows():Int
		return Rules.SCORE_RAMP.length - Rules.MIN_WORD_LENGTH;
	static inline var BOX_H = 58.0;

	static inline var C_BOX:FlxColor = 0xff2a303c;

	var boxes:Array<FlxSprite> = [];
	var labels:Array<FlxText> = [];
	var mults:Array<FlxText> = [];

	/** Shows `letters`' multipliers, with this run's length level-ups. */
	public function new(x:Float, y:Float, width:Float, letters:Letters)
	{
		super(x, y);
		var rows = rows();
		var w = (width - GAP * (rows - 1)) / rows;
		for (i in 0...rows)
		{
			var n = Rules.MIN_WORD_LENGTH + i;
			var bx = i * (w + GAP);
			var box = new FlxSprite(bx, 0).makeGraphic(Std.int(w), Std.int(BOX_H), FlxColor.WHITE);
			box.color = C_BOX;
			add(box);
			boxes.push(box);
			var last = i == rows - 1;
			// "letters" only fits when the boxes are wide enough
			var label = new Label(bx, 6, w, '${n}${last ? "+" : ""}${w >= 76 ? " letters" : ""}', 12, Colors.DIM, CENTER);
			add(label);
			labels.push(label);
			var mult = new Label(bx, 24, w, 'x${letters.multFor(n)}', 22, Colors.DIM, CENTER);
			add(mult);
			mults.push(mult);
		}
	}

	/** Light up the box for a word of `length` letters (none if it's too short). */
	public function highlight(length:Int)
	{
		for (i in 0...rows())
		{
			var lit = length >= Rules.MIN_WORD_LENGTH && Letters.lengthKey(length) == Rules.MIN_WORD_LENGTH + i;
			boxes[i].color = lit ? Colors.HIGHLIGHT : C_BOX;
			labels[i].color = lit ? Colors.INK : Colors.DIM;
			mults[i].color = lit ? Colors.INK : FlxColor.WHITE;
		}
	}
}
