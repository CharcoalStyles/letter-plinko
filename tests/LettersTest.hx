import utils.Letters;
import utils.Rules;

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

		// cat = 3 + 1 + 1 = 5 points, x1 for 3 letters
		check(letters.pointsOf("cat") == 5, "cat is 5 points");
		check(letters.score("cat") == 5, "cat scores 5");
		// the length multipliers come from Rules.SCORE_RAMP
		check(letters.score("quiz") == Math.floor(22 * Rules.SCORE_RAMP[4] + 0.5), "quiz is 22 points times the 4-letter multiplier");
		check(letters.score("jumped") == Math.floor(18 * Rules.SCORE_RAMP[6] + 0.5), "jumped is 18 points times the 6-letter multiplier");
		check(Letters.lengthMultiplier(40) == Rules.SCORE_RAMP[Rules.SCORE_RAMP.length - 1], "long words use the last multiplier");
		var table = Letters.lengthTable();
		check(table[0].length == Rules.MIN_WORD_LENGTH && table[table.length - 1].length == Rules.SCORE_RAMP.length - 1, "length table runs from the shortest word to the last multiplier");


		Sys.println('Letters: $fails failures');
		return fails;
	}
}
