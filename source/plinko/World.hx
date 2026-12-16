package plinko;

/**
 * Static geometry is a list of capsules. A peg is a capsule with zero length
 * (x1 == x2, y1 == y2); slot walls are long, thin capsules.
 */
typedef Capsule =
{
	var x1:Float;
	var y1:Float;
	var x2:Float;
	var y2:Float;
	var r:Float;
	var id:Int;
}

class Ball
{
	public var x:Float;
	public var y:Float;
	public var vx:Float;
	public var vy:Float;
	public var alive:Bool = true;

	// anti-wedge bookkeeping (open-bottom boards only)
	public var ax:Float;
	public var ay:Float;
	public var at:Float = 0;

	public function new(x:Float, y:Float, vx:Float, vy:Float)
	{
		this.x = x;
		this.y = y;
		this.vx = vx;
		this.vy = vy;
		ax = x;
		ay = y;
	}
}

enum PhysEvent
{
	/** First contact with capsule `id` since the ball last left it. (cx, cy) is the contact point on the capsule. */
	Hit(id:Int, cx:Float, cy:Float, t:Float);

	/** The ball reached the floor (closed-bottom boards). */
	Land(x:Float, y:Float, t:Float);

	/** The ball was wedged and got kicked free (open-bottom boards). */
	Kick;

	/** The ball left the board or timed out (open-bottom boards). */
	Exit(t:Float);
}

typedef WorldOptions =
{
	var w:Float;
	var h:Float;
	var segs:Array<Capsule>;
	var ballR:Float;
	@:optional var g:Float;
	@:optional var e:Float;
	@:optional var floorY:Null<Float>;
}

/**
 * Tiny deterministic ball-vs-capsule physics. Always advance it with `step(Engine.DT)`;
 * the ghost path (`Trace.shot`) relies on the real shot using exactly the same steps.
 */
class World
{
	public var w:Float;
	public var h:Float;
	public var g:Float;
	public var e:Float;
	public var segs:Array<Capsule>;
	public var ballR:Float;
	public var floorY:Null<Float>;

	public var ball:Ball = null;
	public var t:Float = 0;

	/** Number of fixed steps taken since the last spawn. */
	public var steps:Int = 0;

	public var events:Array<PhysEvent> = [];

	var touch:Map<Int, Bool> = new Map();

	public function new(o:WorldOptions)
	{
		w = o.w;
		h = o.h;
		g = o.g == null ? 900 : o.g;
		e = o.e == null ? 0.62 : o.e;
		segs = o.segs;
		ballR = o.ballR;
		floorY = o.floorY;
	}

	/** A fresh world sharing the same (immutable) geometry, with no ball. */
	public function clone():World
	{
		return new World({
			w: w,
			h: h,
			g: g,
			e: e,
			segs: segs,
			ballR: ballR,
			floorY: floorY
		});
	}

	public function spawn(x:Float, y:Float, vx:Float, vy:Float):Void
	{
		ball = new Ball(x, y, vx, vy);
		t = 0;
		steps = 0;
		touch.clear();
		events = [];
	}

	public function step(dt:Float):Void
	{
		var b = ball;
		if (b == null || !b.alive)
			return;
		var r = ballR;
		b.vy += g * dt;
		b.x += b.vx * dt;
		b.y += b.vy * dt;
		t += dt;
		steps++;
		for (_ in 0...2)
		{
			for (s in segs)
			{
				var dx = s.x2 - s.x1, dy = s.y2 - s.y1, l2 = dx * dx + dy * dy;
				var u = l2 != 0 ? ((b.x - s.x1) * dx + (b.y - s.y1) * dy) / l2 : 0.0;
				u = u < 0 ? 0 : u > 1 ? 1 : u;
				var cx = s.x1 + dx * u, cy = s.y1 + dy * u;
				var nx = b.x - cx, ny = b.y - cy;
				var d = Math.sqrt(nx * nx + ny * ny), R = r + s.r;
				if (d < R)
				{
					if (d > 1e-6)
					{
						nx /= d;
						ny /= d;
					}
					else
					{
						nx = 0;
						ny = -1;
					}
					b.x += nx * (R - d);
					b.y += ny * (R - d);
					var vn = b.vx * nx + b.vy * ny;
					if (vn < 0)
					{
						b.vx -= (1 + e) * vn * nx;
						b.vy -= (1 + e) * vn * ny;
						b.vx *= 0.995;
					}
					if (!touch.exists(s.id))
					{
						touch.set(s.id, true);
						events.push(Hit(s.id, cx, cy, t));
					}
				}
				else if (d > R + 2)
					touch.remove(s.id);
			}
		}
		if (b.x < r)
		{
			b.x = r;
			if (b.vx < 0)
				b.vx = -b.vx * e;
		}
		if (b.x > w - r)
		{
			b.x = w - r;
			if (b.vx > 0)
				b.vx = -b.vx * e;
		}
		if (floorY != null)
		{
			var fy:Float = floorY;
			if (b.y > fy - r)
			{
				b.y = fy - r;
				b.alive = false;
				events.push(Land(b.x, b.y, t));
			}
		}
		else
		{
			// open bottom: the ball is done when it leaves; kick it if it is wedged on a peg
			b.at += dt;
			if (b.at > 1.0)
			{
				var mx = b.x - b.ax, my = b.y - b.ay;
				if (Math.sqrt(mx * mx + my * my) < 6)
				{
					b.vx += ((t * 7919) % 2 < 1 ? 1 : -1) * 90;
					b.vy -= 60;
					events.push(Kick);
				}
				b.ax = b.x;
				b.ay = b.y;
				b.at = 0;
			}
			if (b.y > h + r || t > 25)
			{
				b.alive = false;
				events.push(Exit(t));
			}
		}
		if (b.y < -200)
			b.alive = false;
	}
}
