package utils;

import utils.Bosses;
import utils.Relics;
import utils.Specials;

/** How a board went, kept with the pick so the pick screen can show it after a reload. */
typedef BoardResult =
{
	var act:Int;
	var board:Int;
	var score:Int;
	var target:Int;
	var cleared:Bool;

	/** Coins for clearing, for going over the target, and from Interest. */
	var clearCoins:Int;

	var overCoins:Int;
	var interest:Int;
	var lostLife:Bool;

	/** True if the board ended the run (a lost boss, or the last life gone). */
	var ended:Bool;

	/** True if it was the last act's boss: the run is won, and endless is next. */
	var won:Bool;
}

/** The pick after a board, saved with the run so reopening the game shows the same cards. */
typedef Pick =
{
	/** Relic names after a boss, card ids after a normal board. */
	var relic:Bool;

	var offers:Array<String>;

	/** The card id marked to come back next pick, or "". */
	var frozen:String;

	/** Cards bought on top of the usual number (0 to `MAX_EXTRA`). */
	var extra:Int;

	var rerolls:Int;

	/** Cards taken so far (the first is free, more cost coins). Upgrade picks only. */
	var taken:Array<String>;

	/** The letter shop: letters on offer (`SHOP_LETTERS` of them), and the ones bought from it. */
	var shop:Array<String>;

	var shopBought:Array<String>;

	var result:BoardResult;
}

/**
 * One run: `ACTS` acts of `BOARDS` boards, the last board of each act a boss. Each board is a
 * few rounds against a score target. After a normal board you pick an upgrade card, after a
 * boss a relic. Holds everything that carries from board to board, and saves to and loads
 * from plain data. Plain Haxe, so the tests can use it without Flixel.
 */
class Run
{
	public static inline var ACTS = 5;
	public static inline var BOARDS = 4;

	/** Board 1 of act 1. Each board is `BOARD_RAMP` times the last; each act starts `ACT_RAMP` times the one before. */
	public static inline var BASE_TARGET = 80;

	public static inline var BOARD_RAMP = 1.5;
	public static inline var ACT_RAMP = 2.5;

	public static inline var START_PEGS = 24;
	public static inline var MAX_PEGS = 48;

	public static inline var START_LIVES = 3;

	/** Cards offered after a board, and after a lost one. */
	public static inline var PICK_CARDS = 3;

	public static inline var PICK_CARDS_LOST = 2;
	public static inline var RELIC_CARDS = 3;

	// Coins. First-pass numbers, to be tuned.

	/** For clearing a board. */
	public static inline var COINS_BOARD = 10;

	/** For a round that ends with every collected letter used in words. */
	public static inline var COINS_CLEAN_RACK = 5;

	/** For each letter past this many in a word. */
	public static inline var LONG_WORD_FROM = 5;

	/** For each 10% over the board target, up to `COINS_OVER_MAX`. */
	public static inline var COINS_OVER_MAX = 20;

	/** A life costs `LIFE_PRICE`, then `LIFE_STEP` more for each one bought before in the run. */
	public static inline var LIFE_PRICE = 20;

	public static inline var LIFE_STEP = 15;

	/** Up to `MAX_EXTRA` more cards in a pick: the first costs `EXTRA_PRICE`, the second `EXTRA_PRICE_2`. */
	public static inline var MAX_EXTRA = 2;

	public static inline var EXTRA_PRICE = 8;
	public static inline var EXTRA_PRICE_2 = 12;

	/** A reroll costs `REROLL_PRICE`, then `REROLL_STEP` more for each reroll in the same pick. */
	public static inline var REROLL_PRICE = 5;

	public static inline var REROLL_STEP = 2;

	/** A 2nd and 3rd card from the same pick. */
	public static var EXTRA_PICK_PRICES = [12, 24];

	/**
	 * Added to every coin purchase (level-ups, extra picks, extra cards, rerolls) for each one
	 * made before it this run. Buying a life doesn't count and isn't taxed.
	 */
	public static inline var PURCHASE_TAX = 3;

