package;

import haxe.Json;
import plinko.*;
import plinko.DropRack;
import plinko.Engine;
import plinko.Ricochet;
import plinko.Trace;
import plinko.World;

/**
 * Engine tests. No dependencies beyond the Haxe std lib, so they run on any target:
 *   haxe test.hxml          (interp)
 *   haxe test-js.hxml       (node)
 *   haxe test-cpp.hxml      (native, same code path as Android)
 */
class TestMain
{
	static var passed = 0;
	static var failed = 0;
	static var current = "";

	/**
	 * Allowed |diff| for golden comparisons against the JS prototype. JS and interp are
	 * bit-identical. Native C++ can differ in the last bits on some machines (libm sin/cos,
	 * compiler float codegen), so it gets a small tolerance there. Ghost-vs-real-shot tests
	 * always stay exact, since both sides run the same native code.
	 */
	static var tol = 0.0;

	static final DICT = new Dict(["cat", "dog", "eat", "tea", "ate", "rate", "tear", "stare", "tears", "quiz", "zoo", "note", "tone", "stone", "notes"]);

	static function main()
	{
		var g:Dynamic = decodeFloats(Json.parse(GoldenData.JSON));

		run("rng matches mulberry32 from the JS prototype", () -> testRng(g));
		run("imul matches JS Math.imul", testImul);
		run("word scores and embedding match the prototype", () -> testScores(g));
		#if cpp
		tol = 1e-6;
		#end
		run("drop-rack board, rack and ghost paths match the prototype", () -> testDropGolden(g));
		run("ricochet board and ghost paths match the prototype", () -> testRicochetGolden(g));
		tol = 0.0;
		run("fixed step carries remainder and caps steps per frame", testFixedStep);
		run("drop-rack: ghost path == real shot, step by step", testDropTraceMatchesRealStepwise);
		run("drop-rack: ghost path == real shot at any frame rate", testDropTraceMatchesRealFrameRates);
		run("drop-rack: ghost path with nudges == real nudged shot", testDropNudges);
		run("drop-rack: short ghost path is a prefix of the real path", testShortGhostIsPrefix);
		run("ricochet: ghost path == real shot and tape order", testRicochetTraceMatchesReal);
		run("drop-rack: fire finds best word and clears slots", testDropFire);
		run("ricochet: collect phase, then several words per round with the tape closing up", testRicochetWordPhase);
		run("ricochet: touched pegs are removed after the ball, and the next ghost matches", testRicochetRemovesSpent);

		var summary = '$passed passed, $failed failed';
		println(summary);
		exit(failed == 0 ? 0 : 1);
	}

	// ---------- tiny harness ----------

	static function run(name:String, f:() -> Void)
	{
		current = name;
		var before = failed;
		try
		{
			f();
		}
		catch (e:haxe.Exception)
		{
			fail('exception: ${e.message}\n${e.stack}');
		}
		if (failed == before)
		{
			passed++;
			println('ok   - $name');
		}
		else
			println('FAIL - $name');
	}

	static function fail(msg:String, ?pos:haxe.PosInfos)
	{
		failed++;
		println('       ${pos.lineNumber}: $msg');
	}

	static function eq<T>(expected:T, actual:T, what:String, ?pos:haxe.PosInfos):Bool
	{
		if (expected != actual)
		{
			fail('$what: expected $expected, got $actual', pos);
			return false;
		}
		return true;
	}

	/** Floats must match exactly: the port is meant to be bit-identical to the JS engine. */
	static function feq(expected:Null<Float>, actual:Null<Float>, what:String, ?pos:haxe.PosInfos):Bool
	{
		if (expected == null || actual == null)
			return eq(expected, actual, what, pos);
		var e:Float = expected, a:Float = actual;
		if (e != a && !(Math.abs(a - e) <= tol))
		{
			fail('$what: expected $e, got $a (diff ${a - e})', pos);
			return false;
		}
		return true;
	}

	static function println(s:String)
	{
		#if js
		js.Syntax.code("console.log({0})", s);
		#else
		Sys.println(s);
		#end
	}

	static function exit(code:Int)
	{
		#if js
		js.Syntax.code("process.exit({0})", code);
		#else
		Sys.exit(code);
		#end
	}

	// ---------- golden comparisons ----------

