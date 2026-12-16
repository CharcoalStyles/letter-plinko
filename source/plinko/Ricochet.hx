package plinko;

import plinko.Engine;
import plinko.Trace;
import plinko.World;

typedef RicochetOptions =
{
	@:optional var target:Int;
	@:optional var pages:Int;
	@:optional var ballsPerPage:Int;
	@:optional var previewBounces:Int;
	@:optional var pegCount:Int;
	@:optional var minLen:Int;
	@:optional var seed:Int;
	@:optional var vowelBoost:Float;
	@:optional var removeSpent:Bool;
	@:optional var shufflesPerRound:Int;
}

/**
 * A round is a collect phase (Aim and Fly: shots only, no spelling) followed by a word
 * phase (Pick: the board is locked, spell as many words as you like, then finish).
 */
enum RicochetPhase
{
	Aim;
	Fly;
	Pick;
	Won;
	Lost;
}

enum RicochetEvent
{
	Collect(ch:String, x:Float, y:Float);
	Bounce(x:Float, y:Float);
	Phys(e:PhysEvent);
}

typedef Peg =
{
	var x:Float;
	var y:Float;
	var ch:String;
	var spent:Bool;
}

typedef TapeLetter =
{
	var ch:String;
	var peg:Int;
}

typedef RicochetWord =
{
	var word:String;
	var valid:Bool;
	var adj:Int;
	var dmg:Int;
	@:optional var idx:Array<Int>;
}

/**
 * Mode A, Ricochet: fire a ball from a cannon; the first touch of each lettered peg
 * adds its letter to a tape. Once the shots are used (or you stop early) the board locks and
 * you spell words from the tape, in tape order; each word's letters leave the tape and the rest
 * close up, so one round can score several words. Ported from the JS prototype.
 */
class Ricochet
{
	public var dict:Dict;

	public var target = 200;
	public var pages = 5;
	public var ballsPerPage = 2;
	public var previewBounces = 2; // < 0 means full path
	public var pegCount = 34;
	public var minLen = 3;
	public var seed = 1;
	public var vowelBoost = 1.5;

	/** Peggle-style: pegs the ball touched are removed from the board when that ball finishes. */
	public var removeSpent = true;

	public var W = 560.0;
	public var H = 660.0;
	public var cannonX:Float;
	public var cannonY = 26.0;
	public var speed = 560.0;
	public var ballR = 9.0;
	public var pegR = 11.0;

	public var page = 0;
	public var score = 0;
	public var phase:RicochetPhase = Aim;
	public var log:Array<{page:Int, word:Null<String>, dmg:Int, adj:Int}> = [];
	public var pegs:Array<Peg> = [];
	public var tape:Array<TapeLetter> = [];
	public var sel:Array<Int> = [];

	/** Shuffles of the tape allowed in each word phase. */
	public var shufflesPerRound = 3;

	public var shufflesLeft = 0;

	var shuffleRng:Rng;

	/** Words submitted this round, in order. */
	public var roundWords:Array<RicochetWord> = [];
	public var ballsLeft = 0;
	public var world:World;

	var clock = new FixedStep();

	public function new(dict:Dict, ?o:RicochetOptions)
	{
		this.dict = dict;
		if (o != null)
		{
			if (o.target != null) target = o.target;
			if (o.pages != null) pages = o.pages;
			if (o.ballsPerPage != null) ballsPerPage = o.ballsPerPage;
			if (o.previewBounces != null) previewBounces = o.previewBounces;
			if (o.pegCount != null) pegCount = o.pegCount;
			if (o.minLen != null) minLen = o.minLen;
			if (o.seed != null) seed = o.seed;
			if (o.vowelBoost != null) vowelBoost = o.vowelBoost;
			if (o.removeSpent != null) removeSpent = o.removeSpent;
			if (o.shufflesPerRound != null) shufflesPerRound = o.shufflesPerRound;
		}
		cannonX = W / 2;
		newPage();
	}

	function newPage():Void
	{
		var r = new Rng(seed * 1000 + page * 77 + 5);
		pegs = [];
		var tries = 0;
		while (pegs.length < pegCount && tries++ < 4000)
		{
			var x = 40 + r.next() * (W - 80), y = 120 + r.next() * (H - 230);
			var ok = true;
			for (p in pegs)
			{
				var dx = p.x - x, dy = p.y - y;
				if (!(Math.sqrt(dx * dx + dy * dy) > 64))
				{
					ok = false;
					break;
				}
			}
			if (ok)
				pegs.push({x: x, y: y, ch: Letters.pick(r, vowelBoost), spent: false});
		}
		tape = [];
		sel = [];
		roundWords = [];
		shufflesLeft = shufflesPerRound;
		shuffleRng = new Rng(seed * 1000 + page * 77 + 9);
		ballsLeft = ballsPerPage;
		phase = Aim;
		var segs:Array<Capsule> = [for (i in 0...pegs.length) {x1: pegs[i].x, y1: pegs[i].y, x2: pegs[i].x, y2: pegs[i].y, r: pegR, id: i}];
		world = new World({w: W, h: H, segs: segs, ballR: ballR, g: 900, e: 0.66});
	}

	public function vel(angle:Float):{vx:Float, vy:Float}
	{
		return {vx: Math.sin(angle) * speed, vy: Math.cos(angle) * speed};
	}