	/**
	 * Letter shop: a +1 for a letter costs `LETTER_PRICE`, then `LETTER_STEP` more for each +1 that
	 * letter already has. Letter buys aren't taxed and don't add to `PURCHASE_TAX`.
	 */
	public static inline var SHOP_LETTERS = 5;

	public static inline var LETTER_PRICE = 3;
	public static inline var LETTER_STEP = 2;

	/** Letters the shop never sells. */
	static inline var VOWELS = "aeiou";

	/** 1-based. */
	public var act(default, null) = 1;

	/** 1-based, `BOARDS` is the boss. */
	public var board(default, null) = 1;

	public var lives(default, null) = START_LIVES;
	public var coins = 0;

	/** Score from every board so far, for the best-run record. */
	public var total(default, null) = 0;

	/** Level of each upgrade card taken (see `Cards`). */
	public var levels(default, null):Map<String, Int> = [];

	public var relics(default, null):Array<Relic> = [];

	/** +1s bought for each letter in the letter shop this run. */
	public var letterUps(default, null):Map<String, Int> = [];

	/** This act's boss rule, and its letter for the rules that have one. */
	public var boss(default, null):BossRule;

	public var bossLetter(default, null) = "";

	var usedBosses:Array<BossRule> = [];

	var livesBought = 0;

	/** Coin purchases so far this run, for `PURCHASE_TAX`. */
	public var purchases(default, null) = 0;

	/** A card frozen at the last pick, offered again at the next. */
	var frozen = "";

	/** The pick waiting to be made, or null while a board is being played. */
	public var pick(default, null):Null<Pick> = null;

	/** Set once the last act's boss is beaten. */
	public var won(default, null) = false;

	// Worked out from `levels` and `relics` by `rebuild`.

	/** Extra points per letter. `Letters` reads this map, so it is refilled, never replaced. */
	public var letterBonus(default, null):Map<String, Int> = [];

	/** Level per word length row (see `Letters.lengthKey`). Refilled, never replaced. */
	public var lengthLevels(default, null):Map<Int, Int> = [];

	/** Special pegs. Each round they replace that many ordinary pegs on the board. */
	public var pool(default, null):Array<PegKind> = [];

	public var pegs(default, null) = START_PEGS;

	public function new(?random:Void->Float)
	{
		newBoss(random == null ? Math.random : random);
		rebuild();
	}

	public var endless(get, never):Bool;

	function get_endless()
		return act > ACTS;

	public var isBoss(get, never):Bool;

	function get_isBoss()
		return board == BOARDS;

	/** Boards reached, counting from 1, for the best-run record. */
	public var boardNumber(get, never):Int;

	function get_boardNumber()
		return (act - 1) * BOARDS + board;

	public var maxLives(get, never):Int;

	function get_maxLives()
		return has(ExtraHeart) ? Relics.EXTRA_HEART_LIVES : START_LIVES;

	public var shots(get, never):Int;

	function get_shots()
		return Rules.SHOTS_PER_ROUND + (has(SpareBall) ? 1 : 0) - (isBoss && boss == ShortHanded ? 1 : 0);

	public var rounds(get, never):Int;

	function get_rounds()
		return Rules.ROUNDS;

	public function target():Int
		return targetFor(act, board, boss);

