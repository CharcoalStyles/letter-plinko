package utils;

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
		return d == null ? 0 : d.points;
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

	/** A word scores its letter points times its length multiplier, rounded to the nearest point. */
	public function score(word:String):Int
	{
		return Math.floor(pointsOf(word) * lengthMultiplier(word.length) + 0.5);
	}
}
