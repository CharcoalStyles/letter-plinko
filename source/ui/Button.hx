package ui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;

class Button extends FlxSpriteGroup
{
	public var label:FlxText;

	var w:Float;
	var h:Float;

	public function new(x:Float, y:Float, w:Float, h:Float, text:String)
	{
		super(x, y);
		this.w = w;
		this.h = h;
		var bg = new FlxSprite();
		bg.makeGraphic(Std.int(w), Std.int(h), 0xff3a4252, true);
		add(bg);
		label = new FlxText(0, 0, w, text, 22);
		label.alignment = CENTER;
		label.y = (h - label.height) / 2;
		add(label);
	}

	public function hit():Bool
	{
		var mx = FlxG.mouse.x, my = FlxG.mouse.y;
		return mx >= x && mx <= x + w && my >= y && my <= y + h;
	}
}
