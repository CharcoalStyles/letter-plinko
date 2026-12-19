package utils;

import utils.Specials.TileMods;

/** One multiplier in a word's score, e.g. `{name: "echo", mult: 2}`. */
typedef ScorePart =
{
	var name:String;
	var mult:Float;
}

typedef WordScore =
{
	var score:Int;
	var lengthMult:Float;
	var parts:Array<ScorePart>;
}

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

	/** A letter worth 0 points (the Dead Letter boss), or "". */
	public var dead = "";

	public function points(ch:String):Int
	{
		var d = data.get(ch);
		if (d == null || ch == dead)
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
		return Rules.SCORE_RAMP[lengthKey(n)];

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
		return round2(lengthMultiplier(n) + lengthLevel(n) * LEVEL_MULT);

	/** Flat points a word of `n` letters gets before the multiplier, from level-ups. */
	public function baseFor(n:Int):Int
		return n < Rules.MIN_WORD_LENGTH ? 0 : lengthLevel(n) * LEVEL_BASE;

	/** Letter points of `word`, with each letter's multiplier from `mods` (one per letter) if given. */
	public function pointsWith(word:String, ?mods:Array<TileMods>):Int
	{
		var sum = 0;
		for (i in 0...word.length)
			sum += points(word.charAt(i)) * (mods == null ? 1 : mods[i].letterMult);
		return sum;
	}

	/**
	 * Scores `word`: letter points (with the letter multipliers in `mods`) plus any length
	 * level-up base, times the length multiplier (with level-ups and `lengthBonus`), times the
	 * word multipliers in `mods` and each of `extras` (echo, relics), rounded to the nearest point.
	 * `parts` lists every multiplier after length, rounded to 2 places, for showing the sum.
	 */
	public function scoreWith(word:String, ?mods:Array<TileMods>, lengthBonus = 0.0, ?extras:Array<ScorePart>):WordScore
	{
		var n = word.length;
		var lengthMult = round2(multFor(n) + lengthBonus);
		var wordMult = 1.0;
		if (mods != null)
			for (m in mods)
				wordMult *= m.wordMult;
		var parts = wordMult == 1 ? [] : [{name: "word", mult: wordMult}];
		if (extras != null)
			parts = parts.concat(extras);
		parts = [for (p in parts) {name: p.name, mult: round2(p.mult)}];
		var total = (pointsWith(word, mods) + baseFor(n)) * lengthMult;
		for (p in parts)
			total *= p.mult;
		return {score: Math.floor(total + 0.5), lengthMult: lengthMult, parts: parts};
	}

	static function round2(x:Float):Float
		return Math.round(x * 100) / 100;
}