	/** Turn "f:HIGH:LOW" strings from tools/golden.js back into exact Floats. */
	static function decodeFloats(v:Dynamic):Dynamic
	{
		if (Std.isOfType(v, String))
		{
			var s:String = v;
			if (StringTools.startsWith(s, "f:"))
			{
				var p = s.split(":");
				return haxe.io.FPHelper.i64ToDouble(Std.parseInt(p[2]), Std.parseInt(p[1]));
			}
			return v;
		}
		if (Std.isOfType(v, Array))
		{
			var a:Array<Dynamic> = v;
			for (i in 0...a.length)
				a[i] = decodeFloats(a[i]);
			return a;
		}
		if (v != null && Reflect.isObject(v) && !Std.isOfType(v, String))
		{
			for (f in Reflect.fields(v))
				Reflect.setField(v, f, decodeFloats(Reflect.field(v, f)));
		}
		return v;
	}

	static function testRng(g:Dynamic)
	{
		for (row in (g.rng : Array<Dynamic>))
		{
			var r = new Rng(row.seed);
			var vs:Array<Float> = row.v;
			for (i in 0...vs.length)
				if (!feq(vs[i], r.next(), 'seed ${row.seed} value $i'))
					break;
		}
	}

	static function testImul()
	{
		// reference values from node: Math.imul(a, b)
		eq(-5, Rng.imul(-1, 5), "imul(-1,5)");
		eq(1, Rng.imul(0x7fffffff, 0x7fffffff), "imul(max,max)");
		eq(-67153019, Rng.imul(123456789, 987654321), "imul(123456789,987654321)");
		eq(0, Rng.imul(0x10000, 0x10000), "imul(2^16,2^16)");
	}

	static function testScores(g:Dynamic)
	{
		for (s in (g.scores : Array<Dynamic>))
		{
			var w:String = s.word;
			eq((s.drop : Int), Letters.dropScore(w), 'dropScore($w)');
			eq((s.r0 : Int), Letters.ricochetScore(w, 0), 'ricochetScore($w,0)');
			eq((s.r1 : Int), Letters.ricochetScore(w, 1), 'ricochetScore($w,1)');
			eq((s.rFull : Int), Letters.ricochetScore(w, Std.int(Math.max(0, w.length - 1))), 'ricochetScore($w,full)');
		}
		for (e in (g.embeds : Array<Dynamic>))
		{
			var tape:String = e.tape;
			var res = Letters.embed(e.word, tape.split(""));
			if (e.res == null)
				eq(null, res, 'embed(${e.word}, $tape)');
			else if (eq(true, res != null, 'embed(${e.word}, $tape) found'))
			{
				eq((e.res.adj : Int), res.adj, 'embed adj');
				eq(Std.string(e.res.idx), Std.string(res.idx), 'embed idx');
			}
		}
	}

	static function checkTrace(exp:Dynamic, t:TraceResult, what:String)
	{
		feq(exp.landedX, t.landedX, '$what landedX');
		eq((exp.hits : Int), t.hits, '$what hits');
		eq(Std.string(exp.hitIds), Std.string(t.hitIds), '$what hitIds');
		eq((exp.done : Bool), t.done, '$what done');
		eq((exp.n : Int), t.pts.length, '$what point count');
		feq(exp.last.x, t.pts[t.pts.length - 1].x, '$what last.x');
		feq(exp.last.y, t.pts[t.pts.length - 1].y, '$what last.y');
		var mid = t.pts[Math.floor(t.pts.length / 2)];
		feq(exp.mid.x, mid.x, '$what mid.x');
		feq(exp.mid.y, mid.y, '$what mid.y');
	}

	static function testDropGolden(g:Dynamic)
	{
		for (d in (g.drop : Array<Dynamic>))
		{
			var game = new DropRack(DICT, {seed: d.seed});
			eq((d.rack : String), game.rack.join(""), 'seed ${d.seed} rack');
			for (c in (d.full : Array<Dynamic>))
				checkTrace(c.t, Trace.shot(game.world, game.clampX(c.x), game.dropY, 0, 0, null, 6000), 'seed ${d.seed} x=${c.x} full');
			for (c in (d.short : Array<Dynamic>))
				checkTrace(c.t, game.preview(c.x), 'seed ${d.seed} x=${c.x} short');
			var nudges = [60 => 130.0, 140 => -130.0];
			checkTrace(d.nudged, Trace.shot(game.world, game.clampX(250), game.dropY, 0, 0, null, 6000, nudges), 'seed ${d.seed} nudged');
		}
	}

