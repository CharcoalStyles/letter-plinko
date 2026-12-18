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
	 * the kind's tag; pegs leave them off so the letter is all there is.
	 */
	public static function drawTile(sprite:FlxSprite, letter:String, points:Int, radius:Float, kind:PegKind, corners = true)
	{
		var d = Math.ceil(radius * 2);
		sprite.makeGraphic(d, d, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(sprite, radius, radius, radius, FlxColor.WHITE);
		sprite.color = Specials.color(kind);
		if (letter == "")
			return;

		stampLetter(sprite, letter.toUpperCase(), radius);
		if (!corners)
			return;
		var small = Std.int(Math.max(8, radius * 0.45));
		stampText(sprite, Std.string(points), small, Std.int(radius * 1.05), radius * 1.15);
		var tag = Specials.tag(kind);
		if (tag != "" && radius >= 15)
			stampText(sprite, tag, small, Std.int(radius * 0.05), 0);
	}

	/** Draws small `text` onto `sprite` in dark ink, its top left at (x, y). */
	static function stampText(sprite:FlxSprite, text:String, size:Int, x:Int, y:Float)
	{
		var t = new FlxText(0, 0, 0, text);
		t.setFormat(null, size, Colors.INK, CENTER);
		sprite.stamp(t, x, Std.int(y));
		t.destroy();
	}

	/**
	 * Draws a big letter in the game font, centred on its actual pixels rather than its text
	 * box: across by the letter's own ink, down by the height of a capital H so letters sit on
	 * one baseline (Q and J hang below it).
	 */
	static function stampLetter(sprite:FlxSprite, letter:String, centre:Float)
	{
		var t = ink(letter);
		var h = ink("H");
		sprite.stamp(t.text, Std.int(Math.round(centre - t.box.x - t.box.width / 2)), Std.int(Math.round(centre - h.box.y - h.box.height / 2)));
		t.text.destroy();
		h.text.destroy();
	}

	/** A letter's text sprite, and where its pixels are inside it. */
	static function ink(letter:String):{text:FlxText, box:Rectangle}
	{
		var t = new FlxText(0, 0, 0, letter);
		t.setFormat(Fonts.LETTER, Fonts.LETTER_SIZE, Colors.INK, LEFT);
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
