package utils;

import flixel.FlxG;
import openfl.media.Sound;
import sfxr.PegTone;
import sfxr.Sfxr.Synth;
import sfxr.SynthSound;

/**
	Plays the sound effects. Most are files in `assets/sounds` (made by `tools/sfx/make_sfx.py`).
	The rising peg notes are synthesized with sfxr when the game starts (see `sfxr/PegTone.hx`).
**/
class Sfx
{
	/** How many peg sounds to synthesize per frame while the game starts, so it doesn't stall. */
	static inline var MAKE_PER_FRAME = 2;

	/** `pegs[note]` holds the variants of that note that are ready so far. */
	static var pegs:Array<Array<Sound>> = [for (_ in 0...PegTone.NOTES) []];

	static var synth:Synth;
	static var next = 0;

	/** Starts synthesizing the peg notes, a few each frame. Call once, after the `FlxGame` exists. */
	public static function init()
	{
		if (synth != null)
			return;
		synth = new Synth();
		FlxG.signals.preUpdate.add(makeSome);
	}

	/** Makes the next few peg sounds: the plain take of every note first, so all notes are playable early, then the variants. */
	static function makeSome()
	{
		for (_ in 0...MAKE_PER_FRAME)
		{
			if (next >= PegTone.NOTES * PegTone.VARIANTS)
			{
				FlxG.signals.preUpdate.remove(makeSome);
				return;
			}
			var note = next % PegTone.NOTES;
			var params = PegTone.variant(note, Std.int(next / PegTone.NOTES), () -> FlxG.random.float());
			next++;
			SynthSound.make(synth.generate(params))
				.onComplete(sound -> pegs[note].push(sound))
				.onError(e -> FlxG.log.warn('Peg note $note failed: $e'));
		}
	}

	public static function play(name:String, volume = 1.0)
	{
		FlxG.sound.play('assets/sounds/$name.wav', volume);
	}

	/** The `n`th peg hit of a shot plays a higher note than the one before, up to the top note. */
	public static function peg(n:Int)
	{
		var takes = pegs[n < PegTone.NOTES ? n : PegTone.NOTES - 1];
		if (takes.length > 0)
			FlxG.sound.play(FlxG.random.getObject(takes), 0.7);
	}
}
