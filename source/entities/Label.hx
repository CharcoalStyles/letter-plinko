package entities;

import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.Fonts;

/** An FlxText in the game font that takes its colour and alignment up front. `size` snaps to what the font draws crisply. */
class Label extends FlxText
{
	public function new(x:Float, y:Float, width:Float, text:String, size:Int, color:FlxColor = FlxColor.WHITE, align:FlxTextAlign = LEFT)
	{
		super(x, y, width, text);
		setFormat(Fonts.UI, Fonts.size(size), color, align);
	}
}
