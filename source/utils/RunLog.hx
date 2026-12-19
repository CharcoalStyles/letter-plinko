package utils;

import utils.Letters;
import utils.Run;
import utils.Specials;

/** One shot: where it was aimed and what it collected, in order. */
typedef ShotLog =
{
	/** Cannon angle in radians, 0 straight down, positive to the right. */
	var aim:Float;

	/** Letters collected, in order. A special tile is "letter:tag", e.g. "e:2L" (see `RunLog.tag`). */
	var hits:Array<String>;

	/** Bumper bounces. */
	var bumps:Int;
}

typedef WordLog =
{
	var word:String;

	/** Each tile's tag ("" for a plain one), in word order. */
	var tiles:Array<String>;

	var score:Int;

	/** Letter points with letter multipliers, before the length multiplier. */
	var points:Int;

	var lengthMult:Float;

	/** Every multiplier after length (word pegs, boss, relics). */
	var parts:Array<ScorePart>;

	var goldCoins:Int;
}

typedef RoundLog =
{
	var round:Int;

	/** Every peg dealt, "letter" or "letter:tag" (a bumper is just "bumper"). */
	var pegs:Array<String>;

	var shots:Array<ShotLog>;
	var words:Array<WordLog>;

	/** Set when the round is finished. */
	@:optional var leftover:String;

	@:optional var leftoverBonus:Int;

	/** Words plus leftover bonus. */
	@:optional var total:Int;

	/** Coins from long words, gold tiles and a clean rack. */
	@:optional var coins:Int;

	/** Board score after this round. */
	@:optional var boardScore:Int;
}

typedef PickAction =
{
	/** take, levelUp, reroll, extraCard, buyLife, freeze, next, skip, endRun. */
	var action:String;

	@:optional var id:String;
	@:optional var cost:Int;

	/** Coins left afterwards. */
	var coins:Int;

	/** The offers afterwards, when they changed (reroll, extra card). */
	@:optional var offers:Array<String>;
}

typedef PickLog =
{
	var relic:Bool;
	var offers:Array<String>;
	var actions:Array<PickAction>;
}

typedef BoardLog =
{
	var act:Int;
	var board:Int;
	var target:Int;

	/** The boss rule and its letter, on a boss board. */
	@:optional var boss:String;

	@:optional var bossLetter:String;

	/** What the run held going in. */
	var lives:Int;

	var coins:Int;
	var pegs:Int;
	var shots:Int;
	var levels:Dynamic<Int>;
	var relics:Array<String>;

	var rounds:Array<RoundLog>;

	/** Set when the board is finished. */
	@:optional var result:BoardResult;

	@:optional var pick:PickLog;

	/** True if the game was closed or quit mid-board; the board was then started again. */
	@:optional var abandoned:Bool;
}

typedef RunLogData =
{
	var format:Int;
	var version:String;
	var commit:String;
	var built:String;
	var platform:String;
	var started:String;

	/** Times the run was continued from a save. */
	var resumed:Int;

	/** Debug cheat keys used (T, C, R, P, B), so cheated runs can be left out. */
	var cheats:Array<String>;

	var boards:Array<BoardLog>;

	/** "lost", "won" or "ended" once the run is over. */
	@:optional var end:String;

	@:optional var exported:String;
}

/**
 * A record of everything that happened in a run, for playtest data: each board's state going
 * in, the pegs dealt each round, every shot's aim and the letters it collected, every word with
 * its score breakdown, how the board went, and every pick, purchase and relic. Exported as JSON
 * from the pause menu. Tagged with the game version and commit so it can be read against the
 * rules it was played under. Plain Haxe, so the tests can use it without Flixel.
 */
class RunLog
{
	public static inline var FORMAT = 1;

	public var data(default, null):RunLogData;

	public function new(platform = "")
	{
		data = {
			format: FORMAT,
			version: Version.NUMBER,
			commit: Version.COMMIT,
			built: Version.BUILT,
			platform: platform,
			started: now(),
			resumed: 0,
			cheats: [],
			boards: []
		};
	}

	static function now():String
		return DateTools.format(Date.now(), "%Y-%m-%d %H:%M:%S");

	/** A tile or peg as logged: "e", "e:2L", "bumper". */
	public static function tile(letter:String, kind:PegKind):String
	{
		var t = tag(kind);
		return letter == "" ? t : t == "" ? letter : '$letter:$t';
	}

	/** Short name for a peg kind: "" for plain, "2L", "1.5W", "gold", "ball", "bomb", "bumper", "split". */
	public static function tag(kind:PegKind):String
	{
		return switch (kind)
		{
			case Normal: "";
			case LetterMult(n): '${n}L';
			case WordMult(n): '${n}W';
			case Gold: "gold";
			case ExtraBall: "ball";
			case Bomb: "bomb";
			case Bumper: "bumper";
			case Split: "split";
		}
	}

