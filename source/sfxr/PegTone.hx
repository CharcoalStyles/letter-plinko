package sfxr;

import sfxr.Sfxr.Parameters;

/**
	The sfxr settings for the rising peg notes. Plain Haxe (no Flixel) so the unit tests can check it.

	Notes climb C major pentatonic (C D E G A) from C4, so 16 notes span exactly three octaves, C4 to C7.
	Each note gets a few variants: the pitch stays fixed and only the tone is nudged, so repeats don't sound identical.
**/
class PegTone
{
	/** How many rising notes there are. */
	public static inline var NOTES = 16;

	/** How many slightly different takes of each note to make. */
	public static inline var VARIANTS = 6;

	static final SCALE = [0, 2, 4, 7, 9];
	static inline var C4 = 261.6256;

	/** sfxr runs its oscillator 8 times per output sample. */
	static inline var OSC_RATE = 44100 * 8;

	/** Frequency in Hz of note `n` (0 is C4). */
	public static function noteHz(n:Int):Float
	{
		var semis = SCALE[n % SCALE.length] + 12 * Std.int(n / SCALE.length);
		return C4 * Math.pow(2, semis / 12);
	}

	/** The sfxr `start_frequency` (0 to 1) that plays `hz`. */
	public static function frequencyParam(hz:Float):Float
	{
		return Math.sqrt(100 / (OSC_RATE / hz) - 0.001);
	}

	/** The frequency sfxr actually plays for `start_frequency` `p` (it rounds the period to whole oscillator steps). */
	public static function playedHz(p:Float):Float
	{
		return OSC_RATE / Std.int(100 / (p * p + 0.001));
	}

	/**
		The base tone: a soft saw pluck with a little punch, low-passed so the high notes don't get shrill.
		Tweak here to change how every peg sounds.
	**/
	public static function base(n:Int):Parameters
	{
		return tone(noteHz(n));
	}

	/** The peg tone at any pitch. The word and round jingles use it too, so they match the pegs. */
	public static function tone(hz:Float):Parameters
	{
		return {
			wave_type: 1,
			square_duty: 0.75,
			master_volume: 0.7,
			attack_time: 0.01,
			sustain_time: 0.1,
			sustain_punch: 0.35,
			decay_time: 0.2,
			lp_filter_cutoff: 0.8,
			hp_filter_cutoff: 0.05,
			start_frequency: frequencyParam(hz),
		};
	}

	/** A variant of note `n`. `rand` gives a number from 0 to 1. Variant 0 is the base tone. */
	public static function variant(n:Int, v:Int, rand:Void->Float):Parameters
	{
		return v == 0 ? base(n) : nudgeTone(base(n), rand);
	}

	/** Nudges the tone of `p` (not its pitch) a little. */
	public static function nudgeTone(p:Parameters, rand:Void->Float):Parameters
	{
		inline function nudge(x:Float, by:Float)
			return Math.min(1, Math.max(0, x + (rand() * 2 - 1) * by));
		p.square_duty = nudge(p.square_duty, 0.1);
		p.sustain_time = nudge(p.sustain_time, 0.07);
		p.sustain_punch = nudge(p.sustain_punch, 0.15);
		p.decay_time = nudge(p.decay_time, 0.08);
		p.lp_filter_cutoff = nudge(p.lp_filter_cutoff, 0.05);
		return p;
	}
}
