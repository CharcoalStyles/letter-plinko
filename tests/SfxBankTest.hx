import sfxr.SfxBank;
import sfxr.Sfxr.Synth;

class SfxBankTest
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

		var seed = 7;
		function next()
		{
			seed = (seed * 16807) % 2147483647;
			return seed / 2147483647;
		}
		var synth = new Synth();
		for (name in SfxBank.NAMES)
			for (v in 0...SfxBank.VARIANTS)
			{
				var pcm = SfxBank.render(synth, SfxBank.layers(name, v, next));
				var seconds = pcm.length / 2 / 44100;
				check(seconds > 0.01 && seconds < 2, '$name take $v is a sensible length ($seconds s)');
				var peak = 0;
				for (i in 0...(pcm.length >> 1))
				{
					var s = pcm.getUInt16(i * 2);
					peak = Std.int(Math.max(peak, Math.abs(s >= 0x8000 ? s - 0x10000 : s)));
				}
				check(peak > 3000, '$name take $v is audible (peak $peak)');
				check(peak <= 32767 * 0.81, '$name take $v does not clip (peak $peak)');
			}
		Sys.println('SfxBank: $fails failures');
		return fails;
	}
}
