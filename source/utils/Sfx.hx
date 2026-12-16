package utils;

import flixel.FlxG;

/** Plays the sound effects in `assets/sounds` (made by `tools/sfx/make_sfx.py`). */
class Sfx
{
	/** How many rising peg notes there are (`peg0.wav` to `peg11.wav`). */
	static inline var PEG_NOTES = 12;

	public static function play(name:String, volume = 1.0)
	{
		FlxG.sound.play('assets/sounds/$name.wav', volume);
	}

	/** The `n`th peg hit of a shot plays a higher note than the one before. */
	public static function peg(n:Int)
	{
		play('peg${n < PEG_NOTES ? n : PEG_NOTES - 1}', 0.7);
	}
}
