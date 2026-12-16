package utils;

/** Tuning knobs for a game of Ricochet. Distances are in screen pixels. */
class Rules
{
	/** Points needed to win. */
	public static inline var TARGET = 200;

	public static inline var ROUNDS = 5;
	public static inline var SHOTS_PER_ROUND = 2;
	public static inline var MIN_WORD_LENGTH = 3;

	public static inline var PEG_COUNT = 34;
	public static inline var PEG_RADIUS = 10.0;
	public static inline var PEG_SPACING = 58.0;

	/** Vowels are this many times more likely on pegs than their letter weight says. */
	public static inline var VOWEL_BOOST = 1.5;

	public static inline var BALL_RADIUS = 8.0;
	public static inline var SHOT_SPEED = 504.0;
	public static inline var GRAVITY = 810.0;
	public static inline var BOUNCINESS = 0.66;

	/**
	 * Physics steps per frame while the ball flies: 2 plays shots at double speed. Whole
	 * steps of the frame's size keep every bounce, and the aim guide, exactly the same.
	 */
	public static inline var PHYSICS_STEPS_PER_FRAME = 2;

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
