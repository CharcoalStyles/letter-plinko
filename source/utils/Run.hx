package utils;

import utils.Items;
import utils.Relics;
import utils.Specials;

/** What a board upgrade in the shop does. */
enum Upgrade
{
	MorePegs;
	ExtraShot;
	ExtraRound;
}

/**
 * One run: a chain of stages, each a few rounds long with a score target, and a shop
 * between stages. Holds everything that carries from stage to stage (coins and upgrades).
 * Plain Haxe, so the tests can use it without Flixel.
 */
class Run
{
	/** Stage targets for the run proper. Clearing the last one finishes the run; after that is endless. */
	public static var TARGETS = [100, 160, 250, 400, 600];

	/** Endless: each target is the last one times this, plus `ENDLESS_STEP` for each endless stage before it. */
	public static inline var ENDLESS_MULT = 2.0;

	public static inline var ENDLESS_STEP = 0.2;

	public static inline var START_PEGS = 24;
	public static inline var MAX_PEGS = 48;
	public static inline var PEGS_PER_UPGRADE = 4;

	// Coins. First-pass numbers, to be tuned.

	/** For clearing a stage. */
	public static inline var COINS_STAGE = 8;

	/** For a round that ends with every collected letter used in words. */
	public static inline var COINS_CLEAN_RACK = 20;

	/** For each letter past this many in a word. */
	public static inline var LONG_WORD_FROM = 5;

	/** For each 10% over the stage target, up to `COINS_OVER_MAX`. */
	public static inline var COINS_OVER_MAX = 10;

	/** 1-based. */
	public var stage(default, null) = 1;

	public var coins = 0;
	public var pegs(default, null) = START_PEGS;
	public var shots(default, null) = Rules.SHOTS_PER_ROUND;
	public var rounds(default, null) = Rules.ROUNDS;

	/** Special pegs bought. Each round they replace that many ordinary pegs on the board. */
	public var pool(default, null):Array<PegKind> = [];

	/** Extra points per letter, from letter level-ups. */
	public var letterBonus(default, null):Map<String, Int> = [];

	/** Level-ups per word length row (see `Letters.lengthKey`). */
	public var lengthLevels(default, null):Map<Int, Int> = [];

	/** Consumables held, up to `slots`. */
	public var consumables(default, null):Array<Consumable> = [];

	public var slots = Items.CONSUMABLE_SLOTS;

	public var relics(default, null):Array<Relic> = [];

	/** Score from every stage so far, for the best-run record. */
	public var total = 0;

	/** How many of each upgrade have been bought (prices go up with each). */
	var bought:Map<Upgrade, Int> = [MorePegs => 0, ExtraShot => 0, ExtraRound => 0];

	public function new() {}

	/** True once the five stages of the run proper are done. */
	public var endless(get, never):Bool;

	function get_endless()
		return stage > TARGETS.length;

	public function target():Int
		return targetFor(stage);

	/** The score needed to clear `stage` (1-based). */
	public static function targetFor(stage:Int):Int
	{
		if (stage <= TARGETS.length)
			return TARGETS[stage - 1];
		var t:Float = TARGETS[TARGETS.length - 1];
		for (i in 0...stage - TARGETS.length)
			t *= ENDLESS_MULT + ENDLESS_STEP * i;
		// round to a tidy number
		return Math.round(t / 10) * 10;
	}

	/** Coins a played word earns on top of its score: 1 for each letter past `LONG_WORD_FROM`. */
	public static function wordCoins(word:String):Int
		return word.length > LONG_WORD_FROM ? word.length - LONG_WORD_FROM : 0;

	/** Coins for beating the target: 1 for each 10% over, capped. */
	public static function overCoins(score:Int, target:Int):Int
	{
		if (score <= target)
			return 0;
		var c = Std.int((score - target) * 10 / target);
		return c > COINS_OVER_MAX ? COINS_OVER_MAX : c;
	}

	/** Bonus points for tiles left on the rack: half their letter points, rounded down. */
	public static function leftoverBonus(points:Int):Int
		return Std.int(points / 2);

	/** Moves on to the next stage. */
	public function nextStage(stageScore:Int)
	{
		total += stageScore;
		stage++;
	}

	/** What `u` costs now, or -1 if it can't be bought any more. */
	public function price(u:Upgrade):Int
	{
		var n = bought.get(u);
		return switch (u)
		{
			case MorePegs: pegs >= MAX_PEGS ? -1 : 6 + 4 * n;
			case ExtraShot: 15 * (n + 1);
			case ExtraRound: 20 * (n + 1);
		}
	}

	/** Buys a special peg into the pool if there are enough coins. True if it was bought. */
	public function buySpecial(s:SpecialInfo):Bool
	{
		if (coins < s.price)
			return false;
		coins -= s.price;
		pool.push(s.kind);
		return true;
	}

	/** Buys a letter level-up: each of its letters scores 1 more point. True if bought. */
	public function buyLetters(o:LetterOffer):Bool
	{
		if (coins < o.price)
			return false;
		coins -= o.price;
		for (i in 0...o.letters.length)
		{
			var ch = o.letters.charAt(i);
			letterBonus.set(ch, (letterBonus.exists(ch) ? letterBonus.get(ch) : 0) + 1);
		}
		return true;
	}

	public function lengthLevel(key:Int):Int
		return lengthLevels.exists(key) ? lengthLevels.get(key) : 0;

	/** Buys a level for the word length row `key`. True if bought. */
	public function buyLength(key:Int):Bool
	{
		var p = Items.lengthPrice(lengthLevel(key));
		if (coins < p)
			return false;
		coins -= p;
		lengthLevels.set(key, lengthLevel(key) + 1);
		return true;
	}

	public function has(r:Relic):Bool
		return relics.indexOf(r) >= 0;

	/** Buys a relic. Some take effect right away. True if bought. */
	public function buyRelic(r:RelicInfo):Bool
	{
		if (coins < r.price || has(r.kind))
			return false;
		coins -= r.price;
		relics.push(r.kind);
		switch (r.kind)
		{
			case DeepPockets:
				slots++;
			case VowelMovement:
				buyLetters({letters: "aeiou", price: 0});
			default:
		}
		return true;
	}

	/** Buys a consumable if there's a free slot. True if bought. */
	public function buyConsumable(c:ConsumableInfo):Bool
	{
		if (coins < c.price || consumables.length >= slots)
			return false;
		coins -= c.price;
		consumables.push(c.kind);
		return true;
	}

	/** Buys `u` if there are enough coins. True if it was bought. */
	public function buy(u:Upgrade):Bool
	{
		var p = price(u);
		if (p < 0 || coins < p)
			return false;
		coins -= p;
		bought.set(u, bought.get(u) + 1);
		switch (u)
		{
			case MorePegs:
				pegs += PEGS_PER_UPGRADE;
			case ExtraShot:
				shots++;
			case ExtraRound:
				rounds++;
		}
		return true;
	}
}
