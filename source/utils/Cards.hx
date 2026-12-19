package utils;

import utils.Specials;

/**
 * Upgrade cards for the pick after each board. A card is a string id ("letter-e", "length-5",
 * "peg-gold", "pegs"...) and the run keeps the level each one is at. Taking a card you own
 * raises it a level; a card at its top level is no longer offered. What the levels add up to
 * is worked out by `Run.rebuild`. Plain Haxe, so the tests can use it without Flixel.
 */
class Cards
{
	/** Letter card: points added at levels 1, 2 and 3 (level 3 also gives the next letter that many). */
	public static var LETTER_POINTS = [3, 5, 5];

	/** Word mult peg card: the multiplier at each level. */
	public static var WORD_MULTS = [1.5, 1.75, 2.0];

	public static inline var PEGS_PER_LEVEL = 4;

	/** Coin prices of a level-up: the base by power tier, times the level it goes to (see `Run.levelPrice`). */
	public static inline var PRICE_CHEAP = 6;

	public static inline var PRICE_MID = 10;
	public static inline var PRICE_STRONG = 15;

	public static function basePrice(id:String):Int
	{
		if (id == "vowels" || id == "peg-bumper" || id.indexOf("letter-") == 0)
			return PRICE_CHEAP;
		if (id == "peg-word" || id == "peg-letter" || id == "peg-extra")
			return PRICE_STRONG;
		return PRICE_MID;
	}

	/** Peg cards: id, the peg it adds, top level, offer weight. */
	static var PEG_CARDS:Array<{id:String, max:Int, weight:Float}> = [
		{id: "peg-word", max: 3, weight: 6},
		{id: "peg-letter", max: 3, weight: 6},
		{id: "peg-gold", max: 3, weight: 5},
		{id: "peg-bomb", max: 3, weight: 4},
		{id: "peg-bumper", max: 3, weight: 3},
		{id: "peg-split", max: 2, weight: 3},
		{id: "peg-extra", max: 1, weight: 1.5},
	];

	/** Offer weight of a new letter card, and of a new length card (each stands for all of its kind). */
	static inline var LETTER_WEIGHT = 8.0;

	static inline var LENGTH_WEIGHT = 7.0;
	static inline var VOWELS_WEIGHT = 4.0;
	static inline var PEGS_WEIGHT = 5.0;

	/** At least one card is a level-up once you own this many upgrades that aren't maxed. */
	public static inline var LEVEL_UP_FROM = 2;

	public static function maxLevel(id:String):Int
	{
		if (id == "pegs")
			return Std.int((Run.MAX_PEGS - Run.START_PEGS) / PEGS_PER_LEVEL);
		for (p in PEG_CARDS)
			if (p.id == id)
				return p.max;
		return 3;
	}

	static function weight(id:String):Float
	{
		if (id == "pegs")
			return PEGS_WEIGHT;
		if (id == "vowels")
			return VOWELS_WEIGHT;
		if (id.indexOf("letter-") == 0)
			return LETTER_WEIGHT;
		if (id.indexOf("length-") == 0)
			return LENGTH_WEIGHT;
		for (p in PEG_CARDS)
			if (p.id == id)
				return p.weight;
		return 1;
	}

	/** The letter or length in "letter-e" or "length-5". */
	static function arg(id:String):String
		return id.substr(id.indexOf("-") + 1);

	/** The letter after `ch`, wrapping z to a. */
	public static function nextLetter(ch:String):String
		return String.fromCharCode((ch.charCodeAt(0) - 97 + 1) % 26 + 97);

	/** The peg kind a peg card adds at `level`, or null if `id` isn't a peg card. */
	public static function pegKind(id:String, level:Int):Null<PegKind>
	{
		return switch (id)
		{
			case "peg-word": WordMult(WORD_MULTS[level - 1]);
			case "peg-letter": LetterMult(level + 1);
			case "peg-gold": Gold;
			case "peg-bomb": Bomb;
			case "peg-bumper": Bumper;
			case "peg-split": Split;
			case "peg-extra": ExtraBall;
			default: null;
		}
	}

	/** True for the peg cards that add one more peg of their kind per level (rather than improving one). */
	public static function stacks(id:String):Bool
		return id != "peg-word" && id != "peg-letter" && pegKind(id, 1) != null;

	public static function name(id:String):String
	{
		if (id == "pegs")
			return "MORE PEGS";
		if (id == "vowels")
			return "VOWELS";
		if (id.indexOf("letter-") == 0)
			return 'LETTER ${arg(id).toUpperCase()}';
		if (id.indexOf("length-") == 0)
		{
			var n = Std.parseInt(arg(id));
			return '$n${n == Rules.SCORE_RAMP.length - 1 ? "+" : ""} LETTER WORDS';
		}
		var k = pegKind(id, 1);
		return switch (k)
		{
			case WordMult(_): "WORD MULT PEG";
			case LetterMult(_): "LETTER MULT PEG";
			case Gold: "GOLD PEG";
			case Bomb: "BOMB PEG";
			case Bumper: "BUMPER";
			case Split: "MULTIBALL PEG";
			case ExtraBall: "EXTRA BALL PEG";
			default: id.toUpperCase();
		}
	}

