import utils.Letters;
import utils.Specials;

class SpecialsTest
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

		var plain = Specials.mods(Normal);
		check(letters.scoreWith("cat", [plain, plain, plain]).score == letters.scoreWith("cat").score, "plain tiles score like the word");
		// cat = 3 + 1 + 1; triple C makes it 9 + 1 + 1
		check(letters.scoreWith("cat", [Specials.mods(LetterMult(3)), plain, plain]).score == 11, "triple letter C");
		check(letters.scoreWith("cat", [plain, Specials.mods(WordMult(2)), plain]).score == 10, "double word");
		check(letters.scoreWith("cat", [Specials.mods(WordMult(2)), Specials.mods(WordMult(1.5)), plain]).score == 15, "word multipliers multiply");
		check(Specials.goldCoins(0, 50) == 0 && Specials.goldCoins(1, 50) == 10 && Specials.goldCoins(2, 50) == 20, "gold coins");
		check(Specials.goldCoins(1, 1) == 1, "gold pays at least 1");

		// relic and echo multipliers stack after the length multiplier: (3 + 1 + 1) x1 x2 x1.5
		var s = letters.scoreWith("cat", null, 0, [{name: "echo", mult: 2}, {name: "opener", mult: 1.5}]);
		check(s.score == 15 && s.parts.length == 2, "extra multipliers");
		// Long Haul adds to the length multiplier
		check(letters.scoreWith("cat", null, 1).score == 10 && letters.scoreWith("cat", null, 1).lengthMult == 2, "length bonus");

		var seq = [0.0, 0.0, 0.0];
		var offers = Specials.offers(3, () -> seq.pop());
		check(offers.length == 3 && offers[0] != offers[1] && offers[1] != offers[2], "three different offers");

		Sys.println('Specials: $fails failures');
		return fails;
	}
}
