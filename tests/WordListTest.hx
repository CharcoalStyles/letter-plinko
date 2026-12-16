import words.WordList;

/** Run from the repo root: haxe tests/test.hxml **/
class WordListTest
{
	static function main()
	{
		var t0 = haxe.Timer.stamp();
		var dict = WordList.fromText(sys.io.File.getContent("assets/data/words.txt"));
		var ms = Math.round((haxe.Timer.stamp() - t0) * 1000);
		var fails = 0;
		function check(cond:Bool, msg:String)
			if (!cond)
			{
				fails++;
				Sys.println("FAIL " + msg);
			}

		for (w in ["cat", "letter", "words", "colour", "color", "aardvark", "zebra", "jazz", "quiz", "bloke", "courgette", "email"])
			check(dict.has(w), 'expected "$w" in dictionary');
		for (w in ["at", "a", "ajog", "plinko", "nigger", "fuck", "slut", "aaron", "isn't"])
			check(!dict.has(w), 'expected "$w" not in dictionary');
		check(dict.has("LETTER"), "lookup should ignore case");

		var prev = "";
		for (w in dict.words)
		{
			if (w <= prev || w.length < 3 || !~/^[a-z]+$/.match(w))
			{
				check(false, 'bad entry "$w" after "$prev"');
				break;
			}
			prev = w;
		}
		var bad = false;
		try
			WordList.fromText("#letter-plinko-words 1 2\n0cat\n")
		catch (e:Dynamic)
			bad = true;
		check(bad, "count mismatch should throw");

		Sys.println('${dict.count} words, decoded in ${ms}ms, ${fails} failures');
		Sys.exit(fails == 0 ? 0 : 1);
	}
}
