package plinko;

/**
 * Letter values, frequency weights and word scoring, ported from the JS prototype.
 * Iteration order is always a..z, which matters for determinism (`pick` and the bag
 * shuffle walk the alphabet in order, exactly like the JS object key order).
 */
class Letters
{
	public static inline var ALPHABET = "abcdefghijklmnopqrstuvwxyz";
	public static inline var VOWELS = "aeiou";

	/** Scrabble-style tile values, a..z. */
	public static final VALUES:Array<Int> = [1, 3, 3, 2, 1, 4, 2, 4, 1, 8, 5, 1, 3, 1, 1, 3, 10, 1, 1, 1, 1, 4, 4, 8, 4, 10];

	/** English-frequency weights (also the bag counts), a..z. */
	public static final FREQ:Array<Int> = [9, 2, 2, 4, 12, 2, 3, 2, 9, 1, 1, 4, 2, 6, 8, 2, 1, 6, 4, 6, 4, 2, 2, 1, 2, 1];

	public static inline function index(ch:String):Int
	{
		return ch.charCodeAt(0) - "a".code;
	}

	public static function value(ch:String):Int
	{
		var i = index(ch);
		return i >= 0 && i < 26 ? VALUES[i] : 0;
	}

	public static inline function isVowel(ch:String):Bool
	{
		return VOWELS.indexOf(ch) >= 0;
	}

	/** Weighted random letter; vowels are multiplied by `vowelBoost`. */
	public static function pick(r:Rng, vowelBoost:Float):String
	{
		var total = 0.0;
		for (i in 0...26)
			total += FREQ[i] * (isVowel(ALPHABET.charAt(i)) ? vowelBoost : 1);
		var x = r.next() * total;
		for (i in 0...26)
		{
			var ch = ALPHABET.charAt(i);
			x -= FREQ[i] * (isVowel(ch) ? vowelBoost : 1);
			if (x <= 0)
				return ch;
		}
		return "e";
	}

	/** Length multiplier: 2 -> 0.5, 3 -> 1, 4 -> 1.5, 5 -> 2, 6 -> 3, 7+ -> 4. */
	public static function lenMult(n:Int):Float
	{
		return n <= 2 ? 0.5 : n == 3 ? 1 : n == 4 ? 1.5 : n == 5 ? 2 : n == 6 ? 3 : 4;
	}

	public static function baseSum(word:String):Int
	{
		var s = 0;
		for (i in 0...word.length)
			s += value(word.charAt(i));
		return s;
	}

	/** JS Math.round: halves round toward +infinity. */
	static inline function jsRound(x:Float):Int
	{
		return Math.floor(x + 0.5);
	}

	/** Drop-rack score: base x length multiplier. */
	public static function dropScore(word:String):Int
	{
		return jsRound(baseSum(word) * lenMult(word.length));
	}

	/** Ricochet score: base x length multiplier x (1 + adjacent/(len-1)). */
	public static function ricochetScore(word:String, adj:Int):Int
	{
		var n = word.length;
		var tight = n > 1 ? adj / (n - 1) : 0.0;
		return jsRound(baseSum(word) * lenMult(n) * (1 + tight));
	}

	/**
	 * Best way to embed `word` as a subsequence of `tape`, maximising adjacent pairs.
	 * Returns null if it cannot be embedded.
	 */
	public static function embed(word:String, tape:Array<String>):Null<{idx:Array<Int>, adj:Int}>
	{
		var n = word.length, m = tape.length;
		if (n > m || n == 0)
			return null;
		var dp:Array<Array<Int>> = [], from:Array<Array<Int>> = [];
		for (i in 0...n)
		{
			dp.push([for (_ in 0...m) -1]);
			from.push([for (_ in 0...m) -1]);
		}
		for (j in 0...m)
			if (tape[j] == word.charAt(0))
				dp[0][j] = 0;
		for (i in 1...n)
			for (j in i...m)
			{
				if (tape[j] != word.charAt(i))
					continue;
				for (k in (i - 1)...j)
				{
					if (dp[i - 1][k] < 0)
						continue;
					var v = dp[i - 1][k] + (k == j - 1 ? 1 : 0);
					if (v > dp[i][j])
					{
						dp[i][j] = v;
						from[i][j] = k;
					}
				}
			}
		var bj = -1, bv = -1;
		for (j in 0...m)
			if (dp[n - 1][j] > bv)
			{
				bv = dp[n - 1][j];
				bj = j;
			}
		if (bj < 0)
			return null;
		var idx = [for (_ in 0...n) 0];
		var j = bj;
		var i = n - 1;
		while (i >= 0)
		{
			idx[i] = j;
			j = from[i][j];
			i--;
		}
		return {idx: idx, adj: bv};
	}
}
