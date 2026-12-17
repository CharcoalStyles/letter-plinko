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

	/** Furthest stage reached in a run. */
	public static var bestStage(get, never):Int;

	static function get_bestStage():Int
		return data().bestStage == null ? 0 : data().bestStage;

	/**
	 * Records a finished run: the stage it ended on and its total score. True if it is a new
	 * best (further, or as far with a higher score).
	 */
	public static function recordRun(stage:Int, score:Int):Bool
	{
		if (stage < bestStage || (stage == bestStage && score <= bestScore))
			return false;
		data().bestStage = stage;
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
		if (bestStage > 0)
			parts.push('Best run: stage $bestStage ($bestScore)');
		if (bestWord != null)
			parts.push('Best word ${bestWord.toUpperCase()} ($bestWordScore)');
		return parts.join("   ");
	}
}
