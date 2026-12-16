import utils.Letters;

class LettersTest
{
	public static function run():Int
	{
		var letters = new Letters(sys.io.File.getContent("assets/data/letters.json"));
		var fails = 0;
		function check(cond:Bool, msg:String)
			if (!cond)
			{
				fails++;
				Sys.println("FAIL " + msg);
			}

		check(letters.alphabet.join("") == "abcdefghijklmnopqrstuvwxyz", "alphabet should be a..z");
		check(letters.points("q") == 10 && letters.points("e") == 1, "points for q and e");
		var w = letters.weights(1.5);
		check(w[0] == 9 * 1.5 && w[1] == 2, "vowels are boosted, consonants are not");

		// cat = 3 + 1 + 1 = 5 points, x1 for 3 letters; all adjacent doubles it
		check(letters.score("cat", 0) == 5, "cat, no adjacent letters");
		check(letters.score("cat", 2) == 10, "cat, all adjacent");
		check(letters.score("cat", 1) == 8, "cat, one adjacent pair (7.5 rounds up)");

		var tape = "xcaxt".split("");
		var idx = Letters.embed("cat", tape);
		check(idx != null && idx.join(",") == "1,2,4", 'embed cat in xcaxt: $idx');
		check(Letters.adjacentPairs(idx) == 1, "one adjacent pair");
		check(Letters.embed("tac", tape) == null, "letters read left to right");
		check(Letters.embed("cat", "ccat".split("")).join(",") == "1,2,3", "prefer the tightest fit");

		var best = letters.bestWord(["cat", "act", "tax", "at"], "cxat".split(""), 3);
		check(best != null && best.word == "cat", 'best word in cxat: ${best == null ? null : best.word}');
		check(letters.bestWord(["dog"], "cat".split(""), 3) == null, "no word found");

		Sys.println('Letters: $fails failures');
		return fails;
	}
}
