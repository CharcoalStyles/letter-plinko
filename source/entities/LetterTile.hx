package entities;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import utils.Specials;

/** A round letter tile with its points in the corner. Tint it with `color`. */
class LetterTile extends FlxSprite
{
	public static inline var NORMAL:FlxColor = 0xfff2d492;
	public static inline var SELECTED:FlxColor = 0xffffa040;
	public static inline var SPENT:FlxColor = 0xff4a5060;

	public var letter(default, null):String;

	/** The peg it came from. */
	public var kind(default, null):PegKind;

	/** What it does to a word's score. */
	public var mods(default, null):TileMods;

	/** Which shot of the round collected it (for the Combo relic). */
	public var shot = 0;

	/** Its colour when not selected. */
	public var baseColor(default, null):FlxColor;

	public function new(letter:String, points:Int, radius:Float, kind:PegKind)
	{
		super();
		this.letter = letter;
		this.kind = kind;
		mods = Specials.mods(kind);
		drawTile(this, letter, points, radius, kind);
		baseColor = color;
	}

	/**
	 * Draws a tile onto any sprite (pegs use this too), tinted and tagged for its kind. The
	 * sprite's centre is the tile's centre. An empty `letter` draws a plain disc.
	 */
	public static function drawTile(sprite:FlxSprite, letter:String, points:Int, radius:Float, kind:PegKind)
	{
		var d = Math.ceil(radius * 2);
		sprite.makeGraphic(d, d, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(sprite, radius, radius, radius, FlxColor.WHITE);
		sprite.color = Specials.color(kind);
		if (letter == "")
			return;

		var big = new FlxText(0, 0, d, letter.toUpperCase(), Std.int(radius * 1.2));
		big.setFormat(null, big.size, 0xff1a1a1a, CENTER);
		sprite.stamp(big, 0, Std.int(radius - big.height / 2));
		big.destroy();

		var small = new FlxText(0, 0, 0, Std.string(points), Std.int(Math.max(8, radius * 0.45)));
		small.color = 0xff1a1a1a;
		sprite.stamp(small, Std.int(radius * 1.05), Std.int(radius * 1.15));
		small.destroy();

		var tag = Specials.tag(kind);
		if (tag != "" && radius >= 15)
		{
			var t = new FlxText(0, 0, 0, tag, Std.int(Math.max(8, radius * 0.45)));
			t.color = 0xff1a1a1a;
			sprite.stamp(t, Std.int(radius * 0.05), 0);
			t.destroy();
		}
	}
}
