package utils;

/** One-use items, held between rounds and used while aiming. */
enum Consumable
{
	/** 3 random pegs on the board become double letter pegs. */
	Charm;

	/** 3 random pegs on the board turn gold. */
	Midas;

	/** One more shot this round. */
	Spare;

	/** Every peg left on the board gets a new letter. */
	Reroll;

	/** The next word played this round scores double. */
	Echo;
}

typedef ConsumableInfo =
{
	var kind:Consumable;
	var name:String;

	/** Short label for its button on the board. */
	var tag:String;

	var about:String;
	var price:Int;
}

/** A letter level-up for sale: every letter in `letters` scores 1 more point for the rest of the run. */
typedef LetterOffer =
{
	var letters:String;
	var price:Int;
}

/**
 * The shop's other shelves: consumables, letter level-ups and length level-ups. Plain Haxe, so
 * the tests can use it without Flixel. `random` arguments return a float in [0, 1).
 */
class Items
{
	public static inline var CONSUMABLE_SLOTS = 2;

	public static var CONSUMABLES:Array<ConsumableInfo> = [
		{kind: Charm, name: "CHARM", tag: "2L", about: "3 random pegs turn double letter.", price: 5},
		{kind: Midas, name: "MIDAS", tag: "$", about: "3 random pegs turn gold.", price: 5},
		{kind: Spare, name: "SPARE BALL", tag: "+1", about: "One more shot this round.", price: 6},
		{kind: Reroll, name: "REROLL", tag: "RR", about: "New letters for every peg left.", price: 3},
		{kind: Echo, name: "ECHO", tag: "x2", about: "Your next word this round scores x2.", price: 6},
	];

	public static function consumable(kind:Consumable):ConsumableInfo
	{
		for (c in CONSUMABLES)
			if (c.kind == kind)
				return c;
		return null;
	}

	public static inline var SINGLE_LETTER_PRICE = 4;
	public static inline var GROUP_PRICE = 10;
	public static inline var VOWELS_PRICE = 12;

	/** Price of a length level-up, given the level that row is at now. */
	public static function lengthPrice(level:Int):Int
		return 8 + 4 * level;

	/** `n` consumables to sell, no repeats. */
	public static function consumableOffers(n:Int, random:Void->Float):Array<ConsumableInfo>
	{
		var left = CONSUMABLES.copy();
		return [for (i in 0...n) if (left.length > 0) left.splice(Std.int(random() * left.length), 1)[0]];
	}

	/** One single-letter level-up and one group (a run of 4 letters, or the vowels). */
	public static function letterOffers(random:Void->Float):Array<LetterOffer>
	{
		var abc = "abcdefghijklmnopqrstuvwxyz";
		var single = abc.charAt(Std.int(random() * 26));
		var group = if (random() < 0.3) {letters: "aeiou", price: VOWELS_PRICE} else
		{
			var start = Std.int(random() * 23);
			{letters: abc.substr(start, 4), price: GROUP_PRICE};
		}
		return [{letters: single, price: SINGLE_LETTER_PRICE}, group];
	}
}
