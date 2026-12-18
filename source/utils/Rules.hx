package utils;

/** Tuning knobs for a game of Ricochet. Distances are in screen pixels. */
class Rules
{
	/** Rounds per stage and shots per round at the start of a run (the shop can add more). */
	public static inline var ROUNDS = 3;

	public static inline var SHOTS_PER_ROUND = 3;
	public static inline var MIN_WORD_LENGTH = 3;

	public static inline var PEG_RADIUS = 10.0;
	public static inline var PEG_SPACING = 48.0;

	/** Vowels are this many times more likely on pegs than their letter weight says. */
	public static inline var VOWEL_BOOST = 1.1;

	public static inline var BALL_RADIUS = 6.0;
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
	public static inline var TIME_SCALE = 1.8;

	public static inline function shotSpeed():Float
		return SHOT_SPEED * TIME_SCALE;

	public static inline function gravity():Float
		return GRAVITY * TIME_SCALE * TIME_SCALE;

	/** Peg hits the aim guide shows before it stops. */
	public static inline var PREVIEW_BOUNCES = 2;

	/** Seconds the aim has to stay still before the aim guide's dots start flowing. */
	public static inline var GUIDE_DELAY = 0.3;

	/** The dots' top flow speed, as a fraction of the real shot's speed. */
	public static inline var GUIDE_SPEED = 0.33;

	/** Seconds the dots take to ease up to full flow speed. */
	public static inline var GUIDE_RAMP = 1.0;

	/**
	 * Swipe sensitivity: radians the cannon turns per pixel swiped across the board. Bigger
	 * turns faster. At 0.003 a swipe across the whole board (504 px) turns about 1.5 radians,
	 * a bit over half the full range (`MAX_AIM` each side).
	 */
	public static inline var SWIPE_AIM = 0.003;

	/** A touch that moves less than this many pixels is a tap (shows a peg's info), not a swipe. */
	public static inline var TAP_SLOP = 12.0;

	/** Radians per tap of a nudge button. */
	public static inline var NUDGE = 0.0002;

	/** Hold a nudge button this long before it starts repeating, then repeat this often. */
	public static inline var NUDGE_DELAY = 0.35;

	public static inline var NUDGE_REPEAT = 0.05;

	/** Furthest the cannon turns either side of straight down, in radians. */
	public static inline var MAX_AIM = 1.4;
}
