import utils.Run;

class RunTest
{
	public static function run():Int
	{
		var fails = 0;
		function check(cond:Bool, msg:String)
			if (!cond)
			{
				fails++;
				Sys.println("FAIL " + msg);
			}

		check([for (s in 1...6) Run.targetFor(s)].join(",") == "50,80,125,200,300", "the run's five targets");
		check(Run.targetFor(6) == 600, "first endless stage is x2");
		check(Run.targetFor(7) == 1320, "second endless stage is x2.2");
		check(Run.targetFor(8) == 3170, "third endless stage is x2.4, rounded to 10");

		check(Run.wordCoins("cat") == 0 && Run.wordCoins("planet") == 1 && Run.wordCoins("planets") == 2, "long word coins");
		check(Run.overCoins(90, 100) == 0 && Run.overCoins(125, 100) == 2 && Run.overCoins(1000, 100) == Run.COINS_OVER_MAX, "over-target coins");
		check(Run.leftoverBonus(7) == 3, "leftover bonus is half, rounded down");

		var r = new Run();
		check(r.pegs == Run.START_PEGS && !r.endless, "a new run");
		check(!r.buy(MorePegs), "can't buy without coins");
		r.coins = 100;
		var p = r.price(MorePegs);
		check(r.buy(MorePegs) && r.pegs == Run.START_PEGS + 4 && r.coins == 100 - p, "buying pegs");
		check(r.price(MorePegs) > p, "pegs get dearer");
		r.coins = 10000;
		while (r.buy(MorePegs)) {}
		check(r.pegs == Run.MAX_PEGS && r.price(MorePegs) == -1, "pegs stop at the max");
		var shots = r.shots;
		check(r.buy(ExtraShot) && r.shots == shots + 1, "buying a shot");
		for (i in 0...5)
			r.nextStage(10);
		check(r.stage == 6 && r.endless && r.total == 50, "endless after five stages");

		var r2 = new Run();
		r2.coins = 100;
		check(r2.buyLetters({letters: "aeiou", price: 12}) && r2.letterBonus.get("e") == 1 && r2.coins == 88, "vowel level-up");
		check(r2.buyLength(5) && r2.lengthLevel(5) == 1, "length level-up");
		var item = utils.Items.CONSUMABLES[0];
		check(r2.buyConsumable(item) && r2.buyConsumable(item) && !r2.buyConsumable(item), "consumables stop at the slot limit");

		var letters = new utils.Letters(sys.io.File.getContent("assets/data/letters.json"));
		letters.bonus = r2.letterBonus;
		letters.lengthLevels = r2.lengthLevels;
		// cat: c3 a2 t1 = 6, no level for 3 letters
		check(letters.scoreWith("cat").score == 6, "letter level-ups add points");
		// plane: p3 l1 a2 n1 e2 = 9, +5 base, x(1.6+0.2)
		check(letters.scoreWith("plane").score == Math.floor((9 + 5) * 1.8 + 0.5), "length level-up adds base and mult");
		check(letters.multFor(9) == letters.multFor(8), "long words share the last row");

		var r3 = new Run();
		r3.coins = 1000;
		var slots = r3.slots;
		check(r3.buyRelic(utils.Relics.info(DeepPockets)) && r3.slots == slots + 1, "Deep Pockets adds a slot");
		check(!r3.buyRelic(utils.Relics.info(DeepPockets)), "a relic can only be bought once");
		check(r3.buyRelic(utils.Relics.info(VowelMovement)) && r3.letterBonus.get("a") == 1, "Vowel Movement");
		check(utils.Relics.offer(r3.relics, () -> 0.0).kind != DeepPockets, "offers skip owned relics");
		check(utils.Relics.interest(37) == 3 && utils.Relics.interest(500) == utils.Relics.INTEREST_MAX, "interest");
		check(Math.abs(utils.Relics.comboMult([3, 12, 5]) - 2.2) < 1e-9, "combo uses the best shot");

		Sys.println('Run: $fails failures');
		return fails;
	}
}
