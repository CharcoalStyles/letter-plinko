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

	public static var bestWord(get, never):Null<String>;

	static function get_bestWord():Null<String>
		return data().bestWord;

	public static var bestWordScore(get, never):Int;

	static function get_bestWordScore():Int
		return data().bestWordScore ?? 0;

	public static var seenHowToPlay(get, never):Bool;

	static function get_seenHowToPlay():Bool
		return data().seenHowToPlay == true;

	/** Furthest board reached in a run, counting from 1 across acts (see `Run.boardNumber`). */
	public static var bestBoard(get, never):Int;

	static function get_bestBoard():Int
		return data().bestBoard ?? 0;

	/** Best total score of a run that got to `bestBoard`. */
	public static var bestRunScore(get, never):Int;

	static function get_bestRunScore():Int
		return data().bestRunScore ?? 0;

	/**
	 * Records a run that has ended or been won: the board it got to and its total score. True if
	 * it is a new best (further, or as far with a higher score).
	 */
	public static function recordRun(board:Int, score:Int):Bool
	{
		if (board < bestBoard || (board == bestBoard && score <= bestRunScore))
			return false;
		data().bestBoard = board;
		data().bestRunScore = score;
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
		if (bestBoard > 0)
		{
			var act = Std.int((bestBoard - 1) / Run.BOARDS) + 1;
			var board = (bestBoard - 1) % Run.BOARDS + 1;
			parts.push('Best run: act $act board $board ($bestRunScore)');
		}
		if (bestWord != null)
			parts.push('Best word ${bestWord.toUpperCase()} ($bestWordScore)');
		return parts.join("   ");
	}
}