	static function testRicochetGolden(g:Dynamic)
	{
		for (d in (g.ricochet : Array<Dynamic>))
		{
			var game = new Ricochet(DICT, {seed: d.seed});
			var pegs:Array<Dynamic> = d.pegs;
			if (!eq(pegs.length, game.pegs.length, 'seed ${d.seed} peg count'))
				continue;
			for (i in 0...pegs.length)
			{
				feq(pegs[i].x, game.pegs[i].x, 'peg $i x');
				feq(pegs[i].y, game.pegs[i].y, 'peg $i y');
				eq((pegs[i].ch : String), game.pegs[i].ch, 'peg $i letter');
			}
			for (c in (d.full : Array<Dynamic>))
				checkTrace(c.t, game.preview(c.a, -1), 'seed ${d.seed} angle=${c.a}');
		}
	}

	// ---------- clock ----------

	static function testFixedStep()
	{
		var c = new FixedStep();
		eq(4, c.advance(1 / 60), "60 fps frame = 4 steps");
		eq(8, c.advance(1 / 30), "30 fps frame = 8 steps");
		var total = 0;
		for (_ in 0...144)
			total += c.advance(1 / 144);
		eq(240, total, "one second at 144 fps = 240 steps (remainder carried)");
		eq(Engine.MAX_STEPS_PER_FRAME, c.advance(0.5), "long frame is capped");
		eq(0, c.advance(0), "backlog dropped after cap");
	}

	// ---------- ghost path == real shot ----------

	static final DROP_SEEDS = [1, 2, 3, 7, 42, 99, 1234];

	static function xsFor(game:DropRack):Array<Float>
	{
		var r = new Rng(777);
		return [for (_ in 0...25) r.next() * game.W];
	}

	/** Play a real drop by calling `stepper` until it lands; record the path like the ghost does. */
	static function realDrop(game:DropRack, x:Float, frame:() -> Array<DropEvent>):{pts:Array<TracePoint>, slot:Int, hitIds:Array<Int>, landX:Float}
	{
		game.drop(x, 0);
		var pts:Array<TracePoint> = [{x: game.world.ball.x, y: game.world.ball.y}];
		var hitIds:Array<Int> = [];
		var slot = -1;
		var guard = 0;
		var sampled = 0;
		while (game.phase == Fall && guard++ < 100000)
		{
			for (ev in frame())
				switch (ev)
				{
					case Landed(s, _, _):
						slot = s;
					case Phys(Hit(id, _, _, _)):
						if (hitIds.indexOf(id) < 0)
							hitIds.push(id);
					default:
				}
			if (game.world.steps % Trace.SAMPLE_EVERY == 0 && game.world.steps != sampled)
			{
				sampled = game.world.steps;
				pts.push({x: game.world.ball.x, y: game.world.ball.y});
			}
		}
		return {pts: pts, slot: slot, hitIds: hitIds, landX: game.world.ball.x};
	}

	static function testDropTraceMatchesRealStepwise()
	{
		for (seed in DROP_SEEDS)
		{
			var game = new DropRack(DICT, {seed: seed, rack: 99});
			for (x in xsFor(game))
			{
				var ghost = game.preview(x, -1);
				var real = realDrop(game, x, () -> game.stepN(1));
				var what = 'seed $seed x=$x';
				if (!eq(true, ghost.done, '$what ghost finished'))
					continue;
				feq(ghost.landedX, real.landX, '$what landing x');
				eq(game.slotAt(ghost.landedX), real.slot, '$what slot');
				eq(Std.string(ghost.hitIds), Std.string(real.hitIds), '$what pegs touched');
				// every sampled ghost point (except the final one) equals the real ball at that step
				for (i in 0...ghost.pts.length - 1)
				{
					if (!feq(ghost.pts[i].x, real.pts[i].x, '$what pt $i x'))
						break;
					feq(ghost.pts[i].y, real.pts[i].y, '$what pt $i y');
				}
				game.page = 0; // keep the game alive for the next drop
			}
		}
	}

