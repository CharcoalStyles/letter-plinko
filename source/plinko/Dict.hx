package plinko;

/**
 * Word list lookup. The prototype used a Scrabble list, which is not licensed for
 * shipping; load an open list (ENABLE, SCOWL-derived, etc.) here. See docs/seed.md.
 */
class Dict
{
	public var list(default, null):Array<String>;

	var set:Map<String, Bool> = new Map();

	public function new(list:Array<String>)
	{
		this.list = list;
		for (w in list)
			set.set(w, true);
	}

	public inline function has(w:String):Bool
	{
		return set.exists(w);
	}

	/** Parse a newline- or JSON-array-separated word list. */
	public static function parse(text:String):Dict
	{
		var t = StringTools.trim(text);
		if (StringTools.startsWith(t, "["))
			return new Dict((haxe.Json.parse(t) : Array<String>));
		var out = [];
		for (line in t.split("\n"))
		{
			var w = StringTools.trim(line).toLowerCase();
			if (w.length > 0)
				out.push(w);
		}
		return new Dict(out);
	}
}