	public function preview(angle:Float, ?bounces:Null<Int>):TraceResult
	{
		var b = bounces == null ? previewBounces : bounces;
		var v = vel(angle);
		return Trace.shot(world, cannonX, cannonY, v.vx, v.vy, b < 0 ? null : b, 6000);
	}

	public function launch(angle:Float):Bool
	{
		if (phase != Aim)
			return false;
		var v = vel(angle);
		world.spawn(cannonX, cannonY, v.vx, v.vy);
		clock.reset();
		phase = Fly;
		return true;
	}

	public function update(elapsed:Float):Array<RicochetEvent>
	{
		return stepN(clock.advance(elapsed));
	}

	public function stepN(n:Int):Array<RicochetEvent>
	{
		var out:Array<RicochetEvent> = [];
		if (phase != Fly)
			return out;
		var k = 0;
		while (k < n && world.ball.alive)
		{
			world.step(Engine.DT);
			k++;
			for (ev in world.events)
			{
				switch (ev)
				{
					case Hit(id, cx, cy, _):
						var p = pegs[id];
						if (!p.spent)
						{
							p.spent = true;
							tape.push({ch: p.ch, peg: id});
							out.push(Collect(p.ch, p.x, p.y));
						}
						else
							out.push(Bounce(cx, cy));
					default:
						out.push(Phys(ev));
				}
			}
			world.events.resize(0);
		}
		if (!world.ball.alive)
		{
			if (removeSpent)
				world.segs = world.segs.filter(sg -> !pegs[sg.id].spent);
			ballsLeft--;
			phase = ballsLeft > 0 ? Aim : Pick;
		}
		return out;
	}

	public function stopEarly():Void
	{
		if (phase == Aim && tape.length >= minLen)
			phase = Pick;
	}

	public function toggle(i:Int):Void
	{
		if (phase != Pick || i < 0 || i >= tape.length)
			return;
		var k = sel.indexOf(i);
		if (k >= 0)
			sel.splice(k, 1);
		else
		{
			sel.push(i);
			sel.sort((a, b) -> a - b);
		}
	}

	public function current():RicochetWord
	{
		var word = [for (i in sel) tape[i].ch].join("");
		var adj = 0;
		for (k in 1...sel.length)
			if (sel[k] == sel[k - 1] + 1)
				adj++;
		var valid = word.length >= minLen && dict.has(word);
		return {word: word, valid: valid, adj: adj, dmg: valid ? Letters.ricochetScore(word, adj) : 0};
	}

	public function best():Null<RicochetWord>
	{
		var t = [for (l in tape) l.ch];
		var have = new Map<String, Bool>();
		for (c in t)
			have.set(c, true);
		var best:Null<RicochetWord> = null;
		for (w in dict.list)
		{
			if (w.length < minLen || w.length > t.length)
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
			var e = Letters.embed(w, t);
			if (e == null)
				continue;
			var s = Letters.ricochetScore(w, e.adj);
			if (best == null || s > best.dmg)
				best = {word: w, valid: true, idx: e.idx, adj: e.adj, dmg: s};
		}
		return best;
	}

	/**
	 * Word phase: put the tape letters in a random new order (uses one of the round's shuffles).
	 * Clears the selection. Returns false if no shuffle was done.
	 */
	public function shuffle():Bool
	{
		if (phase != Pick || shufflesLeft <= 0 || tape.length < 2)
			return false;
		var before = [for (l in tape) l.ch].join("");
		var distinct = false;
		for (l in tape)
			if (l.ch != tape[0].ch)
				distinct = true;
		var tries = 0;
		do
		{
			var i = tape.length;
			while (i > 1)
			{
				var j = shuffleRng.int(i);
				i--;
				var t = tape[i];
				tape[i] = tape[j];
				tape[j] = t;
			}
		}
		while (distinct && [for (l in tape) l.ch].join("") == before && ++tries < 10);
		sel = [];
		shufflesLeft--;
		return true;
	}

	/** Total of the words submitted this round. */
	public var roundScore(get, never):Int;

	function get_roundScore():Int
	{
		var t = 0;
		for (w in roundWords)
			t += w.dmg;
		return t;
	}

	/**
	 * Word phase: score the selected letters as a word and add it to this round's list.
	 * The used letters leave the tape and the rest close up, so more words can be made.
	 * Returns null (and changes nothing) if the selection is not a valid word.
	 */
	public function submit():Null<RicochetWord>
	{
		if (phase != Pick)
			return null;
		var c = current();
		if (!c.valid)
			return null;
		c.idx = sel.copy();
		score += c.dmg;
		roundWords.push(c);
		log.push({page: page, word: c.word, dmg: c.dmg, adj: c.adj});
		tape = [for (i in 0...tape.length) if (sel.indexOf(i) < 0) tape[i]];
		sel = [];
		return c;
	}

	/** End the word phase. Leftover letters are discarded and the next round starts. */
	public function finish():{words:Array<RicochetWord>, total:Int}
	{
		var out = {words: roundWords, total: roundScore};
		if (phase != Pick)
			return out;
		if (roundWords.length == 0)
			log.push({page: page, word: null, dmg: 0, adj: 0});
		endPage();
		return out;
	}

	function endPage():Void
	{
		page++;
		if (score >= target)
			phase = Won;
		else if (page >= pages)
			phase = Lost;
		else
			newPage();
	}
}
