package utils;

/** The rule a boss board (board 4 of each act) plays under. */
enum BossRule
{
	SplitBoard;
	ShortHanded;
	WonkyPegs;
	TallOrder;
	LongWords;
	ThemeLetter;
	NoRepeats;
	TwoWords;
	DeadLetter;
	VowelDrought;
	HeavyLetters;
}

typedef BossInfo =
{
	var rule:BossRule;
	var name:String;

	/** `%` is replaced by the boss letter, for the rules that have one. */
	var about:String;

	/** The boss target is board 3's times this. */
	var targetMult:Float;
}

/**
 * Boss rules: what they're called, what they do and how they change the target. The board and
 * scoring code reads the rule from the run. Plain Haxe, so the tests can use it without Flixel.
 */
class Bosses
{
	/** The usual boss target bump over board 3. Rules that already make scoring harder use 1. */
	public static inline var BUMP = 1.5;

	public static inline var LOW_BUMP = 1.2;

	public static inline var TALL_ORDER_MULT = 2.25;

	/** Long Words: words shorter than this score half. */
	public static inline var LONG_FROM = 5;

	/** A word that breaks a word rule scores this many times. */
	public static inline var TAX = 0.5;

	/** Theme Letter: at least this many pegs carry the boss letter each round. */
	public static inline var THEME_PEGS = 3;

	/** Two Words: most words a round. */
	public static inline var MAX_WORDS = 2;

	/** Vowel Drought: vowel boost on the board (normally `Rules.VOWEL_BOOST`). */
	public static inline var DROUGHT_VOWELS = 0.5;

	/** Heavy Letters: the letters in `HEAVY` weigh this many times more. */
	public static inline var HEAVY_WEIGHT = 6.0;

	public static inline var HEAVY = "zxj";

	/** Wonky Pegs: the aim guide stops after this many peg hits, and each bounce turns up to this many degrees at random. */
	public static inline var WONKY_GUIDE_BOUNCES = 0;

	public static inline var WONKY_WOBBLE = 2.0;

	/** Split Board: no peg centre within this of the middle of the board. */
	public static inline var SPLIT_GAP = 80.0;

	public static var ALL:Array<BossInfo> = [
		{
			rule: SplitBoard,
			name: "SPLIT BOARD",
			about: "The middle of the board is empty. The pegs are squished to the sides.",
			targetMult: BUMP
		},
		{
			rule: ShortHanded,
			name: "SHORT HANDED",
			about: "One less shot each round.",
			targetMult: LOW_BUMP
		},
		{
			rule: WonkyPegs,
			name: "WONKY PEGS",
			about: "The aim guide stops at the first peg, and every bounce comes off a little crooked.",
			targetMult: BUMP
		},
		{
			rule: TallOrder,
			name: "TALL ORDER",
			about: "No tricks. Just a much higher target.",
			targetMult: TALL_ORDER_MULT
		},
		{
			rule: LongWords,
			name: "LONG WORDS",
			about: 'Words under $LONG_FROM letters score half.',
			targetMult: LOW_BUMP
		},
		{
			rule: ThemeLetter,
			name: "THEME LETTER",
			about: "Words without a % score half. There are always a few % pegs.",
			targetMult: LOW_BUMP
		},
		{
			rule: NoRepeats,
			name: "NO REPEATS",
			about: "A word scores once per board. Playing it again scores 0.",
			targetMult: BUMP
		},
		{
			rule: TwoWords,
			name: "TWO WORDS",
			about: 'At most $MAX_WORDS words a round.',
			targetMult: LOW_BUMP
		},
		{
			rule: DeadLetter,
			name: "DEAD LETTER",
			about: "% is stone: you can still use it, but it's worth 0 points.",
			targetMult: LOW_BUMP
		},
		{
			rule: VowelDrought,
			name: "VOWEL DROUGHT",
			about: "Half as many vowels on the board.",
			targetMult: LOW_BUMP
		},
		{
			rule: HeavyLetters,
			name: "HEAVY LETTERS",
			about: "Z, X and J turn up far more often.",
			targetMult: LOW_BUMP
		},
	];

	/** Letters Theme Letter picks from. */
	public static inline var THEME_LETTERS = "rstlnd";

	/** Letters Dead Letter picks from. */
	public static inline var DEAD_LETTERS = "rstlndea";

	public static function info(rule:BossRule):BossInfo
	{
		for (b in ALL)
			if (b.rule == rule)
				return b;
		return null;
	}

	/** What `rule` does, with its letter filled in. */
	public static function about(rule:BossRule, letter:String):String
		return StringTools.replace(info(rule).about, "%", letter.toUpperCase());

	/** A rule not in `used` (or any rule, once every one has been used). */
	public static function pick(used:Array<BossRule>, random:Void->Float):BossRule
	{
		var left = [for (b in ALL) if (used.indexOf(b.rule) < 0) b.rule];
		if (left.length == 0)
			left = [for (b in ALL) b.rule];
		return left[Std.int(random() * left.length)];
	}

	/** The letter a rule needs, or "" if it needs none. */
	public static function letterFor(rule:BossRule, random:Void->Float):String
	{
		return switch (rule)
		{
			case ThemeLetter: THEME_LETTERS.charAt(Std.int(random() * THEME_LETTERS.length));
			case DeadLetter: DEAD_LETTERS.charAt(Std.int(random() * DEAD_LETTERS.length));
			default: "";
		}
	}

	/**
	 * The boss's multiplier on a word's score from a word rule, or 1 if the word is fine. `played`
	 * is the words already played this board.
	 */
	public static function wordMult(rule:BossRule, letter:String, word:String, played:Array<String>):Float
	{
		return switch (rule)
		{
			case LongWords: word.length < LONG_FROM ? TAX : 1;
			case ThemeLetter: word.indexOf(letter) < 0 ? TAX : 1;
			case NoRepeats: played.indexOf(word) >= 0 ? 0 : 1;
			default: 1;
		}
	}
}
