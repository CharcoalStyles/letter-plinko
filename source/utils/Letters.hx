package utils;

typedef LetterData =
{
	var points:Int;
	var weight:Int;
}

typedef ScoredWord =
{
	var word:String;
	var score:Int;

	/** Tape positions the word's letters came from, in order. */
	var idx:Array<Int>;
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
		return [for (ch in alphabet) data.get(ch).weight * ("aeiou".indexOf(ch) >= 0 ? vowelBoost : 1)];
	}

	/** Length multiplier: 2 -> 0.5, 3 -> 1, 4 -> 1.5, 5 -> 2, 6 -> 3, 7+ -> 4. */
	public static function lengthMultiplier(n:Int):Float
	{
		return n <= 2 ? 0.5 : n == 3 ? 1 : n == 4 ? 1.5 : n == 5 ? 2 : n == 6 ? 3 : 4;
	}

	/**
	 * Points x length multiplier x (1 + adjacent / (length - 1)), where `adjacent` counts
	 * letters that sat next to each other on the tape.
	 */
	public function score(word:String, adjacent:Int):Int
	{
		var sum = 0;
		for (i in 0...word.length)
			sum += points(word.charAt(i));
		var n = word.length;
		var tight = n > 1 ? adjacent / (n - 1) : 0.0;
		return Math.floor(sum * lengthMultiplier(n) * (1 + tight) + 0.5);
	}

	/** Adjacent pairs in a sorted list of tape positions. */
	public static function adjacentPairs(idx:Array<Int>):Int
	{
		var adj = 0;
		for (k in 1...idx.length)
			if (idx[k] == idx[k - 1] + 1)
				adj++;
		return adj;
	}

	/**
	 * Best way to find `word` in `tape` reading left to right (letters may be skipped),
	 * keeping as many letters next to each other as possible. Null if it isn't there.
	 */
	public static function embed(word:String, tape:Array<String>):Null<Array<Int>>
	{
		var n = word.length, m = tape.length;
		if (n > m || n == 0)
			return null;
		var dp = [for (_ in 0...n) [for (_ in 0...m) -1]];
		var from = [for (_ in 0...n) [for (_ in 0...m) -1]];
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
		var best = -1, bestV = -1;
		for (j in 0...m)
			if (dp[n - 1][j] > bestV)
			{
				bestV = dp[n - 1][j];
				best = j;
			}
		if (best < 0)
			return null;
		var idx = [for (_ in 0...n) 0];
		var i = n - 1;
		while (i >= 0)
		{
			idx[i] = best;
			best = from[i][best];
			i--;
		}
		return idx;
	}

	/** Highest scoring word in `words` that can be spelled from `tape`, or null. */
	public function bestWord(words:Array<String>, tape:Array<String>, minLength:Int):Null<ScoredWord>
	{
		var have = new Map<String, Bool>();
		for (c in tape)
			have.set(c, true);
		var best:Null<ScoredWord> = null;
		for (w in words)
		{
			if (w.length < minLength || w.length > tape.length)
				continue;
			var ok = true;
			for (i in 0...w.length)
				if (!have.exists(w.charAt(i)))
				{
					ok = false;
					break;
				}
			if (!ok)
				continue;
			var idx = embed(w, tape);
			if (idx == null)
				continue;
			var s = score(w, adjacentPairs(idx));
			if (best == null || s > best.score)
				best = {word: w, score: s, idx: idx};
		}
		return best;
	}
}
