package entities;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;

/** A round letter tile with its points in the corner. Tint it with `color`. */
class LetterTile extends FlxSprite
{
	public static inline var NORMAL:FlxColor = 0xfff2d492;
	public static inline var SELECTED:FlxColor = 0xffffa040;
	public static inline var SPENT:FlxColor = 0xff4a5060;

	public var letter(default, null):String;

	public function new(letter:String, points:Int, radius:Float)
	{
		super();
		this.letter = letter;
		drawTile(this, letter, points, radius);
	}

	/** Draws a tile onto any sprite (pegs use this too). The sprite's centre is the tile's centre. */
	public static function drawTile(sprite:FlxSprite, letter:String, points:Int, radius:Float)
	{
		var d = Math.ceil(radius * 2);
		sprite.makeGraphic(d, d, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(sprite, radius, radius, radius, FlxColor.WHITE);

		var big = new FlxText(0, 0, d, letter.toUpperCase(), Std.int(radius * 1.2));
		big.setFormat(null, big.size, 0xff1a1a1a, CENTER);
		sprite.stamp(big, 0, Std.int(radius - big.height / 2));
		big.destroy();

		var small = new FlxText(0, 0, 0, Std.string(points), Std.int(Math.max(8, radius * 0.45)));
		small.color = 0xff1a1a1a;
		sprite.stamp(small, Std.int(radius * 1.05), Std.int(radius * 1.15));
		small.destroy();

		sprite.color = NORMAL;
	}
}
