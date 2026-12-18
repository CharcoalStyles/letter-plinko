package utils;

import flixel.FlxG;
import openfl.media.Sound;
import sfxr.PegTone;
import sfxr.Sfxr.Synth;
import sfxr.SfxBank;
import sfxr.SynthSound;

/**
	Plays the sound effects. Every sound is synthesized with sfxr when the game starts, a few takes of each,
	and a random take plays each time. The settings are in `sfxr/SfxBank.hx` (named sounds) and `sfxr/PegTone.hx`
	(the rising peg notes).
**/
class Sfx
{
	/** How many sounds to synthesize per frame while the game starts, so it doesn't stall. */
	static inline var MAKE_PER_FRAME = 2;

	/** The takes of each sound that are ready so far. Peg notes are `peg0` to `peg15`. */
	static var takes:Map<String, Array<Sound>> = [];

	/** What's left to make, in order: the plain take of every sound first, so each is playable early, then the variants. */
	static var queue:Array<{name:String, make:Synth->haxe.io.Bytes}> = [];

	static var synth:Synth;

	/** Starts synthesizing every sound, a few each frame. Call once, after the `FlxGame` exists. */
	public static function init()
	{
		if (synth != null)
			return;
		synth = new Synth();
		var rand = () -> FlxG.random.float();
		var variants = Std.int(Math.max(SfxBank.VARIANTS, PegTone.VARIANTS));
		for (v in 0...variants)
		{
			if (v < SfxBank.VARIANTS)
				for (name in SfxBank.NAMES)
					queue.push({name: name, make: s -> SfxBank.render(s, SfxBank.layers(name, v, rand))});
			if (v < PegTone.VARIANTS)
				for (n in 0...PegTone.NOTES)
					queue.push({name: 'peg$n', make: s -> s.generate(PegTone.variant(n, v, rand))});
		}
		FlxG.signals.preUpdate.add(makeSome);
	}

	static function makeSome()
	{
		for (_ in 0...MAKE_PER_FRAME)
		{
			var job = queue.shift();
			if (job == null)
			{
				FlxG.signals.preUpdate.remove(makeSome);
				return;
			}
			SynthSound.make(job.make(synth)).onComplete(sound ->
			{
				if (!takes.exists(job.name))
					takes[job.name] = [];
				takes[job.name].push(sound);
			}).onError(e -> FlxG.log.warn('Sound ${job.name} failed: $e'));
		}
	}

	/** Plays a random take of `name`, if one is ready. */
	public static function play(name:String, volume = 1.0)
	{
		var ready = takes[name];
		if (ready != null && ready.length > 0)
			FlxG.sound.play(FlxG.random.getObject(ready), volume);
	}

	/** The `n`th peg hit of a shot plays a higher note than the one before, up to the top note. */
	public static function peg(n:Int)
	{
		play('peg${n < PegTone.NOTES ? n : PegTone.NOTES - 1}', 0.7);
	}
}
