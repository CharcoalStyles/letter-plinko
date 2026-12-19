/** Plain-Haxe unit tests (no Flixel). Run from the repo root: haxe tests/test.hxml **/
class TestMain
{
	static function main()
	{
		var fails = WordListTest.run() + LettersTest.run() + RunTest.run() + SpecialsTest.run() + PegToneTest.run() + SfxBankTest.run() + RunLogTest.run();
		Sys.exit(fails == 0 ? 0 : 1);
	}
}
