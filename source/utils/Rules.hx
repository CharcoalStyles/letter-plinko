package utils;

/** Tuning knobs for a game of Ricochet. Distances are in screen pixels. */
class Rules
{
	/** Points needed to win. */
	public static inline var TARGET = 200;

	public static inline var ROUNDS = 5;
	public static inline var SHOTS_PER_ROUND = 2;
	public static inline var MIN_WORD_LENGTH = 3;

	public static inline var PEG_COUNT = 48;
	public static inline var PEG_RADIUS = 10.0;
	public static inline var PEG_SPACING = 48.0;

	/** Vowels are this many times more likely on pegs than their letter weight says. */
	public static inline var VOWEL_BOOST = 1.1;

	public static inline var BALL_RADIUS = 7.0;
	public static inline var SHOT_SPEED = 600.0;
	public static inline var GRAVITY = 800.0;
	public static inline var BOUNCINESS = 0.7;

	public static var SCORE_RAMP = [0, 0, 0, 1, 1.2, 1.6, 2.5, 3.5, 5];

	/**
	 * How fast shots play: 2.0 is double speed. Any float works. The shot is launched at
	 * `SHOT_SPEED * TIME_SCALE` under `GRAVITY * TIME_SCALE²`, which flies the same curve
	 * `TIME_SCALE` times faster, so the aim guide still matches. Tune GRAVITY, SHOT_SPEED and
	 * BOUNCINESS for the shape of a shot and this for its speed.
	 */
	public static inline var TIME_SCALE = 2.0;

	public static inline function shotSpeed():Float
		return SHOT_SPEED * TIME_SCALE;

	public static inline function gravity():Float
		return GRAVITY * TIME_SCALE * TIME_SCALE;

	/** Peg hits the aim guide shows before it stops. */
	public static inline var PREVIEW_BOUNCES = 2;

	/** Radians per tap of a nudge button. */
	public static inline var NUDGE = 0.0005;

	/** Hold a nudge button this long before it starts repeating, then repeat this often. */
	public static inline var NUDGE_DELAY = 0.35;

	public static inline var NUDGE_REPEAT = 0.05;

	/** Furthest the cannon turns either side of straight down, in radians. */
	public static inline var MAX_AIM = 1.4;
}
