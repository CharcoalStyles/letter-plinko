package utils;

import flixel.util.FlxSave;

/** Personal bests and first-launch flags, kept between sessions with an `FlxSave`. */
class Bests
{
	static var save:FlxSave;

	static function data():Dynamic
	{
		if (save == null)
		{
			save = new FlxSave();
			save.bind("letter-plinko-bests");
		}
		return save.data;
	}

	public static var bestScore(get, never):Int;

	static function get_bestScore():Int
		return data().bestScore == null ? 0 : data().bestScore;

	public static var bestWord(get, never):Null<String>;

	static function get_bestWord():Null<String>
		return data().bestWord;

	public static var bestWordScore(get, never):Int;

	static function get_bestWordScore():Int
		return data().bestWordScore == null ? 0 : data().bestWordScore;

	public static var seenHowToPlay(get, never):Bool;

	static function get_seenHowToPlay():Bool
		return data().seenHowToPlay == true;

	/** Records a finished game's score. True if it is a new best. */
	public static function recordScore(score:Int):Bool
	{
		if (score <= bestScore)
			return false;
		data().bestScore = score;
		save.flush();
		return true;
	}

	/** Records a played word. True if it is a new best word. */
	public static function recordWord(word:String, score:Int):Bool
	{
		if (score <= bestWordScore)
			return false;
		data().bestWord = word;
		data().bestWordScore = score;
		save.flush();
		return true;
	}

	public static function markHowToPlaySeen()
	{
		data().seenHowToPlay = true;
		save.flush();
	}

	/** One line for the main menu, or "" before the first game. */
	public static function summary():String
	{
		var parts = [];
		if (bestScore > 0)
			parts.push('Best score $bestScore');
		if (bestWord != null)
			parts.push('Best word ${bestWord.toUpperCase()} ($bestWordScore)');
		return parts.join("   ");
	}
}
