import sfxr.PegTone;
import sfxr.Sfxr.Synth;

class PegToneTest
{
	public static function run():Int
	{
		var fails = 0;
		function check(cond:Bool, msg:String)
			if (!cond)
			{
				fails++;
				Sys.println("FAIL " + msg);
			}

		check(Math.abs(PegTone.noteHz(0) - 261.63) < 0.01, "note 0 is C4");
		check(Math.abs(PegTone.noteHz(5) - 2 * PegTone.noteHz(0)) < 0.01, "note 5 is an octave up");
		check(Math.abs(PegTone.noteHz(PegTone.NOTES - 1) - 8 * PegTone.noteHz(0)) < 0.01, "the top note is C7, three octaves up");

		// sfxr rounds the period, so allow 10 cents of error on every note
		for (n in 0...PegTone.NOTES)
		{
			var hz = PegTone.noteHz(n);
			var played = PegTone.playedHz(PegTone.frequencyParam(hz));
			var cents = Math.abs(1200 * Math.log(played / hz) / Math.log(2));
			check(cents < 10, 'note $n plays in tune ($hz Hz, got $played, $cents cents off)');
		}

		var seed = 1;
		function next()
		{
			seed = (seed * 16807) % 2147483647;
			return seed / 2147483647;
		}
		var synth = new Synth();
		for (v in 0...PegTone.VARIANTS)
		{
			var p = PegTone.variant(3, v, next);
			check(p.start_frequency == PegTone.base(3).start_frequency, 'variant $v keeps the pitch');
			var pcm = synth.generate(p);
			var seconds = pcm.length / 2 / 44100;
			check(seconds > 0.01 && seconds < 0.6, 'variant $v is a short blip ($seconds s)');
		}
		Sys.println('PegTone: $fails failures');
		return fails;
	}
}
