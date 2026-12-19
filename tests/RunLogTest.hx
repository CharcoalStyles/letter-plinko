import utils.Letters;
import utils.Run;
import utils.RunLog;
import utils.Specials;

class RunLogTest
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

		check(RunLog.tile("e", Normal) == "e", "plain tile");
		check(RunLog.tile("e", LetterMult(2)) == "e:2L", "letter mult tile");
		check(RunLog.tile("q", WordMult(1.5)) == "q:1.5W", "word mult tile");
		check(RunLog.tile("", Bumper) == "bumper", "bumper peg");

		var r = new Run(() -> 0.3);
		var log = new RunLog("test");
		log.startBoard(r);
		log.startRound(1, ["a", "t:gold", "bumper"]);
		log.startShot(0.123456);
		log.hit("a", Normal);
		log.hit("t", Gold);
		log.bump();
		log.word("at", ["", "gold"], 2, {score: 3, lengthMult: 1, parts: []}, 1);
		log.endRound("", 0, 3, 1, 3);
		var res = r.finishBoard(r.target(), () -> 0.3);
		log.endBoard(res, r);
		log.pickAction("take", r.coins, r.pick.offers[0], 0);
		log.cheat("T");
		log.cheat("T");

		var back = RunLog.load(log.export());
		check(back != null, "export loads back");
		var b = back.data.boards[0];
		check(b.rounds[0].shots[0].aim == 0.1235, 'aim rounded: ${b.rounds[0].shots[0].aim}');
		check(b.rounds[0].shots[0].hits.join(",") == "a,t:gold", "hits");
		check(b.rounds[0].shots[0].bumps == 1, "bumps");
		check(b.rounds[0].words[0].word == "at" && b.rounds[0].words[0].goldCoins == 1, "word");
		check(b.result.cleared, "board result");
		check(b.pick.actions.length == 1 && b.pick.actions[0].action == "take", "pick action");
		check(back.data.cheats.length == 1, "cheat logged once");
		check(back.data.version != "" && back.data.commit != "", "version stamped");

		// a board left part-way through is marked when the next starts
		log.startBoard(r);
		log.startBoard(r);
		check(log.data.boards[1].abandoned == true && log.data.boards[2].abandoned == null, "abandoned board");
		check(RunLog.load("nonsense") == null && RunLog.load('{"format":99,"boards":[]}') == null, "bad logs don't load");
		Sys.println('RunLog: $fails failures');
		return fails;
	}
}
