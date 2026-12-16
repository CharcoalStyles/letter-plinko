package plinko;

/**
 * mulberry32 seeded RNG, bit-for-bit identical to the JS prototype
 * (`tools/plinko/engine.js`). Pure 32-bit integer maths, so it gives the same
 * sequence on every target (JS, C++/Android, interp).
 */
class Rng
{
	var a:Int;

	public function new(seed:Int)
	{
		a = seed | 0;
	}

	/** Next value in [0, 1). */
	public function next():Float
	{
		a = (a + 0x6D2B79F5) | 0;
		var t = imul(a ^ (a >>> 15), 1 | a);
		t = ((t + imul(t ^ (t >>> 7), 61 | t)) | 0) ^ t;
		var u:Float = (t ^ (t >>> 14));
		if (u < 0)
			u += 4294967296.0;
		return u / 4294967296.0;
	}

	/** Integer in [0, n). */
	public inline function int(n:Int):Int
	{
		return Math.floor(next() * n);
	}

	/** 32-bit integer multiply with wraparound, same as JS `Math.imul`. */
	public static inline function imul(a:Int, b:Int):Int
	{
		#if js
		return js.Syntax.code("Math.imul({0}, {1})", a, b);
		#else
		// Done in Float (exact below 2^53) so no target ever sees signed Int overflow.
		var ah:Float = (a >>> 16) & 0xffff, al:Float = a & 0xffff;
		var bh:Float = (b >>> 16) & 0xffff, bl:Float = b & 0xffff;
		var mid = (ah * bl + al * bh) % 65536.0;
		var r = (al * bl + mid * 65536.0) % 4294967296.0;
		if (r >= 2147483648.0)
			r -= 4294967296.0;
		return Std.int(r);
		#end
	}
}
