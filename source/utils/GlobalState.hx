package utils;

import csHxUtils.entities.CsEmitter;
import flixel.FlxBasic;
import openfl.utils.Assets;
import words.WordList;

class GlobalState extends FlxBasic
{
	public var isUsingController:Bool = false;
	public var controllerId:Int = 0;
	public var emitter:CsEmitter;

	public var words:WordList;
	public var letters:Letters;

	/** The run being played, or null between runs. */
	public var run:Run;

	public function new()
	{
		super();
		emitter = new CsEmitter();
		words = WordList.load();
		letters = new Letters(Assets.getText("assets/data/letters.json"));
	}

	/** Starts a new run. Letters score with its level-ups until `endRun`. */
	public function startRun()
	{
		run = new Run();
		letters.bonus = run.letterBonus;
		letters.lengthLevels = run.lengthLevels;
	}

	/** Ends the run, if there is one: letters go back to their plain points and multipliers. */
	public function endRun()
	{
		run = null;
		letters.bonus = [];
		letters.lengthLevels = [];
	}

	public function createEmitter()
	{
		emitter = new CsEmitter();
	}
}