	/** The score to reach on `board` of `act`. A boss board's target depends on its `rule`. */
	public static function targetFor(act:Int, board:Int, ?rule:BossRule):Int
	{
		var b = board < BOARDS ? board : BOARDS - 1;
		var t = BASE_TARGET * Math.pow(ACT_RAMP, act - 1) * Math.pow(BOARD_RAMP, b - 1);
		if (board >= BOARDS)
			t *= rule == null ? Bosses.BUMP : Bosses.info(rule).targetMult;
		return Math.round(t / 5) * 5;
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

	public function has(r:Relic):Bool
		return relics.indexOf(r) >= 0;

	public function level(id:String):Int
		return levels.exists(id) ? levels.get(id) : 0;

	/** +1s bought for letter `ch` this run. */
	public function letterUp(ch:String):Int
		return letterUps.exists(ch) ? letterUps.get(ch) : 0;

	function newBoss(random:Void->Float)
	{
		boss = Bosses.pick(usedBosses, random);
		usedBosses.push(boss);
		bossLetter = Bosses.letterFor(boss, random);
	}

	/** Works out letter bonuses, length levels, the peg pool and peg count from the cards and relics held. */
	public function rebuild()
	{
		letterBonus.clear();
		lengthLevels.clear();
		pool = [];
		pegs = START_PEGS;
		function addPoints(ch:String, p:Int)
			letterBonus.set(ch, (letterBonus.exists(ch) ? letterBonus.get(ch) : 0) + p);

		var ids = [for (id in levels.keys()) id];
		ids.sort((a, b) -> a < b ? -1 : 1);
		for (id in ids)
		{
			var l = level(id);
			if (l <= 0)
				continue;
			if (id == "pegs")
				pegs = START_PEGS + Cards.PEGS_PER_LEVEL * l;
			else if (id == "vowels")
				for (ch in "aeiou".split(""))
					addPoints(ch, l);
			else if (id.indexOf("length-") == 0)
				lengthLevels.set(Std.parseInt(id.substr(7)), l);
			else if (Cards.stacks(id))
				for (i in 0...l)
					pool.push(Cards.pegKind(id, 1));
			else if (Cards.pegKind(id, l) != null)
				pool.push(Cards.pegKind(id, l));
		}
		for (ch in letterUps.keys())
			addPoints(ch, letterUps.get(ch));
		if (has(VowelMovement))
			for (ch in "aeiou".split(""))
				addPoints(ch, 1);
		if (pegs > MAX_PEGS)
			pegs = MAX_PEGS;
	}

	/** Debug builds: jumps to this act's boss board, with the next boss rule in the list. */
	public function debugNextBoss()
	{
		var i = Bosses.ALL.indexOf(Bosses.info(boss));
		boss = Bosses.ALL[(i + 1) % Bosses.ALL.length].rule;
		bossLetter = Bosses.letterFor(boss, Math.random);
		board = BOARDS;
		pick = null;
	}

	/**
	 * Ends the board with `score`: pays coins, takes a life if it was lost, moves on to the next
	 * board, and sets up the pick (unless the run is over). Returns how it went.
	 */
	public function finishBoard(score:Int, ?random:Void->Float):BoardResult
	{
		if (random == null)
			random = Math.random;
		var target = target();
		var cleared = score >= target;
		var r:BoardResult = {
			act: act,
			board: board,
			score: score,
			target: target,
			cleared: cleared,
			clearCoins: cleared ? COINS_BOARD : 0,
			overCoins: overCoins(score, target),
			interest: has(Interest) ? Relics.interest(coins) : 0,
			lostLife: false,
			ended: false,
			won: false
		};
		total += score;
		if (!cleared)
		{
			if (isBoss)
				r.ended = true;
			else
			{
				lives--;
				r.lostLife = true;
				r.ended = lives <= 0;
			}
		}
		if (r.ended)
			return r;
		coins += r.clearCoins + r.overCoins + r.interest;

		var bossBeaten = isBoss;
		if (bossBeaten && act == ACTS)
			won = r.won = true;
		if (bossBeaten)
		{
			act++;
			board = 1;
			newBoss(random);
		}
		else
			board++;

		pick = {
			relic: bossBeaten,
			offers: [],
			frozen: "",
			extra: 0,
			rerolls: 0,
			taken: [],
			shop: [],
			shopBought: [],
			result: r
		};
		deal(random);
		pick.shop = shopLetters(random);
		return r;
	}

	/** How many cards the pick shows, before any bought. */
	function baseCards():Int
	{
		if (pick.relic)
			return RELIC_CARDS + (has(DeepPockets) ? 1 : 0);
		return (pick.result.cleared ? PICK_CARDS : PICK_CARDS_LOST) + (has(DeepPockets) ? 1 : 0);
	}

	/** Fills the pick up to its size: the card frozen last time (if it can still be taken) first, then fresh ones. */
	function deal(random:Void->Float)
	{
		var n = baseCards() + pick.extra;
		if (pick.relic)
		{
			var have = [for (o in pick.offers) Type.createEnum(Relic, o)];
			for (r in Relics.offers(relics, n - pick.offers.length, have, random))
				pick.offers.push(Type.enumConstructor(r));
			return;
		}
		if (frozen != "" && pick.offers.length == 0 && level(frozen) < Cards.maxLevel(frozen))
			pick.offers.push(frozen);
		frozen = "";
		for (id in Cards.offers(levels, n - pick.offers.length, pick.offers, random))
			pick.offers.push(id);
	}

	/**
	 * `SHOP_LETTERS` different letters for the letter shop, in a..z order. If any letters have been
	 * bought this run, one of them is always on offer, so a few letters can be built up. Vowels
	 * aren't sold: they go up with the VOWELS card.
	 */
	public function shopLetters(random:Void->Float):Array<String>
	{
		var left = [for (i in 0...26) String.fromCharCode(97 + i)].filter(ch -> VOWELS.indexOf(ch) < 0);
		var out = [];
		function draw(from:Array<String>)
		{
			var ch = from[Std.int(random() * from.length)];
			out.push(ch);
			left.remove(ch);
		}
		var owned = [for (ch in left) if (letterUp(ch) > 0) ch];
		if (owned.length > 0)
			draw(owned);
		while (out.length < SHOP_LETTERS && left.length > 0)
			draw(left);
		out.sort((a, b) -> a < b ? -1 : 1);
		return out;
	}

	/** Price of a +1 for `ch` from the shop, or -1 if it isn't on offer or was already bought from it. */
	public function letterPrice(ch:String):Int
	{
		if (pick == null || pick.shop == null || pick.shop.indexOf(ch) < 0 || pick.shopBought.indexOf(ch) >= 0)
			return -1;
		return LETTER_PRICE + LETTER_STEP * letterUp(ch);
	}

	/** Buys a +1 for `ch` from the letter shop. Not taxed, and doesn't count toward the tax. */
	public function buyLetter(ch:String):Bool
	{
		var p = letterPrice(ch);
		if (p < 0 || coins < p)
			return false;
		coins -= p;
		pick.shopBought.push(ch);
		letterUps.set(ch, letterUp(ch) + 1);
		rebuild();
		return true;
	}

	public function lifePrice():Int
		return LIFE_PRICE + LIFE_STEP * livesBought;

	public function canBuyLife():Bool
		return lives < maxLives && coins >= lifePrice();

	public function buyLife():Bool
	{
		if (!canBuyLife())
			return false;
		coins -= lifePrice();
		livesBought++;
		lives++;
		return true;
	}

	/** Price of one more card in this pick, or -1 if no more can be bought. */
	public function extraPrice():Int
		return pick == null || pick.extra >= MAX_EXTRA || takenCount() > 0 ? -1 : (pick.extra == 0 ? EXTRA_PRICE : EXTRA_PRICE_2) + tax();

	public function buyExtra(?random:Void->Float):Bool
	{
		var p = extraPrice();
		if (p < 0 || coins < p)
			return false;
		var before = pick.offers.length;
		pick.extra++;
		deal(random == null ? Math.random : random);
		if (pick.offers.length == before)
		{
			// nothing left to offer: don't charge
			pick.extra--;
			return false;
		}
		coins -= p;
		purchases++;
		return true;
	}

	public function rerollPrice():Int
		return pick == null || takenCount() > 0 ? -1 : REROLL_PRICE + REROLL_STEP * pick.rerolls + tax();

	/** What `PURCHASE_TAX` adds to the next coin purchase. */
	public function tax():Int
		return PURCHASE_TAX * purchases;

	function takenCount():Int
		return pick == null || pick.taken == null ? 0 : pick.taken.length;

	/** Price of levelling up an owned upgrade with coins, or -1 if it can't be (not owned, or maxed). */
	public function levelPrice(id:String):Int
	{
		var l = level(id);
		if (l <= 0 || l >= Cards.maxLevel(id))
			return -1;
		return Cards.basePrice(id) * (l + 1) + tax();
	}

	public function buyLevel(id:String):Bool
	{
		var p = levelPrice(id);
		if (p < 0 || coins < p)
			return false;
		coins -= p;
		purchases++;
		levels.set(id, level(id) + 1);
		rebuild();
		return true;
	}

	/** Upgrades owned, sorted by name. */
	public function owned():Array<String>
	{
		var ids = [for (id in levels.keys()) if (level(id) > 0) id];
		ids.sort((a, b) -> Cards.name(a) < Cards.name(b) ? -1 : 1);
		return ids;
	}

	/** Price of taking another card from this pick, -1 if none can be (nothing taken yet, or the most already). */
	public function extraPickPrice():Int
	{
		var n = takenCount();
		if (pick == null || pick.relic || n == 0 || n > EXTRA_PICK_PRICES.length)
			return -1;
		return EXTRA_PICK_PRICES[n - 1] + tax();
	}

	/** True once the pick's free card has been taken (an upgrade pick then waits for `finishPick`). */
	public function pickTaken(id:String):Bool
		return pick != null && pick.taken != null && pick.taken.indexOf(id) >= 0;

	/** New cards for the pick, keeping the frozen one. */
	public function reroll(?random:Void->Float):Bool
	{
		var p = rerollPrice();
		if (p < 0 || coins < p)
			return false;
		coins -= p;
		pick.rerolls++;
		purchases++;
		var keep = pick.frozen;
		if (pick.relic)
		{
			var old = pick.offers;
			pick.offers = [];
			var n = baseCards() + pick.extra;
			var fresh = Relics.offers(relics, n, [for (o in old) Type.createEnum(Relic, o)], random == null ? Math.random : random);
			// too few relics left to avoid the old ones: fill up with them again
			for (o in old)
				if (fresh.length < n)
					fresh.push(Type.createEnum(Relic, o));
			pick.offers = [for (r in fresh) Type.enumConstructor(r)];
			return true;
		}
		var old = pick.offers.copy();
		pick.offers = keep == "" ? [] : [keep];
		var n = baseCards() + pick.extra;
		for (id in Cards.offers(levels, n - pick.offers.length, pick.offers.concat(old), random == null ? Math.random : random))
			pick.offers.push(id);
		// not enough new cards: allow the old ones back
		if (pick.offers.length < n)
			for (id in Cards.offers(levels, n - pick.offers.length, pick.offers, random == null ? Math.random : random))
				pick.offers.push(id);
		return true;
	}

	/** Marks `id` to be offered again at the next pick (or unmarks it). Only one card can be frozen. */
	public function toggleFreeze(id:String)
	{
		if (pick == null || pick.relic || pick.offers.indexOf(id) < 0)
			return;
		pick.frozen = pick.frozen == id ? "" : id;
	}

	/**
	 * Takes card or relic `id` from the pick: the first is free, more cards cost `extraPickPrice`.
	 * A relic ends the pick; an upgrade pick stays open for more until `finishPick`. False if it
	 * can't be taken.
	 */
	public function take(id:String):Bool
	{
		if (pick == null || pick.offers.indexOf(id) < 0 || pickTaken(id))
			return false;
		if (pick.relic)
		{
			addRelic(Type.createEnum(Relic, id));
			pick = null;
			return true;
		}
		if (pick.taken == null)
			pick.taken = [];
		if (pick.taken.length > 0)
		{
			var p = extraPickPrice();
			if (p < 0 || coins < p)
				return false;
			coins -= p;
			purchases++;
		}
		pick.taken.push(id);
		if (pick.frozen == id)
			pick.frozen = "";
		levels.set(id, level(id) + 1);
		rebuild();
		return true;
	}

	/** Closes an upgrade pick once at least one card is taken; a frozen card waits for the next pick. */
	public function finishPick():Bool
	{
		if (pick == null || pick.relic || takenCount() == 0)
			return false;
		if (pick.frozen != "")
			frozen = pick.frozen;
		pick = null;
		return true;
	}

	/** Skips the pick, taking nothing (when nothing is left to offer). */
	public function skipPick()
	{
		if (pick != null && !pick.relic && pick.frozen != "")
			frozen = pick.frozen;
		pick = null;
	}

	public function addRelic(r:Relic)
	{
		if (has(r))
			return;
		relics.push(r);
		rebuild();
	}

	/** Letter card points at levels 1 to 3, from before the letter shop (level 3 gave the next letter the same). */
	static var OLD_LETTER_POINTS = [3, 5, 5];

	/**
	 * Saves from before the letter shop can hold LETTER X cards. Turns their points into letter
	 * shop +1s and takes them out of the pick, so a run in progress keeps its points.
	 */
	function retireLetterCards()
	{
		inline function isLetter(id:String)
			return id.indexOf("letter-") == 0;
		function add(ch:String, n:Int)
			letterUps.set(ch, letterUp(ch) + n);
		for (id in [for (id in levels.keys()) if (isLetter(id)) id])
		{
			var l = level(id);
			levels.remove(id);
			if (l <= 0)
				continue;
			var ch = id.substr(7);
			var p = OLD_LETTER_POINTS[(l > 3 ? 3 : l) - 1];
			add(ch, p);
			if (l >= 3)
				add(String.fromCharCode((ch.charCodeAt(0) - 97 + 1) % 26 + 97), p);
		}
		if (isLetter(frozen))
			frozen = "";
		if (pick != null && !pick.relic)
		{
			pick.offers = pick.offers.filter(id -> !isLetter(id));
			if (isLetter(pick.frozen))
				pick.frozen = "";
		}
	}

	/** The run as plain data, for saving. */
	public function save():String
	{
		return haxe.Json.stringify({
			v: 1,
			act: act,
			board: board,
			lives: lives,
			coins: coins,
			total: total,
			levels: [for (id in levels.keys()) {id: id, l: levels.get(id)}],
			relics: [for (r in relics) Type.enumConstructor(r)],
			letterUps: [for (ch in letterUps.keys()) {ch: ch, n: letterUps.get(ch)}],
			boss: Type.enumConstructor(boss),
			bossLetter: bossLetter,
			usedBosses: [for (b in usedBosses) Type.enumConstructor(b)],
			livesBought: livesBought,
			purchases: purchases,
			frozen: frozen,
			pick: pick,
			won: won
		});
	}

	/** A run from `save()`'s data, or null if it can't be read. */
	public static function load(s:String):Null<Run>
	{
		try
		{
			var d:Dynamic = haxe.Json.parse(s);
			if (d.v != 1)
				return null;
			var r = new Run(() -> 0.0);
			r.act = d.act;
			r.board = d.board;
			r.lives = d.lives;
			r.coins = d.coins;
			r.total = d.total;
			var lv:Array<Dynamic> = d.levels;
			for (e in lv)
				r.levels.set(e.id, e.l);
			var lu:Array<Dynamic> = d.letterUps ?? [];
			for (e in lu)
				r.letterUps.set(e.ch, e.n);
			var rs:Array<String> = d.relics;
			r.relics = [for (n in rs) Type.createEnum(Relic, n)];
			r.boss = Type.createEnum(BossRule, d.boss);
			r.bossLetter = d.bossLetter;
			var ub:Array<String> = d.usedBosses;
			r.usedBosses = [for (n in ub) Type.createEnum(BossRule, n)];
			r.livesBought = d.livesBought;
			r.purchases = d.purchases ?? 0;
			r.frozen = d.frozen;
			r.pick = d.pick;
			if (r.pick != null && r.pick.taken == null)
				r.pick.taken = [];
			r.retireLetterCards();
			if (r.pick != null && r.pick.shop == null)
			{
				r.pick.shop = r.shopLetters(Math.random);
				r.pick.shopBought = [];
			}
			r.won = d.won == true;
			r.rebuild();
			return r;
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}
}
