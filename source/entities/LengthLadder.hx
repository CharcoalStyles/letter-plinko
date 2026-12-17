package entities;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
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
	static inline var C_LIT:FlxColor = 0xffffa040;
	static inline var C_TEXT_DIM:FlxColor = 0xffb8c0d0;
	static inline var C_TEXT_LIT:FlxColor = 0xff1a1a1a;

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
			var label = new FlxText(bx, 6, w, '${n}${last ? "+" : ""}${w >= 76 ? " letters" : ""}', 12);
			label.alignment = CENTER;
			label.color = C_TEXT_DIM;
			add(label);
			labels.push(label);
			var mult = new FlxText(bx, 24, w, 'x${letters.multFor(n)}', 22);
			mult.alignment = CENTER;
			mult.color = C_TEXT_DIM;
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
			boxes[i].color = lit ? C_LIT : C_BOX;
			labels[i].color = lit ? C_TEXT_LIT : C_TEXT_DIM;
			mults[i].color = lit ? C_TEXT_LIT : FlxColor.WHITE;
		}
	}
}
