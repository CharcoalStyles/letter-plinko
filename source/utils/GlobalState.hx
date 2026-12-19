package utils;

import csHxUtils.entities.CsEmitter;
import flixel.FlxBasic;
import flixel.FlxG;
import flixel.util.FlxSave;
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

	var save:FlxSave;

	/** Starts a new run, and saves it. Letters score with its level-ups until `endRun`. */
	public function startRun()
	{
		useRun(new Run(() -> FlxG.random.float()));
		saveRun();
	}

	function useRun(r:Run)
	{
		run = r;
		letters.bonus = run.letterBonus;
		letters.lengthLevels = run.lengthLevels;
		letters.dead = "";
	}

	/** Puts the run down without deleting its save (going back to the menu). */
	public function endRun()
	{
		run = null;
		letters.bonus = [];
		letters.lengthLevels = [];
		letters.dead = "";
	}

	function runSave():FlxSave
	{
		if (save == null)
		{
			save = new FlxSave();
			save.bind("letter-plinko-run");
		}
		return save;
	}

	/** Saves the run, as it is between boards (a board in progress starts again on load). */
	public function saveRun()
	{
		if (run == null)
			return;
		runSave().data.run = run.save();
		save.flush();
	}

	/** True if there is a saved run to continue. */
	public function hasSave():Bool
		return runSave().data.run != null;

	/** Picks up the saved run. False if there isn't one or it can't be read. */
	public function loadRun():Bool
	{
		var s:String = runSave().data.run;
		var r = s == null ? null : Run.load(s);
		if (r == null)
		{
			deleteSave();
			return false;
		}
		useRun(r);
		return true;
	}

	/** Deletes the saved run (when a run ends). */
	public function deleteSave()
	{
		runSave().data.run = null;
		save.flush();
	}

	public function createEmitter()
	{
		emitter = new CsEmitter();
	}
}
