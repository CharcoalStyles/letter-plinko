package plinko;

typedef TracePoint =
{
	var x:Float;
	var y:Float;
}

typedef TraceResult =
{
	/** Sampled path: the start, every 4th step, and the final position. */
	var pts:Array<TracePoint>;

	/** Total Hit events (counts repeat contacts with the same capsule). */
	var hits:Int;

	/** Capsule ids touched, in first-touch order. */
	var hitIds:Array<Int>;

	/** X where the ball landed on the floor, or null if it did not land. */
	var landedX:Null<Float>;

	/** True if the ball finished (landed or exited) inside the step budget. */
	var done:Bool;

	/** Fixed steps simulated. */
	var steps:Int;
}

/**
 * The deterministic ghost path (`trace()` in the JS prototype). It clones the world
 * and runs the same fixed-step physics the real shot will use, so the path is exact.
 */
class Trace
{
	/** Sample the ball position every this many steps. */
	public static inline var SAMPLE_EVERY = 4;

	/**
	 * @param maxHits  stop after this many bounces (null = full path)
	 * @param maxSteps safety cap on simulated steps
	 * @param nudges   optional map of step index -> vx kick, applied right after that many steps (0 = before the first)
	 */
	public static function shot(world:World, x:Float, y:Float, vx:Float, vy:Float, ?maxHits:Null<Int>, maxSteps:Int = 3000,
			?nudges:Map<Int, Float>):TraceResult
	{
		var w = world.clone();
		w.spawn(x, y, vx, vy);
		var pts:Array<TracePoint> = [{x: x, y: y}];
		var hits = 0, n = 0;
		var landed:Null<Float> = null;
		var hitIds:Array<Int> = [];
		// a nudge keyed 0 was applied after the drop but before the first step
		if (nudges != null && nudges.exists(0))
			w.ball.vx += nudges.get(0);
		while (w.ball.alive && n < maxSteps)
		{
			w.step(Engine.DT);
			n++;
			if (nudges != null && nudges.exists(n))
				w.ball.vx += nudges.get(n);
			if (n % SAMPLE_EVERY == 0)
				pts.push({x: w.ball.x, y: w.ball.y});
			for (ev in w.events)
			{
				switch (ev)
				{
					case Hit(id, _, _, _):
						hits++;
						if (hitIds.indexOf(id) < 0)
							hitIds.push(id);
					case Land(lx, _, _):
						landed = lx;
					default:
				}
			}
			w.events.resize(0);
			if (maxHits != null && hits > maxHits)
				break;
		}
		pts.push({x: w.ball.x, y: w.ball.y});
		return {
			pts: pts,
			hits: hits,
			hitIds: hitIds,
			landedX: landed,
			done: !w.ball.alive,
			steps: n
		};
	}
}
