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

		// cat = 3 + 1 + 1 = 5 points, x1 for 3 letters
		check(letters.pointsOf("cat") == 5, "cat is 5 points");
		check(letters.score("cat") == 5, "cat scores 5");
		// quiz = 10 + 1 + 1 + 10 = 22 points, x1.5 for 4 letters
		check(letters.score("quiz") == 33, "quiz scores 33");
		// jumped = 8+1+3+3+1+2 = 18, x3 for 6 letters
		check(letters.score("jumped") == 54, "jumped scores 54");
		check(Letters.LENGTH_TABLE.length == 5 && Letters.LENGTH_TABLE[1].mult == 1.5, "length table");


		Sys.println('Letters: $fails failures');
		return fails;
	}
}