	/** What taking the card at `level` gives (the whole effect at that level, not the change). */
	public static function about(id:String, level:Int):String
	{
		if (id == "pegs")
			return '${Run.START_PEGS + PEGS_PER_LEVEL * level} pegs on the board (from ${Run.START_PEGS + PEGS_PER_LEVEL * (level - 1)}).';
		if (id == "vowels")
			return 'Vowels are worth $level more ${level == 1 ? "point" : "points"}.';
		if (id.indexOf("letter-") == 0)
		{
			var ch = arg(id).toUpperCase();
			var p = LETTER_POINTS[level - 1];
			return level >= 3 ? '$ch and ${nextLetter(arg(id)).toUpperCase()} are worth $p more points.' : '$ch is worth $p more points.';
		}
		if (id.indexOf("length-") == 0)
			return '+${Letters.LEVEL_BASE * level} points and +${Math.round(Letters.LEVEL_MULT * level * 10) / 10} length mult.';
		return switch (pegKind(id, level))
		{
			case WordMult(m): 'A peg whose word scores x$m.';
			case LetterMult(m): 'A peg whose letter counts x$m.';
			case Gold: '$level gold ${level == 1 ? "peg" : "pegs"}: use the letter in a word for coins.';
			case Bomb: '$level ${level == 1 ? "bomb" : "bombs"}: also collects the pegs around it.';
			case Bumper: '$level ${level == 1 ? "bumper" : "bumpers"}: big, bouncy, no letter.';
			case Split: '$level multiball ${level == 1 ? "peg" : "pegs"}: splits off a second ball.';
			case ExtraBall: "A peg that gives one more shot when hit.";
			default: "";
		}
	}

	/**
	 * `n` cards to offer, no repeats and none in `exclude`. `levels` is what the run owns. Each
	 * card owned and not maxed can come up as a level-up; new cards come up by weight (one new
	 * letter and one new length card stand for all of their kind). Once `LEVEL_UP_FROM` owned
	 * cards can level up, at least one card is a level-up.
	 */
	public static function offers(levels:Map<String, Int>, n:Int, exclude:Array<String>, random:Void->Float):Array<String>
	{
		inline function level(id:String):Int
			return levels.exists(id) ? levels.get(id) : 0;
		var out:Array<String> = [];
		var taken = (id:String) -> out.indexOf(id) >= 0 || exclude.indexOf(id) >= 0;

		var ups = [for (id in levels.keys()) if (level(id) > 0 && level(id) < maxLevel(id) && !taken(id)) id];
		ups.sort((a, b) -> a < b ? -1 : 1); // map order isn't fixed; sort so a seeded random repeats

		// pools of new cards; a family entry draws one of its members
		function newLetter():Null<String>
		{
			var left = [for (i in 0...26) 'letter-${String.fromCharCode(97 + i)}'].filter(id -> level(id) == 0 && !taken(id));
			return left.length == 0 ? null : left[Std.int(random() * left.length)];
		}
		function newLength():Null<String>
		{
			var left = [for (i in Rules.MIN_WORD_LENGTH...Rules.SCORE_RAMP.length) 'length-$i'].filter(id -> level(id) == 0 && !taken(id));
			return left.length == 0 ? null : left[Std.int(random() * left.length)];
		}
		var singles = ["vowels", "pegs"].concat([for (p in PEG_CARDS) p.id]);

		var guard = 0;
		while (out.length < n && guard++ < 200)
		{
			var pool:Array<{w:Float, get:Void->Null<String>}> = [];
			for (id in ups)
				if (!taken(id))
					pool.push({w: weight(id), get: () -> id});
			for (id in singles)
				if (level(id) == 0 && !taken(id))
					pool.push({w: weight(id), get: () -> id});
			pool.push({w: LETTER_WEIGHT, get: newLetter});
			pool.push({w: LENGTH_WEIGHT, get: newLength});
			var total = 0.0;
			for (p in pool)
				total += p.w;
			var r = random() * total;
			var pick = pool[pool.length - 1];
			for (p in pool)
			{
				r -= p.w;
				if (r < 0)
				{
					pick = p;
					break;
				}
			}
			var id = pick.get();
			if (id != null && !taken(id))
				out.push(id);
		}

		var hasUp = false;
		for (id in out)
			if (level(id) > 0)
				hasUp = true;
		var spare = [for (id in ups) if (!taken(id)) id];
		if (!hasUp && ups.length >= LEVEL_UP_FROM && spare.length > 0 && out.length > 0)
			out[out.length - 1] = spare[Std.int(random() * spare.length)];
		return out;
	}
}
