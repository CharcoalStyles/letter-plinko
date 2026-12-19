package utils;

/** What a peg does besides giving its letter. */
enum PegKind
{
	Normal;

	/** Its tile's letter points count this many times. */
	LetterMult(times:Int);

	/** A word using its tile scores this many times. */
	WordMult(times:Float);

	/** Its tile pays coins when used in a word. */
	Gold;

	/** Hitting it gives one more shot this round. */
	ExtraBall;

	/** Hitting it also collects the pegs around it. */
	Bomb;

	/** No letter: a big, extra-bouncy peg for steering shots. */
	Bumper;

	/** Hitting it splits off a second ball. */
	Split;
}

/** What a collected tile carries from its peg into the word phase. */
typedef TileMods =
{
	var letterMult:Int;
	var wordMult:Float;
	var gold:Bool;
}

/** What a special peg is called and does, for the peg info box. */
typedef SpecialInfo =
{
	var kind:PegKind;
	var name:String;
	var about:String;
}

/**
 * The special pegs: what they're called and what their tiles do to a word's score. Pick cards
 * (`Cards`) put them in the run's pool. Plain Haxe, so the tests can use it without Flixel.
 */
class Specials
{
	/** Coins a gold tile pays: the word's score divided by this, rounded, at least 1. */
	public static inline var GOLD_DIVISOR = 5;

	/** Pixels around a bomb peg that get collected with it. */
	public static inline var BOMB_RADIUS = 80.0;

	public static inline var BUMPER_RADIUS = 16.0;
	public static inline var BUMPER_BOUNCE = 1.15;

	public static var ALL:Array<SpecialInfo> = [
		{kind: LetterMult(2), name: "DOUBLE LETTER", about: "Its letter's points count x2."},
		{kind: LetterMult(3), name: "TRIPLE LETTER", about: "Its letter's points count x3."},
		{kind: LetterMult(4), name: "QUAD LETTER", about: "Its letter's points count x4."},
		{kind: WordMult(1.5), name: "WORD x1.5", about: "A word using its letter scores x1.5."},
		{kind: WordMult(1.75), name: "WORD x1.75", about: "A word using its letter scores x1.75."},
		{kind: WordMult(2), name: "DOUBLE WORD", about: "A word using its letter scores x2."},
		{kind: WordMult(2.5), name: "WORD x2.5", about: "A word using its letter scores x2.5."},
		{kind: WordMult(3), name: "TRIPLE WORD", about: "A word using its letter scores x3."},
		{kind: Gold, name: "GOLD", about: 'Use its letter in a word to earn coins (word score / $GOLD_DIVISOR).'},
		{kind: ExtraBall, name: "EXTRA BALL", about: "Hit it for one more shot this round."},
		{kind: Bomb, name: "BOMB", about: "Also collects the pegs around it."},
		{kind: Bumper, name: "BUMPER", about: "No letter. A big, extra-bouncy peg to steer with."},
		{kind: Split, name: "MULTIBALL", about: "Hit it to split off a second ball."},
	];

	/** The info for a special kind, or null for a plain peg. */
	public static function info(kind:PegKind):Null<SpecialInfo>
	{
		for (s in ALL)
			if (Type.enumEq(s.kind, kind))
				return s;
		return null;
	}

	/** Tile colours, by kind. */
	public static function color(kind:PegKind):Int
	{
		return switch (kind)
		{
			case Normal: Colors.TILE;
			case LetterMult(_): 0xff7ab8ff;
			case WordMult(_): 0xffff7a9c;
			case Gold: 0xffffc81e;
			case ExtraBall: 0xff8be07a;
			case Bomb: 0xffff8040;
			case Bumper: 0xff9aa4b8;
			case Split: 0xffe070e0;
		}
	}

	/** The short tag on a tile in the rack, for kinds that change its word's score, or "" for none. */
	public static function tag(kind:PegKind):String
	{
		return switch (kind)
		{
			case LetterMult(n): '${n}L';
			case WordMult(n): '${n}W';
			case Gold: "$";
			default: "";
		}
	}

	public static function mods(kind:PegKind):TileMods
	{
		return switch (kind)
		{
			case LetterMult(n): {letterMult: n, wordMult: 1, gold: false};
			case WordMult(n): {letterMult: 1, wordMult: n, gold: false};
			case Gold: {letterMult: 1, wordMult: 1, gold: true};
			default: {letterMult: 1, wordMult: 1, gold: false};
		}
	}

	/** Coins the gold tiles in a word pay, given the word's score. */
	public static function goldCoins(goldTiles:Int, score:Int):Int
	{
		if (goldTiles == 0)
			return 0;
		var each = Math.round(score / GOLD_DIVISOR);
		return goldTiles * (each < 1 ? 1 : each);
	}
}