	static function testDropTraceMatchesRealFrameRates()
	{
		var frameSets:Array<{name:String, dt:Rng->Float}> = [
			{name: "60fps", dt: _ -> 1 / 60},
			{name: "30fps", dt: _ -> 1 / 30},
			{name: "144fps", dt: _ -> 1 / 144},
			{name: "jitter", dt: r -> 0.004 + r.next() * 0.05},
			{name: "stalls", dt: r -> r.next() < 0.1 ? 0.4 : 1 / 60}, // hits the per-frame cap
		];
		for (fs in frameSets)
			for (seed in DROP_SEEDS)
			{
				var game = new DropRack(DICT, {seed: seed, rack: 99});
				var jr = new Rng(seed + 5);
				for (x in xsFor(game))
				{
					var ghost = game.preview(x, -1);
					var real = realDrop(game, x, () -> game.update(fs.dt(jr)));
					var what = '${fs.name} seed $seed x=$x';
					feq(ghost.landedX, real.landX, '$what landing x');
					eq(game.slotAt(ghost.landedX), real.slot, '$what slot');
					eq(Std.string(ghost.hitIds), Std.string(real.hitIds), '$what pegs touched');
				}
			}
	}

	static function testDropNudges()
	{
		for (seed in DROP_SEEDS)
		{
			var game = new DropRack(DICT, {seed: seed, rack: 99, nudges: 3});
			var nr = new Rng(seed * 13);
			for (x in xsFor(game))
			{
				// real shot at 60 fps with up to 3 random nudges
				game.drop(x, 0);
				game.nudgesLeft = 3;
				var slot = -1;
				while (game.phase == Fall)
				{
					if (nr.next() < 0.04)
						game.nudge(nr.next() < 0.5 ? -1 : 1);
					for (ev in game.update(1 / 60))
						switch (ev)
						{
							case Landed(s, _, _): slot = s;
							default:
						}
				}
				var ghost = game.previewInFlight(-1);
				var what = 'seed $seed x=$x nudges=${[for (k in game.nudgeLog.keys()) k]}';
				feq(ghost.landedX, game.world.ball.x, '$what landing x');
				eq(game.slotAt(ghost.landedX), slot, '$what slot');
				game.page = 0;
			}
		}
	}

	static function testShortGhostIsPrefix()
	{
		var game = new DropRack(DICT, {seed: 5});
		for (x in xsFor(game))
		{
			var short = game.preview(x, 3);
			var full = game.preview(x, -1);
			eq(true, short.pts.length <= full.pts.length, 'x=$x short not longer');
			for (i in 0...short.pts.length - 1)
				if (!feq(full.pts[i].x, short.pts[i].x, 'x=$x pt $i'))
					break;
		}
	}

	static function testRicochetTraceMatchesReal()
	{
		for (seed in [1, 2, 3, 11, 50])
		{
			var r = new Rng(seed * 101);
			for (shot in 0...12)
			{
				var game = new Ricochet(DICT, {seed: seed, ballsPerPage: 1});
				var angle = -1.3 + r.next() * 2.6;
				var ghost = game.preview(angle, -1);
				game.launch(angle);
				var fr = new Rng(shot);
				var guard = 0;
				while (game.phase == Fly && guard++ < 100000)
					game.update(0.005 + fr.next() * 0.03);
				var what = 'seed $seed angle=$angle';
				feq(ghost.pts[ghost.pts.length - 1].x, game.world.ball.x, '$what final x');
				feq(ghost.pts[ghost.pts.length - 1].y, game.world.ball.y, '$what final y');
				eq(Std.string(ghost.hitIds), Std.string([for (l in game.tape) l.peg]), '$what tape = pegs the ghost touches');
			}
		}
	}

