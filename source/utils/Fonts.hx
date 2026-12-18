package utils;

/** The game's pixel font. Pixel fonts only stay crisp at whole multiples of their native size. */
class Fonts
{
	public static inline var UI = "assets/fonts/PixelType-HearthGrand.ttf";

	/** For the letters on pegs and tiles: an 8 px font, so `LETTER_SIZE` is 2x native. Sharper D/O/H/M than UI. */
	public static inline var LETTER = "assets/fonts/PixelType-HearthBold-Custom.ttf";

	public static inline var LETTER_SIZE = 16;

	/** The small numbers on tiles: the letter font at 1x, which has 7 px capitals. */
	public static inline var BADGE = LETTER;

	public static inline var BADGE_SIZE = 8;

	/** What the font is drawn at 1:1. */
	static inline var NATIVE = 16;

	/** The nearest crisp size to `size`, never below the native one. */
	public static function size(size:Int):Int
		return Std.int(Math.max(1, Math.round(size / NATIVE))) * NATIVE;
}
