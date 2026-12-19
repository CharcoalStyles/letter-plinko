import utils.Bosses;
import utils.Cards;
import utils.Relics;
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

		// a seeded random, so runs repeat
		var seed = 12345;
		var random = () ->
		{
			seed = (seed * 1103515245 + 12345) & 0x7fffffff;
			return seed / 2147483648.0;
		};

		// targets
		// targets follow the formula, rounded to 5, whatever the tuning numbers are
		function expect(act:Int, board:Int, mult:Float):Int
		{
			var b = board < Run.BOARDS ? board : Run.BOARDS - 1;
			return Math.round(Run.BASE_TARGET * Math.pow(Run.ACT_RAMP, act - 1) * Math.pow(Run.BOARD_RAMP, b - 1) * mult / 5) * 5;
		}
		for (a in 1...6)
			for (b in 1...4)
				check(Run.targetFor(a, b) == expect(a, b, 1), 'target act $a board $b: ${Run.targetFor(a, b)}');
		for (info in Bosses.ALL)
			check(Run.targetFor(2, 4, info.rule) == expect(2, 4, info.targetMult), 'boss target ${info.name}: ${Run.targetFor(2, 4, info.rule)}');
		check(Run.targetFor(1, 2) > Run.targetFor(1, 1) && Run.targetFor(2, 1) > Run.targetFor(1, 1), "targets rise by board and act");
		check(Run.targetFor(1, 4, TallOrder) > Run.targetFor(1, 4, SplitBoard), "tall order is the biggest boss target");
		for (a in 1...7)
			Sys.println('  act $a: ' + [for (b in 1...4) Run.targetFor(a, b)].join(", ") + ', boss ' + Run.targetFor(a, 4, SplitBoard));

		check(Run.wordCoins("cat") == 0 && Run.wordCoins("planet") == 1 && Run.wordCoins("planets") == 2, "long word coins");
		check(Run.overCoins(90, 100) == 0 && Run.overCoins(125, 100) == 2 && Run.overCoins(1000, 100) == Run.COINS_OVER_MAX, "over-target coins");
		check(Run.overCoins(200, 100) == 10 && Run.overCoins(300, 100) == 20, "over coins cap at 200% over");
		check(Run.leftoverBonus(7) == 3, "leftover bonus is half, rounded down");

		// a new run
		var r = new Run(random);
		check(r.act == 1 && r.board == 1 && r.lives == 3 && r.pegs == Run.START_PEGS && !r.endless && r.pick == null, "a new run");

		// clearing a board: coins, next board, a pick of 3
		var res = r.finishBoard(100, random);
		check(res.cleared && !res.ended && r.board == 2 && r.coins == Run.COINS_BOARD + Run.overCoins(100, res.target), "clearing board 1 at 100: " + r.coins);
		check(r.pick != null && !r.pick.relic && r.pick.offers.length == 3, "a pick of 3 cards");
		var o = r.pick.offers;
		check(o[0] != o[1] && o[1] != o[2] && o[0] != o[2], "three different cards");

		// taking a card levels it
		var id = o[0];
		check(r.take(id) && r.level(id) == 1 && r.pick != null, "taking a card");
		// a 2nd card costs coins (12, no tax yet), a 3rd more, no 4th
		r.coins = 100;
		check(r.extraPickPrice() == 12 && r.take(o[1]) && r.coins == 88 && r.purchases == 1, "buying a 2nd card");
		check(r.extraPickPrice() == 24 + Run.PURCHASE_TAX && r.take(o[2]) && r.coins == 88 - 27, "buying a 3rd card, taxed");
		check(r.extraPickPrice() == -1 && !r.take(o[0]), "no 4th card, no taking twice");
		check(r.finishPick() && r.pick == null, "finishing the pick");
		r.coins = 11;

		// losing a normal board costs a life and gives 2 cards
		res = r.finishBoard(0, random);
		check(res.lostLife && !res.ended && r.lives == 2 && r.board == 3 && r.pick.offers.length == 2, "losing board 2");
		r.take(r.pick.offers[0]);
		r.finishPick();

		// buying a life back
		r.coins = 100;
		var p = r.lifePrice();
		check(r.buyLife() && r.lives == 3 && r.coins == 100 - p, "buying a life");
		check(!r.buyLife(), "can't go over the cap");
		check(r.lifePrice() == Run.LIFE_PRICE + Run.LIFE_STEP, "lives get dearer");

		// board 3, then the boss gives a relic pick and a new act
		r.finishBoard(1000, random);
		check(r.isBoss && r.pick.offers.length == 3, "board 4 is the boss");
		// freeze a card, take another: the frozen one comes back next pick
		var f = r.pick.offers[1];
		r.toggleFreeze(f);
		r.take(r.pick.offers[0]);
		r.finishPick();
		r.coins = 100;
		var before = r.coins;
		res = r.finishBoard(100000, random);
		check(r.act == 2 && r.board == 1 && r.pick.relic && r.pick.offers.length == 3, "beating the boss: relic pick");
		var relic = r.pick.offers[0];
		r.take(relic);
		check(r.relics.length == 1, "took a relic");
		r.finishBoard(100000, random);
		check(r.pick.offers[0] == f && r.pick.frozen == "", "the frozen card comes back, unfrozen");
		r.toggleFreeze(f);

		// extra cards and rerolls
		r.coins = 100;
		var ep = r.extraPrice();
		check(ep == Run.EXTRA_PRICE + r.tax() && r.buyExtra(random) && r.pick.offers.length == 4 && r.coins == 100 - ep, "a 4th card");
		check(r.buyExtra(random) && r.pick.offers.length == 5, "a 5th card");
		check(!r.buyExtra(random), "no 6th card");
		var c = r.coins;
		var rp = r.rerollPrice();
		check(r.reroll(random) && r.pick.offers.length == 5 && r.pick.offers[0] == f && r.coins == c - rp, "reroll keeps the frozen card");
		check(r.rerollPrice() == rp + Run.REROLL_STEP + Run.PURCHASE_TAX, "rerolls get dearer");

		// save and load
		var s = r.save();
		var r2 = Run.load(s);
		check(r2 != null && r2.save() == s, "save and load round trip");
		check(r2.pick.offers.join(",") == r.pick.offers.join(","), "the pick is saved");
		check(Run.load("nonsense") == null, "bad save loads as null");

		// losing the boss ends the run, whatever the lives
		var r3 = new Run(random);
		for (i in 0...3)
		{
			r3.finishBoard(10000, random);
			r3.take(r3.pick.offers[0]);
			r3.finishPick();
		}
		check(r3.isBoss && r3.finishBoard(0, random).ended, "losing the boss ends the run");

		// losing the last life ends the run
		var r4 = new Run(random);
		r4.finishBoard(0, random);
		r4.take(r4.pick.offers[0]);
		r4.finishPick();
		r4.finishBoard(0, random);
		r4.take(r4.pick.offers[0]);
		r4.finishPick();
		check(r4.lives == 1 && r4.finishBoard(0, random).ended, "losing the last life ends the run");

		// a whole run: beating the act 5 boss wins, then endless
		var r6 = new Run(random);
		var won = false;
		for (i in 0...Run.ACTS * Run.BOARDS)
		{
			var res6 = r6.finishBoard(1000000, random);
			won = res6.won;
			if (r6.pick.offers.length > 0)
			{
				r6.take(r6.pick.offers[0]);
				r6.finishPick();
			}
			else
				r6.skipPick();
		}
		check(won && r6.won && r6.endless && r6.act == Run.ACTS + 1 && r6.board == 1, "winning the run goes on to endless");
		check(r6.relics.length == Run.ACTS, "a relic per boss");

		// levelling up with coins
		var r7 = new Run(random);
		r7.levels.set("peg-word", 1);
		r7.levels.set("peg-extra", 1);
		r7.coins = 100;
		check(r7.levelPrice("peg-word") == Cards.PRICE_STRONG * 2, "level-up price: strong x level 2");
		check(r7.buyLevel("peg-word") && r7.level("peg-word") == 2 && r7.coins == 70, "buying a level-up");
		check(r7.levelPrice("peg-word") == Cards.PRICE_STRONG * 3 + Run.PURCHASE_TAX, "the next is taxed");
		check(r7.levelPrice("peg-extra") == -1 && r7.levelPrice("vowels") == -1, "maxed or not owned can't level");

		// card levels feed the run
		var r5 = new Run(random);
		r5.levels.set("vowels", 1);
		r5.levels.set("length-5", 2);
		r5.levels.set("peg-word", 2);
		r5.levels.set("peg-gold", 2);
		r5.levels.set("pegs", 2);
		r5.addRelic(VowelMovement);
		check(r5.letterBonus.get("e") == 2 && r5.letterBonus.get("a") == 2 && !r5.letterBonus.exists("f"), "letter bonuses");
		check(r5.lengthLevels.get(5) == 2 && r5.pegs == Run.START_PEGS + 8, "length levels and pegs");
		check(r5.pool.length == 3, "peg pool: " + r5.pool);
		r5.addRelic(ExtraHeart);
		r5.addRelic(SpareBall);
		check(r5.maxLives == 4 && r5.shots == utils.Rules.SHOTS_PER_ROUND + 1, "Extra Heart and Spare Ball");

		// a maxed card isn't offered
		var lv:Map<String, Int> = ["peg-extra" => 1];
		for (i in 0...50)
			check(Cards.offers(lv, 3, [], random).indexOf("peg-extra") < 0, "maxed card offered");
		// once 2 owned cards can level up, at least one card is a level-up
		var lv2:Map<String, Int> = ["peg-gold" => 1, "vowels" => 1];
		for (i in 0...50)
		{
			var offs = Cards.offers(lv2, 3, [], random);
			check(offs.indexOf("peg-gold") >= 0 || offs.indexOf("vowels") >= 0, "a level-up is offered: " + offs);
		}

		// no letter cards any more
		for (i in 0...50)
			for (id in Cards.offers([], 5, [], random))
				check(id.indexOf("letter-") != 0, "letter card offered: " + id);

		// the letter shop
		var r8 = new Run(random);
		r8.finishBoard(1000000, random);
		var shop = r8.pick.shop;
		check(shop.length == Run.SHOP_LETTERS, "shop size: " + shop);
		for (ch in shop)
			check(shop.indexOf(ch) == shop.lastIndexOf(ch), "shop repeats a letter: " + shop);
		for (i in 0...50)
			for (c in r8.shopLetters(random))
				check("aeiou".indexOf(c) < 0, "the shop sells a vowel: " + c);
		var ch = shop[0];
		var notOnOffer = [for (i in 0...26) String.fromCharCode(97 + i)].filter(c -> shop.indexOf(c) < 0)[0];
		r8.coins = 100;
		check(r8.letterPrice(ch) == Run.LETTER_PRICE && r8.letterPrice(notOnOffer) == -1, "letter prices");
		check(r8.buyLetter(ch) && r8.coins == 100 - Run.LETTER_PRICE && r8.letterUp(ch) == 1, "buying a letter");
		check(r8.letterBonus.get(ch) == 1, "a bought letter scores +1");
		check(r8.purchases == 0 && r8.tax() == 0, "letters aren't taxed and don't add tax");
		check(!r8.buyLetter(ch) && r8.letterPrice(ch) == -1, "a letter once per shop");
		check(!r8.buyLetter(notOnOffer), "can't buy a letter that isn't on offer");
		r8.coins = Run.LETTER_PRICE - 1;
		check(!r8.buyLetter(shop[1]) && r8.letterUp(shop[1]) == 0, "can't buy without the coins");
		r8.take(r8.pick.offers[0]);
		r8.finishPick();
		for (i in 0...30)
		{
			r8.finishBoard(1000000, random);
			check(r8.pick.shop.indexOf(ch) >= 0, "an owned letter is always in the shop: " + r8.pick.shop);
			if (r8.pick.relic)
				r8.skipPick();
			else
			{
				r8.take(r8.pick.offers[0]);
				r8.finishPick();
			}
		}
		r8.finishBoard(1000000, random);
		r8.coins = 100;
		check(r8.letterPrice(ch) == Run.LETTER_PRICE + Run.LETTER_STEP, "the price ramps per letter");
		r8.buyLetter(ch);
		var r8b = Run.load(r8.save());
		check(r8b != null && r8b.letterUp(ch) == 2 && r8b.letterBonus.get(ch) == r8.letterBonus.get(ch), "letter +1s are saved");
		check(r8b.pick.shop.join("") == r8.pick.shop.join("") && r8b.letterPrice(ch) == -1, "the shop is saved");

		// old saves: letter cards become shop +1s, and leave the pick
		var r9 = new Run(random);
		r9.finishBoard(1000000, random);
		r9.levels.set("letter-e", 3);
		r9.levels.set("letter-q", 1);
		r9.pick.offers[0] = "letter-z";
		r9.toggleFreeze("letter-z");
		var oldSave:Dynamic = haxe.Json.parse(r9.save());
		Reflect.deleteField(oldSave.pick, "shop");
		Reflect.deleteField(oldSave.pick, "shopBought");
		Reflect.deleteField(oldSave, "letterUps");
		var r9b = Run.load(haxe.Json.stringify(oldSave));
		check(r9b != null && r9b.letterUp("e") == 5 && r9b.letterUp("f") == 5 && r9b.letterUp("q") == 3, "old letter cards become +1s");
		check(r9b.letterBonus.get("e") == 5 && r9b.level("letter-e") == 0, "old letter cards are gone");
		check(r9b.pick.offers.indexOf("letter-z") < 0 && r9b.pick.frozen == "", "old letter cards leave the pick");
		check(r9b.pick.shop.length == Run.SHOP_LETTERS, "an old save gets a shop");

		// bosses
		check(Bosses.wordMult(LongWords, "", "cat", []) == Bosses.TAX && Bosses.wordMult(LongWords, "", "cater", []) == 1, "long words");
		check(Bosses.wordMult(ThemeLetter, "r", "cat", []) == Bosses.TAX && Bosses.wordMult(ThemeLetter, "r", "rat", []) == 1, "theme letter");
		check(Bosses.wordMult(NoRepeats, "", "cat", ["cat"]) == 0, "no repeats");
		var used = [for (b in Bosses.ALL) b.rule];
		used.remove(WonkyPegs);
		check(Bosses.pick(used, random) == WonkyPegs, "bosses don't repeat");
		check(Relics.interest(37) == 3 && Relics.interest(500) == Relics.INTEREST_MAX, "interest");
		check(Math.abs(Relics.comboMult([3, 12, 5]) - 2.2) < 1e-9, "combo uses the best shot");

		Sys.println('Run: $fails failures');
		return fails;
	}
}
