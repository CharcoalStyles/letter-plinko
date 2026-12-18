package utils;

/** Passive, run-long effects. Big, rare and pricey: the shop offers one per visit. */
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
}

typedef RelicInfo =
{
	var kind:Relic;
	var name:String;
	var about:String;
	var price:Int;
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

	public static var ALL:Array<RelicInfo> = [
		{kind: LongHaul, name: "LONG HAUL", about: '$LONG_HAUL_FROM+ letter words get +1 length mult.', price: 30},
		{kind: ChainReaction, name: "CHAIN REACTION", about: 'Every ${CHAIN_EVERY}th peg hit in one shot becomes a double letter.', price: 30},
		{kind: Opener, name: "OPENER", about: "Your first word each round scores x1.5.", price: 25},
		{kind: Combo, name: "COMBO", about: "Words score +0.1 mult for each peg hit in the shot their letters came from.", price: 40},
		{kind: DeepPockets, name: "DEEP POCKETS", about: "Hold one more item.", price: 20},
		{kind: Interest, name: "INTEREST", about: 'At the end of each stage, 1 coin per $INTEREST_PER you hold (up to $INTEREST_MAX).', price: 25},
		{kind: SteadyHand, name: "STEADY HAND", about: "The aim guide shows one more bounce.", price: 25},
		{kind: VowelMovement, name: "VOWEL MOVEMENT", about: "Vowels are worth 1 more point.", price: 30},
		{kind: LastWord, name: "LAST WORD", about: "A word that empties your rack scores x2.", price: 30},
		{kind: HeavyBall, name: "HEAVY BALL", about: "A bigger ball that hits more pegs, but falls faster.", price: 25},
	];

	public static function info(kind:Relic):RelicInfo
	{
		for (r in ALL)
			if (r.kind == kind)
				return r;
		return null;
	}

	/** A relic the run doesn't have yet, or null if it has them all. */
	public static function offer(owned:Array<Relic>, random:Void->Float):Null<RelicInfo>
	{
		var left = [for (r in ALL) if (owned.indexOf(r.kind) < 0) r];
		return left.length == 0 ? null : left[Std.int(random() * left.length)];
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
