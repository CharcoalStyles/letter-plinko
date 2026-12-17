package entities;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import flixel.tweens.FlxTween;
import utils.Colors;
import utils.Specials;

/** A round letter tile with its points in the corner. Tint it with `color`. */
class LetterTile extends FlxSprite
{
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

		stampText(sprite, letter.toUpperCase(), Std.int(radius * 1.2), 0, radius, d, true);
		var small = Std.int(Math.max(8, radius * 0.45));
		stampText(sprite, Std.string(points), small, Std.int(radius * 1.05), radius * 1.15);
		var tag = Specials.tag(kind);
		if (tag != "" && radius >= 15)
			stampText(sprite, tag, small, Std.int(radius * 0.05), 0);
	}

	/**
	 * Draws `text` onto `sprite` in dark ink, its top left at (x, y). A `width` centres it
	 * across that width; `middle` puts its middle, not its top, at `y`.
	 */
	static function stampText(sprite:FlxSprite, text:String, size:Int, x:Int, y:Float, width = 0, middle = false)
	{
		var t = new FlxText(0, 0, width, text, size);
		t.setFormat(null, size, Colors.INK, CENTER);
		sprite.stamp(t, x, Std.int(middle ? y - t.height / 2 : y));
		t.destroy();
	}

	/** Stops its tweens too, so none finish on a destroyed tile. */
	override public function destroy()
	{
		FlxTween.cancelTweensOf(this);
		FlxTween.cancelTweensOf(scale);
		super.destroy();
	}
}