	static function testRicochetRemovesSpent()
	{
		for (seed in [1, 2, 3])
		{
			var game = new Ricochet(DICT, {seed: seed, ballsPerPage: 3});
			var before = game.world.segs.length;
			game.launch(-0.4);
			while (game.phase == Fly)
				game.update(1 / 60);
			var spent = [for (i in 0...game.pegs.length) if (game.pegs[i].spent) i];
			eq(true, spent.length > 0, 'seed $seed first ball touched pegs');
			eq(before - spent.length, game.world.segs.length, 'seed $seed spent pegs removed');
			for (sg in game.world.segs)
				eq(false, game.pegs[sg.id].spent, 'seed $seed peg ${sg.id} still on board');
			// second ball: the ghost on the cleared board still equals the real shot
			var ghost = game.preview(0.3, -1);
			var tapeBefore = game.tape.length;
			game.launch(0.3);
			while (game.phase == Fly)
				game.update(1 / 45);
			feq(ghost.pts[ghost.pts.length - 1].x, game.world.ball.x, 'seed $seed second ball final x');
			eq(Std.string(ghost.hitIds), Std.string([for (i in tapeBefore...game.tape.length) game.tape[i].peg]), 'seed $seed second ball tape');
		}
	}

	static function testDropFire()
	{
		var game = new DropRack(DICT, {seed: 1});
		game.row = [null, "s", "t", "o", "n", "e", null, "c", "a"];
		var b = game.fire();
		if (eq(true, b != null, "found a word"))
		{
			eq("stone", b.word, "best word");
			eq(Letters.dropScore("stone"), b.dmg, "score");
			eq(Std.string([null, null, null, null, null, null, null, "c", "a"]), Std.string(game.row), "slots cleared");
			eq(1, game.page, "page advanced");
		}
	}

	static function testRicochetWordPhase()
	{
		var game = new Ricochet(DICT, {seed: 1, ballsPerPage: 2});
		game.tape = [for (c in "xcatzdogq".split("")) {ch: c, peg: -1}];
		// collect phase: no spelling, no submitting
		game.toggle(1);
		eq(0, game.sel.length, "can't pick letters while aiming");
		eq(true, game.submit() == null, "can't submit while aiming");
		game.stopEarly();
		eq(Pick, game.phase, "done moves to the word phase");
		eq(false, game.launch(0.1), "board locked in the word phase");

		for (i in [1, 2, 3])
			game.toggle(i);
		var w = game.submit();
		if (eq(true, w != null, "cat is a word"))
		{
			eq("cat", w.word, "first word");
			eq(Letters.ricochetScore("cat", 2), w.dmg, "first word score");
		}
		eq("xzdogq", [for (l in game.tape) l.ch].join(""), "used letters leave and the rest close up");
		eq(0, game.sel.length, "selection cleared");
		eq(Pick, game.phase, "still in the word phase");
		eq(0, game.page, "same round");

		game.toggle(3);
		game.toggle(2);
		game.toggle(1);
		eq("zdo", game.current().word, "letters always read in tape order");
		game.toggle(1);
		game.toggle(4);
		eq("dog", game.current().word, "skipping letters is allowed");
		eq(true, game.submit() != null, "dog is a word");
		eq("xzq", [for (l in game.tape) l.ch].join(""), "tape after two words");
		game.toggle(0);
		eq(true, game.submit() == null, "invalid word is refused");
		eq("xzq", [for (l in game.tape) l.ch].join(""), "refused word leaves the tape alone");

		// shuffles: 3 per round, word phase only, keep the same letters
		eq(3, game.shufflesLeft, "3 shuffles per round");
		game.toggle(0);
		eq(true, game.shuffle(), "shuffle works in the word phase");
		eq(0, game.sel.length, "shuffle clears the selection");
		var sorted = [for (l in game.tape) l.ch];
		sorted.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
		eq("qxz", sorted.join(""), "shuffle keeps the same letters");
		eq(true, game.shuffle(), "second shuffle");
		eq(true, game.shuffle(), "third shuffle");
		eq(false, game.shuffle(), "no fourth shuffle");
		eq(0, game.shufflesLeft, "shuffles used up");

		var total = game.roundScore;
		eq(game.score, total, "running score includes both words");
		var r = game.finish();
		eq(2, r.words.length, "round summary lists both words");
		eq(total, r.total, "round total");
		eq(1, game.page, "finish starts the next round");
		eq(Aim, game.phase, "next round starts in the collect phase");
		eq(0, game.tape.length, "leftover letters don't carry over");
		eq(0, game.roundWords.length, "word list resets");
		eq(3, game.shufflesLeft, "shuffles reset each round");
		eq(false, game.shuffle(), "can't shuffle in the collect phase");
	}
}
