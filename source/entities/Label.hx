package entities;

import flixel.text.FlxText;
import flixel.util.FlxColor;

/** An FlxText that takes its colour and alignment up front. */
class Label extends FlxText
{
	public function new(x:Float, y:Float, width:Float, text:String, size:Int, color:FlxColor = FlxColor.WHITE, align:FlxTextAlign = LEFT)
	{
		super(x, y, width, text, size);
		this.color = color;
		alignment = align;
	}
}
