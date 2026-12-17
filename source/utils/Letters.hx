package utils;

import utils.Specials.TileMods;

typedef LetterData =
{
	var points:Int;
	var weight:Int;
}

/**
 * Letter points and weights (from `assets/data/letters.json`) and word scoring.
 * Plain Haxe, so the tests can use it without Flixel.
 */
class Letters
{
	/** Letters in a..z order, for picking with `FlxG.random.weightedPick`. */
	public var alphabet(default, null):Array<String> = [];

	var data:Map<String, LetterData> = [];

	/** Extra points per letter from level-ups bought this run. */
	public var bonus:Map<String, Int> = [];

	/** Level-ups bought this run for each word length (keyed by `lengthKey`). */
	public var lengthLevels:Map<Int, Int> = [];

	/** What one length level-up adds: flat points before the multiplier, and multiplier. */
	public static inline var LEVEL_BASE = 5;

	public static inline var LEVEL_MULT = 0.2;

	public function new(json:String)
	{
		var obj:haxe.DynamicAccess<LetterData> = haxe.Json.parse(json);
		alphabet = obj.keys();
		alphabet.sort((a, b) -> a < b ? -1 : 1);
		for (ch in alphabet)
			data.set(ch, obj.get(ch));
	}

	public function points(ch:String):Int
	{
		var d = data.get(ch);
		if (d == null)
			return 0;
		var b = bonus.get(ch);
		return d.points + (b == null ? 0 : b);
	}

	/** Pick weights in `alphabet` order, with vowels multiplied by `vowelBoost`. */
	public function weights(vowelBoost:Float):Array<Float>
	{
		return [
			for (ch in alphabet)
				data.get(ch).weight * ("aeiou".indexOf(ch) >= 0 ? vowelBoost : 1)
		];
	}

	/** Length multiplier from `Rules.SCORE_RAMP` (indexed by word length; longer words use the last entry). */
	public static function lengthMultiplier(n:Int):Float
	{
		if (n >= Rules.SCORE_RAMP.length)
			return Rules.SCORE_RAMP[Rules.SCORE_RAMP.length - 1];
		return Rules.SCORE_RAMP[n];
	}

	/** The length row a word of `n` letters scores in (the last row is "or longer"). */
	public static function lengthKey(n:Int):Int
		return n >= Rules.SCORE_RAMP.length - 1 ? Rules.SCORE_RAMP.length - 1 : n;

	public function lengthLevel(n:Int):Int
	{
		var l = lengthLevels.get(lengthKey(n));
		return l == null ? 0 : l;
	}

	/** The length multiplier with this run's level-ups. */
	public function multFor(n:Int):Float
		return Math.round((lengthMultiplier(n) + lengthLevel(n) * LEVEL_MULT) * 100) / 100;

	/** Flat points a word of `n` letters gets before the multiplier, from level-ups. */
	public function baseFor(n:Int):Int
		return n < Rules.MIN_WORD_LENGTH ? 0 : lengthLevel(n) * LEVEL_BASE;

	/**
	 * The length multipliers from the minimum word length up, as (length, multiplier) pairs, for
	 * showing the table. The last is "or longer". A function so it always follows `Rules.SCORE_RAMP`.
	 */
	public static function lengthTable():Array<{length:Int, mult:Float}>
	{
		return [for (n in Rules.MIN_WORD_LENGTH...Rules.SCORE_RAMP.length) {length: n, mult: lengthMultiplier(n)}];
	}

	/** Total of the letter points in `word`. */
	public function pointsOf(word:String):Int
	{
		var sum = 0;
		for (i in 0...word.length)
			sum += points(word.charAt(i));
		return sum;
	}

	/**
	 * Letter points of `word` with each letter's multiplier from `mods` (one per letter, or
	 * null for none).
	 */
	public function pointsWith(word:String, mods:Array<TileMods>):Int
	{
		var sum = 0;
		for (i in 0...word.length)
			sum += points(word.charAt(i)) * (mods == null ? 1 : mods[i].letterMult);
		return sum;
	}

	/** The word multipliers of `mods` multiplied together. */
	public static function wordMultOf(mods:Array<TileMods>):Float
	{
		var m = 1.0;
		if (mods != null)
			for (t in mods)
				m *= t.wordMult;
		return m;
	}

	/**
	 * A word played with special tiles: letter points (with letter multipliers) plus any length
	 * level-up base, times the length multiplier (with level-ups), times every word multiplier,
	 * rounded to the nearest point.
	 */
	public function scoreWith(word:String, mods:Array<TileMods>):Int
	{
		var n = word.length;
		return Math.floor((pointsWith(word, mods) + baseFor(n)) * multFor(n) * wordMultOf(mods) + 0.5);
	}

	/** A word scores its letter points times its length multiplier, rounded to the nearest point. */
	public function score(word:String):Int
	{
		return scoreWith(word, null);
	}
}
