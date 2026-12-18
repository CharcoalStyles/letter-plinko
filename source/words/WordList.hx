package words;

import haxe.ds.StringMap;

/**
	The game dictionary: about 250k English words (US, UK and AU spellings, SCOWL level 80),
	3+ letters, lowercase a-z, slurs and crude words removed.

	Built from SCOWL by `tools/dict/build.py`; see `docs/dictionary.md` for the source,
	licence and filtering rules. The asset is front-coded to halve its size:
	a header line `#letter-plinko-words 1 <count>`, then one line per sorted word made of
	one digit (letters shared with the previous word, 0-9) followed by the rest of the word.

	Usage:
	```haxe
	var dict = WordList.load(); // reads assets/data/words.txt via openfl.Assets
	dict.has("plinko");         // false
	dict.has("letter");         // true
	```
**/
class WordList
{
	public static inline var ASSET_PATH = "assets/data/words.txt";
	static inline var HEADER = "#letter-plinko-words 1 ";

	/** Every word, sorted. Handy for bots and hint search; use `has` for lookups. **/
	public var words(default, null):Array<String>;

	var set:StringMap<Bool>;

	public var count(get, never):Int;

	function get_count()
		return words.length;

	public function new(words:Array<String>)
	{
		this.words = words;
		set = new StringMap();
		for (w in words)
			set.set(w, true);
	}

	/** Case-insensitive membership test. **/
	public inline function has(word:String):Bool
		return set.exists(word.toLowerCase());

	#if openfl
	/** Loads and decodes the bundled asset. Takes tens of milliseconds; do it once at boot. **/
	public static function load(path:String = ASSET_PATH):WordList
		return fromText(openfl.utils.Assets.getText(path));
	#end

	/** Decodes the front-coded text format described above. **/
	public static function fromText(text:String):WordList
		return new WordList(decode(text));

	public static function decode(text:String):Array<String>
	{
		// Walk the lines by hand: split() on the whole 1 MB file overflows the stack on some
		// targets (Haxe's eval, which the unit tests run on).
		var nl = text.indexOf("\n");
		var head = StringTools.trim(nl < 0 ? text : text.substr(0, nl));
		if (!StringTools.startsWith(head, HEADER))
			throw 'words.txt: unknown header "$head"';
		var expected = Std.parseInt(head.substr(HEADER.length));
		var out = new Array<String>();
		var prev = "";
		var pos = nl < 0 ? text.length : nl + 1;
		while (pos < text.length)
		{
			var end = text.indexOf("\n", pos);
			if (end < 0)
				end = text.length;
			var line = text.substring(pos, end);
			pos = end + 1;
			if (line.length > 0 && StringTools.fastCodeAt(line, line.length - 1) == "\r".code)
				line = line.substr(0, line.length - 1);
			if (line.length == 0)
				continue;
			var shared = StringTools.fastCodeAt(line, 0) - "0".code;
			prev = prev.substr(0, shared) + line.substr(1);
			out.push(prev);
		}
		if (expected != out.length)
			throw 'words.txt: header says $expected words, decoded ${out.length}';
		return out;
	}
}
