package utils;

/** The game's pixel font. Pixel fonts only stay crisp at whole multiples of their native size. */
class Fonts
{
	public static inline var UI = "assets/fonts/PixelType-HearthGrand.ttf";

	/** For the letters on pegs and tiles: an 8 px font, so `LETTER_SIZE` is 2x native. Sharper D/O/H/M than UI. */
	public static inline var LETTER = "assets/fonts/PixelType-HearthBold-Custom.ttf";

	public static inline var LETTER_SIZE = 16;

	/** Micro 5 (SIL OFL, so it's in the repo), 5 px capitals, for the small numbers on tiles. */
	public static inline var BADGE = "assets/fonts/Micro5-Regular.ttf";

	/** Micro 5 at 1x, and at 2x (what tiles use). */
	public static inline var BADGE_SIZE_1X = 11;

	public static inline var BADGE_SIZE = 22;

	/** What the font is drawn at 1:1. */
	static inline var NATIVE = 16;

	/** The nearest crisp size to `size`, never below the native one. */
	public static function size(size:Int):Int
		return Std.int(Math.max(1, Math.round(size / NATIVE))) * NATIVE;
}
