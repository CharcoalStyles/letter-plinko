package entities;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import flixel.tweens.FlxTween;
import openfl.geom.Rectangle;
import utils.Colors;
import utils.Fonts;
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
	 * Draws a tile onto any sprite (pegs use this too), tinted for its kind. The sprite's centre
	 * is the tile's centre. An empty `letter` draws a plain disc. `corners` adds the points and
	 * the kind's tag in little badges; pegs leave them off so the letter is all there is.
	 */
	public static function drawTile(sprite:FlxSprite, letter:String, points:Int, radius:Float, kind:PegKind, corners = true)
	{
		var d = Math.ceil(radius * 2);
		sprite.makeGraphic(d, d, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(sprite, radius, radius, radius, FlxColor.WHITE);
		sprite.color = Specials.color(kind);
		if (letter == "")
			return;

		stampLetter(sprite, letter.toUpperCase(), corners ? radius - 1 : radius);
		if (!corners)
			return;
		stampBadge(sprite, Std.string(points), d - 1, d - 1, true, Fonts.BADGE_SIZE);
		var tag = Specials.tag(kind);
		if (tag != "" && radius >= 15)
			stampBadge(sprite, tag, 1, 1, false, Fonts.BADGE_SIZE_1X);
	}

	/**
	 * Draws a dark pill holding `text` (a circle when it's short) in a corner of `sprite`:
	 * `x`, `y` is the pill's bottom right if `bottomRight`, else its top left. The text is white,
	 * so it takes the tile's tint.
	 */
	static function stampBadge(sprite:FlxSprite, text:String, x:Int, y:Int, bottomRight:Bool, size:Int)
	{
		var t = ink(text, Fonts.BADGE, size, FlxColor.WHITE);
		var digit = ink("0", Fonts.BADGE, size, FlxColor.WHITE);
		var pad = size > Fonts.BADGE_SIZE_1X ? 2 : 3;
		var h = Std.int(digit.box.height) + 2 * pad;
		var w = Std.int(Math.max(h, t.box.width + 2 * pad));
		var left = bottomRight ? x - w : x;
		var top = bottomRight ? y - h : y;
		FlxSpriteUtil.drawRoundRect(sprite, left, top, w, h, h, h, Colors.INK);
		sprite.stamp(t.text, Std.int(Math.round(left + w / 2 - t.box.x - t.box.width / 2)), Std.int(Math.round(top + h / 2 - digit.box.y - digit.box.height / 2)));
		t.text.destroy();
		digit.text.destroy();
	}

	/**
	 * Draws a big letter in the game font, centred on its actual pixels rather than its text
	 * box: across by the letter's own ink, down by the height of a capital H so letters sit on
	 * one baseline (Q and J hang below it).
	 */
	static function stampLetter(sprite:FlxSprite, letter:String, centre:Float)
	{
		var t = ink(letter, Fonts.LETTER, Fonts.LETTER_SIZE);
		var h = ink("H", Fonts.LETTER, Fonts.LETTER_SIZE);
		sprite.stamp(t.text, Std.int(Math.round(centre - t.box.x - t.box.width / 2)), Std.int(Math.round(centre - h.box.y - h.box.height / 2)));
		t.text.destroy();
		h.text.destroy();
	}

	/** `text` as a sprite, and where its pixels are inside it. */
	static function ink(text:String, font:String, size:Int, color:FlxColor = Colors.INK):{text:FlxText, box:Rectangle}
	{
		var t = new FlxText(0, 0, 0, text);
		t.setFormat(font, size, color, LEFT);
		t.drawFrame();
		return {text: t, box: t.pixels.getColorBoundsRect(0xff000000, 0x00000000, false)};
	}

	/** Stops its tweens too, so none finish on a destroyed tile. */
	override public function destroy()
	{
		FlxTween.cancelTweensOf(this);
		FlxTween.cancelTweensOf(scale);
		super.destroy();
	}
}
