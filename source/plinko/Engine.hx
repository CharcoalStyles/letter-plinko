package plinko;

/** Shared engine constants and the fixed-step clock. */
class Engine
{
	/** Physics runs at a fixed 240 Hz. */
	public static inline var HZ = 240;

	public static inline var DT = 1 / HZ;

	/**
	 * Most physics steps one rendered frame may run (1/15 s of game time).
	 * On a slow device the game slows down instead of stalling in a spiral of death.
	 * Dropping time never changes *where* the ball goes, only how fast it is shown,
	 * so the ghost path still matches.
	 */
	public static inline var MAX_STEPS_PER_FRAME = 16;
}

/**
 * Turns variable frame times into a whole number of fixed steps, carrying the
 * remainder between frames and capping steps per frame.
 */
class FixedStep
{
	public var acc:Float = 0;
	public var maxSteps:Int;

	public function new(maxSteps:Int = Engine.MAX_STEPS_PER_FRAME)
	{
		this.maxSteps = maxSteps;
	}

	/** How many fixed steps to run for a frame of `elapsed` seconds. */
	public function advance(elapsed:Float):Int
	{
		if (elapsed > 0)
			acc += elapsed;
		var n = Math.floor(acc / Engine.DT + 1e-9);
		if (n > maxSteps)
		{
			n = maxSteps;
			acc = 0; // drop the backlog rather than trying to catch up
		}
		else
			acc -= n * Engine.DT;
		if (acc < 0)
			acc = 0;
		return n;
	}

	public function reset():Void
	{
		acc = 0;
	}
}
