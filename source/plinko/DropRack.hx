package plinko;

import plinko.Engine;
import plinko.Trace;
import plinko.World;

typedef DropRackOptions =
{
	@:optional var target:Int;
	@:optional var pages:Int;
	@:optional var rack:Int;
	@:optional var slots:Int;
	@:optional var nudges:Int;
	@:optional var nudgeV:Float;
	@:optional var previewBounces:Int;
	@:optional var minLen:Int;
	@:optional var seed:Int;
	@:optional var rows:Int;
	@:optional var spacing:Float;
}

enum DropPhase
{
	Place;
	Fall;
	Won;
	Lost;
}

enum DropEvent
{
	Landed(slot:Int, ch:String, replaced:Null<String>);
	Phys(e:PhysEvent);
}

typedef WordPick =
{
	var word:String;
	var from:Int;
	var to:Int;
	var dmg:Int;
}

/**
 * Mode B, Drop-rack: lettered balls fall through staggered pegs into slots; a run of
 * filled slots that spells a word can be fired for points. Ported from the JS prototype.
 */
class DropRack
{
	public var dict:Dict;

	public var target = 60;
	public var pages = 5;
	public var rackSize = 7;
	public var slots = 9;
	public var nudges = 3;
	public var nudgeV = 130.0;
	public var previewBounces = 3; // < 0 means full path
	public var minLen = 3;
	public var seed = 1;
	public var rows = 5;
	public var spacing = 84.0;

	public var slotW = 56.0;
	public var W:Float;
	public var H = 640.0;
	public var ballR = 13.0;
	public var pegR = 7.0;
	public var slotTop = 500.0;
	public var floorY = 620.0;
	public var dropY = 34.0;

	public var world:World;
	public var bag:Array<String> = [];
	public var rack:Array<String> = [];
	public var row:Array<Null<String>>;
	public var page = 0;
	public var score = 0;
	public var phase:DropPhase = Place;
	public var nudgesLeft:Int;
	public var sel = 0;
	public var flying:Null<String> = null;
	public var log:Array<{page:Int, word:Null<String>, dmg:Int}> = [];

	/** Where the current ball was dropped from, and the nudges applied so far (step -> vx). */
	public var dropX = 0.0;

	public var nudgeLog:Map<Int, Float> = new Map();

	var r:Rng;
	var clock = new FixedStep();

	public function new(dict:Dict, ?o:DropRackOptions)
	{
		this.dict = dict;
		if (o != null)
		{
			if (o.target != null) target = o.target;
			if (o.pages != null) pages = o.pages;
			if (o.rack != null) rackSize = o.rack;
			if (o.slots != null) slots = o.slots;
			if (o.nudges != null) nudges = o.nudges;
			if (o.nudgeV != null) nudgeV = o.nudgeV;
			if (o.previewBounces != null) previewBounces = o.previewBounces;
			if (o.minLen != null) minLen = o.minLen;
			if (o.seed != null) seed = o.seed;
			if (o.rows != null) rows = o.rows;
			if (o.spacing != null) spacing = o.spacing;
		}
		W = slotW * slots;
		r = new Rng(seed * 31 + 7);
		row = [for (_ in 0...slots) null];
		nudgesLeft = nudges;
		buildWorld();
		refill();
	}

	function buildWorld():Void
	{
		var segs:Array<Capsule> = [];
		var id = 0;
		for (rr in 0...rows)
		{
			var y = 110 + rr * 66;
			var off = (rr % 2) * (spacing / 2);
			var x = off + spacing / 2;
			while (x < W - 4)
			{
				if (!(x < 10 || x > W - 10))
					segs.push({x1: x, y1: y, x2: x, y2: y, r: pegR, id: id++});
				x += spacing;
			}
		}
		for (k in 1...slots)
			segs.push({x1: k * slotW, y1: slotTop, x2: k * slotW, y2: floorY, r: 3, id: id++});
		world = new World({w: W, h: H, segs: segs, ballR: ballR, g: 900, e: 0.5, floorY: floorY});
	}

