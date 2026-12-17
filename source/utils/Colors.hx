package utils;

/** The colours used across screens. Plain Ints, so plain-Haxe classes (and the tests) can use them. */
class Colors
{
	/** Screen background. */
	public static inline var BG = 0xff14161c;

	/** Plain buttons and the cannon. */
	public static inline var BUTTON = 0xff3a4252;

	/** Secondary text: hints, status lines, captions. */
	public static inline var DIM = 0xffb8c0d0;

	/** A valid word, a score, good news. */
	public static inline var GOOD = 0xff8be07a;

	/** Not a word. */
	public static inline var BAD = 0xffe08b7a;

	/** A plain letter tile, and coin text. */
	public static inline var TILE = 0xfff2d492;

	/** A selected tile, a lit length box. */
	public static inline var HIGHLIGHT = 0xffffa040;

	/** Dark text on tiles and coloured buttons. */
	public static inline var INK = 0xff1a1a1a;
}