	function board():Null<BoardLog>
		return data.boards.length == 0 ? null : data.boards[data.boards.length - 1];

	function round():Null<RoundLog>
	{
		var b = board();
		return b == null || b.rounds.length == 0 ? null : b.rounds[b.rounds.length - 1];
	}

	function shot():Null<ShotLog>
	{
		var r = round();
		return r == null || r.shots.length == 0 ? null : r.shots[r.shots.length - 1];
	}

	/** A board starts. A board before it that never finished is marked abandoned. */
	public function startBoard(run:Run)
	{
		var last = board();
		if (last != null && last.result == null)
			last.abandoned = true;
		var levels:Dynamic<Int> = {};
		var ids = [for (id in run.levels.keys()) id];
		ids.sort((a, b) -> a < b ? -1 : 1);
		for (id in ids)
			Reflect.setField(levels, id, run.levels.get(id));
		var b:BoardLog = {
			act: run.act,
			board: run.board,
			target: run.target(),
			lives: run.lives,
			coins: run.coins,
			pegs: run.pegs,
			shots: run.shots,
			levels: levels,
			relics: [for (r in run.relics) Type.enumConstructor(r)],
			rounds: []
		};
		if (run.isBoss)
		{
			b.boss = Type.enumConstructor(run.boss);
			if (run.bossLetter != "")
				b.bossLetter = run.bossLetter;
		}
		data.boards.push(b);
	}

	public function startRound(round:Int, pegs:Array<String>)
	{
		var b = board();
		if (b == null)
			return;
		b.rounds.push({
			round: round,
			pegs: pegs,
			shots: [],
			words: []
		});
	}

	public function startShot(aim:Float)
	{
		var r = round();
		if (r != null)
			r.shots.push({aim: Math.round(aim * 10000) / 10000, hits: [], bumps: 0});
	}

	public function hit(letter:String, kind:PegKind)
	{
		var s = shot();
		if (s != null)
			s.hits.push(tile(letter, kind));
	}

	public function bump()
	{
		var s = shot();
		if (s != null)
			s.bumps++;
	}

	public function word(word:String, tiles:Array<String>, points:Int, scored:WordScore, goldCoins:Int)
	{
		var r = round();
		if (r == null)
			return;
		r.words.push({
			word: word,
			tiles: tiles,
			score: scored.score,
			points: points,
			lengthMult: scored.lengthMult,
			parts: scored.parts,
			goldCoins: goldCoins
		});
	}

	public function endRound(leftover:String, leftoverBonus:Int, total:Int, coins:Int, boardScore:Int)
	{
		var r = round();
		if (r == null)
			return;
		r.leftover = leftover;
		r.leftoverBonus = leftoverBonus;
		r.total = total;
		r.coins = coins;
		r.boardScore = boardScore;
	}

	/** The board is over: how it went, and the pick that follows (if the run goes on). */
	public function endBoard(result:BoardResult, run:Run)
	{
		var b = board();
		if (b == null)
			return;
		b.result = result;
		if (result.ended)
			data.end = "lost";
		else if (run.pick != null)
			b.pick = {relic: run.pick.relic, offers: run.pick.offers.copy(), actions: []};
	}

	/** Something done on the pick screen. `offers` is given when the cards on offer changed. */
	public function pickAction(action:String, coins:Int, ?id:String, ?cost:Int, ?offers:Array<String>)
	{
		var b = board();
		if (b == null || b.pick == null)
			return;
		var a:PickAction = {action: action, coins: coins};
		if (id != null)
			a.id = id;
		if (cost != null)
			a.cost = cost;
		if (offers != null)
			a.offers = offers.copy();
		b.pick.actions.push(a);
	}

	public function endRun(how:String)
		data.end = how;

	public function resume()
		data.resumed++;

	public function cheat(key:String)
		if (data.cheats.indexOf(key) < 0)
			data.cheats.push(key);

	/** The log as JSON, stamped with when it was exported. */
	public function export(pretty = false):String
	{
		data.exported = now();
		return haxe.Json.stringify(data, null, pretty ? " " : null);
	}

	public function save():String
		return haxe.Json.stringify(data);

	/** A log from `save()` or `export()`, or null if it can't be read. */
	public static function load(s:String):Null<RunLog>
	{
		try
		{
			var d:RunLogData = haxe.Json.parse(s);
			if (d == null || d.format != FORMAT || d.boards == null)
				return null;
			var l = new RunLog();
			l.data = d;
			if (d.cheats == null)
				d.cheats = [];
			return l;
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}
}