	function draw1():String
	{
		if (bag.length == 0)
		{
			for (i in 0...26)
				for (_ in 0...Letters.FREQ[i])
					bag.push(Letters.ALPHABET.charAt(i));
			var i = bag.length - 1;
			while (i > 0)
			{
				var j = Math.floor(r.next() * (i + 1));
				var tmp = bag[i];
				bag[i] = bag[j];
				bag[j] = tmp;
				i--;
			}
		}
		return bag.pop();
	}

	function refill():Void
	{
		while (rack.length < rackSize)
			rack.push(draw1());
	}

	public function clampX(x:Float):Float
	{
		return Math.max(ballR, Math.min(W - ballR, x));
	}

	public function slotAt(x:Float):Int
	{
		var s = Math.floor(x / slotW);
		return s < 0 ? 0 : s > slots - 1 ? slots - 1 : s;
	}

	/** Ghost path for a drop at `x`, cut off after `previewBounces` bounces. Pass `bounces` to override. */
	public function preview(x:Float, ?bounces:Null<Int>):TraceResult
	{
		var b = bounces == null ? previewBounces : bounces;
		return Trace.shot(world, clampX(x), dropY, 0, 0, b < 0 ? null : b, 6000);
	}

	/** Ghost path of the ball in flight, including the nudges already applied. */
	public function previewInFlight(?bounces:Null<Int>):TraceResult
	{
		var b = bounces == null ? previewBounces : bounces;
		return Trace.shot(world, dropX, dropY, 0, 0, b < 0 ? null : b, 6000, nudgeLog);
	}

	public function drop(x:Float, ?rackIdx:Null<Int>):Bool
	{
		if (phase != Place || rack.length == 0)
			return false;
		var i:Int = rackIdx == null ? sel : rackIdx;
		if (i < 0 || i >= rack.length)
			return false;
		flying = rack.splice(i, 1)[0];
		sel = Std.int(Math.max(0, Math.min(sel, rack.length - 1)));
		dropX = clampX(x);
		nudgeLog = new Map();
		world.spawn(dropX, dropY, 0, 0);
		clock.reset();
		phase = Fall;
		return true;
	}

	public function nudge(dir:Int):Bool
	{
		if (phase != Fall || nudgesLeft <= 0)
			return false;
		nudgesLeft--;
		var kick = dir * nudgeV;
		world.ball.vx += kick;
		var k = world.steps;
		nudgeLog.set(k, (nudgeLog.exists(k) ? nudgeLog.get(k) : 0) + kick);
		return true;
	}

	/** Advance by a real frame time; runs whole fixed steps (capped per frame). */
	public function update(elapsed:Float):Array<DropEvent>
	{
		return stepN(clock.advance(elapsed));
	}

	/** Run exactly `n` fixed physics steps (or until the ball lands). */
	public function stepN(n:Int):Array<DropEvent>
	{
		var out:Array<DropEvent> = [];
		if (phase != Fall)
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
					case Land(x, _, _):
						var s = slotAt(x);
						var old = row[s];
						row[s] = flying;
						out.push(Landed(s, flying, old));
						flying = null;
						phase = Place;
					default:
						out.push(Phys(ev));
				}
			}
			world.events.resize(0);
		}
		return out;
	}

	public function best():Null<WordPick>
	{
		var best:Null<WordPick> = null;
		for (a in 0...slots)
		{
			if (row[a] == null)
				continue;
			var w = "";
			var b = a;
			while (b < slots && row[b] != null)
			{
				w += row[b];
				if (w.length >= minLen && dict.has(w))
				{
					var s = Letters.dropScore(w);
					if (best == null || s > best.dmg)
						best = {word: w, from: a, to: b, dmg: s};
				}
				b++;
			}
		}
		return best;
	}

	public function fire():Null<WordPick>
	{
		if (phase != Place)
			return null;
		var b = best();
		if (b == null)
			return null;
		for (i in b.from...b.to + 1)
			row[i] = null;
		score += b.dmg;
		log.push({page: page, word: b.word, dmg: b.dmg});
		endPage();
		return b;
	}

	public function pass():Bool
	{
		if (phase != Place)
			return false;
		log.push({page: page, word: null, dmg: 0});
		endPage();
		return true;
	}

	function endPage():Void
	{
		page++;
		nudgesLeft = nudges;
		refill();
		if (score >= target)
			phase = Won;
		else if (page >= pages)
			phase = Lost;
	}
}
