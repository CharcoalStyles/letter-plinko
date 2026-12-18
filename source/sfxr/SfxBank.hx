package sfxr;

import haxe.io.Bytes;
import sfxr.Sfxr.Parameters;
import sfxr.Sfxr.Synth;

/** One sfxr sound in a mix, starting `at` seconds in. */
typedef Layer =
{
	at:Float,
	params:Parameters
}

/**
	The sfxr settings for the game's named sound effects (everything but the peg notes, which are in `PegTone`).
	Plain Haxe (no Flixel) so the unit tests can check it.

	Each sound is one or more layers mixed together. Variant 0 is the plain take; the others nudge the tone,
	and for the non-musical sounds the pitch a touch too, so repeats don't sound identical.
**/
class SfxBank
{
	/** How many slightly different takes of each sound to make. */
	public static inline var VARIANTS = 6;

	/** Every named sound. The first ones are made first, so the menu's button sound is ready soonest. */
	public static final NAMES = ["button", "tap", "untap", "word", "invalid", "shuffle", "fire", "round"];

	/** The layers of take `v` of sound `name`. `rand` gives a number from 0 to 1. */
	public static function layers(name:String, v:Int, rand:Void->Float):Array<Layer>
	{
		// For non-musical sounds: nudge the tone, and the pitch by up to `pitch` (in sfxr's 0 to 1 units).
		function jitter(p:Parameters, pitch:Float):Parameters
		{
			if (v == 0)
				return p;
			PegTone.nudgeTone(p, rand);
			p.start_frequency = Math.max(0, p.start_frequency + (rand() * 2 - 1) * pitch);
			return p;
		}
		// For the jingles: the peg tone, so they match the pegs, with only the tone nudged so they stay in tune.
		function note(at:Float, n:Int, decay:Float):Layer
		{
			var p = PegTone.tone(PegTone.noteHz(n));
			p.decay_time = decay;
			return {at: at, params: v == 0 ? p : PegTone.nudgeTone(p, rand)};
		}
		var hz = PegTone.frequencyParam;

		return switch (name)
		{
			// A soft, short sine tick for menu buttons.
			case "button":
				[
					{
						at: 0,
						params: jitter({
							wave_type: 2,
							master_volume: 0.55,
							sustain_time: 0.02,
							decay_time: 0.11,
							sustain_punch: 0.2,
							hp_filter_cutoff: 0.05,
							start_frequency: hz(660),
						}, 0.004)
					}
				];

			// Picking a letter: a bright square blip, high (E6).
			case "tap":
				[
					{
						at: 0,
						params: jitter({
							wave_type: 0,
							square_duty: 0.5,
							master_volume: 0.92,
							sustain_time: 0.02,
							decay_time: 0.12,
							sustain_punch: 0.3,
							lp_filter_cutoff: 0.85,
							hp_filter_cutoff: 0.1,
							start_frequency: hz(1318.5),
						}, 0.004)
					}
				];

			// Putting a letter back: the same blip lower (A5), sagging a little.
			case "untap":
				[
					{
						at: 0,
						params: jitter({
							wave_type: 0,
							square_duty: 0.5,
							master_volume: 0.88,
							sustain_time: 0.02,
							decay_time: 0.12,
							sustain_punch: 0.3,
							slide: -0.12,
							lp_filter_cutoff: 0.85,
							hp_filter_cutoff: 0.1,
							start_frequency: hz(880),
						}, 0.004)
					}
				];

			// Firing: a falling sine thump with a puff of noise.
			case "fire":
				[
					{
						at: 0,
						params: jitter({
							wave_type: 2,
							master_volume: 0.9,
							sustain_time: 0.05,
							sustain_punch: 0.5,
							decay_time: 0.35,
							slide: -0.2,
							start_frequency: hz(180),
						}, 0.01)
					},
					{
						at: 0,
						params: jitter({
							wave_type: 3,
							master_volume: 0.35,
							sustain_time: 0.01,
							decay_time: 0.12,
							hp_filter_cutoff: 0.2,
							start_frequency: 0.6,
						}, 0.05)
					}
				];

			// Not a word: a low buzz that beats against a sine a little below it.
			case "invalid":
				[
					{
						at: 0,
						params: jitter({
							wave_type: 0,
							master_volume: 0.55,
							sustain_time: 0.1,
							decay_time: 0.3,
							slide: -0.05,
							lp_filter_cutoff: 0.5,
							start_frequency: hz(110),
						}, 0.003)
					},
					{
						at: 0,
						params: jitter({
							wave_type: 2,
							master_volume: 0.6,
							sustain_time: 0.1,
							decay_time: 0.3,
							start_frequency: hz(104),
						}, 0.003)
					}
				];

			// Shuffling the rack: six quick noise clicks.
			case "shuffle":
				[
					for (k in 0...6)
						{
							at: k * 0.035,
							params: jitter({
								wave_type: 3,
								master_volume: 0.7,
								sustain_time: 0.01,
								decay_time: 0.09,
								hp_filter_cutoff: 0.3,
								start_frequency: 0.55,
							}, 0.06)
						}
				];

			// A word scores: E5 G5 C6, rising.
			case "word":
				[note(0, 7, 0.3), note(0.07, 8, 0.3), note(0.14, 10, 0.4)];

			// The round ends: C5 E5 G5, then C6 and E6 together, ringing out.
			case "round":
				[
					note(0, 5, 0.3),
					note(0.11, 7, 0.3),
					note(0.22, 8, 0.3),
					note(0.33, 10, 0.5),
					note(0.33, 12, 0.5)
				];

			default:
				throw 'No sound called $name';
		}
	}

	/** Synthesizes the layers and mixes them into one 16-bit mono sound, scaled down if it peaks over 80%. */
	public static function render(synth:Synth, layers:Array<Layer>):Bytes
	{
		var mix:Array<Float> = [];
		for (layer in layers)
		{
			var pcm = synth.generate(layer.params);
			var start = Std.int(layer.at * 44100);
			for (i in 0...(pcm.length >> 1))
			{
				var s = pcm.getUInt16(i * 2);
				var x = (s >= 0x8000 ? s - 0x10000 : s) / 32767;
				while (mix.length <= start + i)
					mix.push(0);
				mix[start + i] += x;
			}
		}
		var peak = 0.0;
		for (x in mix)
			peak = Math.max(peak, Math.abs(x));
		var gain = peak > 0.8 ? 0.8 / peak : 1.0;
		var out = Bytes.alloc(mix.length * 2);
		for (i in 0...mix.length)
			out.setUInt16(i * 2, Std.int(mix[i] * gain * 32767) & 0xFFFF);
		return out;
	}
}
