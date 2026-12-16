package ui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import plinko.Letters;

/** A round letter tile with its value. */
class Tile extends FlxSpriteGroup
{
	var disc:FlxSprite;
	var letter:FlxText;
	var value:FlxText;
	var radius:Float;

	public function new(radius:Float)
	{
		super();
		this.radius = radius;
		var d = Std.int(Math.ceil(radius * 2));
		disc = new FlxSprite();
		disc.makeGraphic(d, d, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(disc, radius, radius, radius, FlxColor.WHITE);
		disc.color = 0xfff2d492;
		add(disc);
		letter = new FlxText(0, 0, d, "", Std.int(radius * 1.2));
		letter.alignment = CENTER;
		letter.color = 0xff1a1a1a;
		letter.y = radius - letter.height / 2;
		add(letter);
		value = new FlxText(radius * 1.05, radius * 1.15, radius, "", Std.int(Math.max(8, radius * 0.45)));
		value.color = 0xff1a1a1a;
		add(value);
	}

	public function setLetter(ch:Null<String>)
	{
		letter.text = ch == null ? "" : ch.toUpperCase();
		value.text = ch == null ? "" : Std.string(Letters.value(ch));
	}

	public function setSelected(on:Bool)
	{
		disc.color = on ? 0xffffa040 : 0xfff2d492;
	}

	public function tint(c:FlxColor)
	{
		disc.color = c;
	}

	public function centerAt(cx:Float, cy:Float)
	{
		x = cx - radius;
		y = cy - radius;
	}

	public function hit():Bool
	{
		var mx = FlxG.mouse.x, my = FlxG.mouse.y;
		var dx = mx - (x + radius), dy = my - (y + radius);
		return dx * dx + dy * dy <= radius * radius;
	}
}
