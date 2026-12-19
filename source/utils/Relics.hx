package utils;

/** Passive, run-long effects. Beating a boss offers a pick of them. */
enum Relic
{
	LongHaul;
	ChainReaction;
	Opener;
	Combo;
	DeepPockets;
	Interest;
	SteadyHand;
	VowelMovement;
	LastWord;
	HeavyBall;
	SpareBall;
	ExtraHeart;
}

typedef RelicInfo =
{
	var kind:Relic;
	var name:String;
	var about:String;
}

/** The relics and their numbers. Plain Haxe, so the tests can use it without Flixel. */
class Relics
{
	public static inline var LONG_HAUL_FROM = 7;
	public static inline var LONG_HAUL_MULT = 1.0;
	public static inline var CHAIN_EVERY = 5;
	public static inline var OPENER_MULT = 1.5;
	public static inline var COMBO_PER_PEG = 0.1;
	public static inline var INTEREST_PER = 10;
	public static inline var INTEREST_MAX = 5;
	public static inline var LAST_WORD_MULT = 2.0;
	public static inline var HEAVY_RADIUS = 10.0;
	public static inline var HEAVY_GRAVITY = 1.3;
	public static inline var EXTRA_HEART_LIVES = 4;

	public static var ALL:Array<RelicInfo> = [
		{kind: LongHaul, name: "LONG HAUL", about: '$LONG_HAUL_FROM+ letter words get +1 length mult.'},
		{kind: ChainReaction, name: "CHAIN REACTION", about: 'Every ${CHAIN_EVERY}th peg hit in one shot becomes a double letter.'},
		{kind: Opener, name: "OPENER", about: "Your first word each round scores x1.5."},
		{kind: Combo, name: "COMBO", about: "Words score +0.1 mult for each peg hit in the shot their letters came from."},
		{kind: DeepPockets, name: "DEEP POCKETS", about: "Every pick offers one more card."},
		{kind: Interest, name: "INTEREST", about: 'At the end of each board, 1 coin per $INTEREST_PER you hold (up to $INTEREST_MAX).'},
		{kind: SteadyHand, name: "STEADY HAND", about: "The aim guide shows one more bounce."},
		{kind: VowelMovement, name: "VOWEL MOVEMENT", about: "Vowels are worth 1 more point."},
		{kind: LastWord, name: "LAST WORD", about: "A word that empties your rack scores x2."},
		{kind: HeavyBall, name: "HEAVY BALL", about: "A bigger ball that hits more pegs, but falls faster."},
		{kind: SpareBall, name: "SPARE BALL", about: "One more shot every round."},
		{kind: ExtraHeart, name: "EXTRA HEART", about: 'You can hold $EXTRA_HEART_LIVES lives instead of ${Run.START_LIVES}. Buy the extra one at a pick.'},
	];

	public static function info(kind:Relic):RelicInfo
	{
		for (r in ALL)
			if (r.kind == kind)
				return r;
		return null;
	}

	/** Up to `n` relics the run doesn't have yet and that aren't in `exclude`, no repeats. */
	public static function offers(owned:Array<Relic>, n:Int, exclude:Array<Relic>, random:Void->Float):Array<Relic>
	{
		var left = [for (r in ALL) if (owned.indexOf(r.kind) < 0 && exclude.indexOf(r.kind) < 0) r.kind];
		return [for (i in 0...n) if (left.length > 0) left.splice(Std.int(random() * left.length), 1)[0]];
	}

	/** Interest paid on `coins` held. */
	public static function interest(coins:Int):Int
	{
		var c = Std.int(coins / INTEREST_PER);
		return c > INTEREST_MAX ? INTEREST_MAX : c;
	}

	/** The Combo multiplier for a word whose letters came from shots with these hit counts. */
	public static function comboMult(shotHits:Array<Int>):Float
	{
		var most = 0;
		for (h in shotHits)
			if (h > most)
				most = h;
		return 1 + COMBO_PER_PEG * most;
	}
}
