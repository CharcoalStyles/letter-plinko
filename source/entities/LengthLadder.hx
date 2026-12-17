package entities;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.Letters;

/**
 * The length bonus table as a row of boxes ("3 letters x1", "4 letters x1.2", ..., from Rules.SCORE_RAMP).
 * `highlight(n)` lights up the box a word of `n` letters scores in.
 */
class LengthLadder extends FlxSpriteGroup
{
	static inline var GAP = 8.0;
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
		var table = Letters.lengthTable();
		var w = (width - GAP * (table.length - 1)) / table.length;
		for (i in 0...table.length)
		{
			var row = table[i];
			var bx = i * (w + GAP);
			var box = new FlxSprite(bx, 0).makeGraphic(Std.int(w), Std.int(BOX_H), FlxColor.WHITE);
			box.color = C_BOX;
			add(box);
			boxes.push(box);
			var last = i == table.length - 1;
			// "letters" only fits when the boxes are wide enough
			var label = new FlxText(bx, 6, w, '${row.length}${last ? "+" : ""}${w >= 76 ? " letters" : ""}', 12);
			label.alignment = CENTER;
			label.color = C_TEXT_DIM;
			add(label);
			labels.push(label);
			var mult = new FlxText(bx, 24, w, 'x${letters.multFor(row.length)}', 22);
			mult.alignment = CENTER;
			mult.color = C_TEXT_DIM;
			add(mult);
			mults.push(mult);
		}
	}

	/** Light up the box for a word of `length` letters (none if it's too short). */
	public function highlight(length:Int)
	{
		var table = Letters.lengthTable();
		for (i in 0...table.length)
		{
			var lit = length == table[i].length || (i == table.length - 1 && length > table[i].length);
			boxes[i].color = lit ? C_LIT : C_BOX;
			labels[i].color = lit ? C_TEXT_LIT : C_TEXT_DIM;
			mults[i].color = lit ? C_TEXT_LIT : FlxColor.WHITE;
		}
	}
}
