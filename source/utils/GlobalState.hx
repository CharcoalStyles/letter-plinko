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

	/** What has happened in this run, for exporting playtest data. Null between runs. */
	public var log:RunLog;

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
		log = new RunLog(platform());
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
		log = null;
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
		if (log != null)
			save.data.log = log.save();
		save.flush();
	}

	/** The run's log, started fresh if there isn't one. */
	public function runLog():RunLog
	{
		if (log == null)
			log = new RunLog(platform());
		return log;
	}

	/** Saves the run log alone (after a round), so a board quit part-way through stays in it. */
	public function saveLog()
	{
		if (log == null)
			return;
		runSave().data.log = log.save();
		save.flush();
	}

	/** The log of the last run that ended, or null. */
	public function lastLog():Null<RunLog>
	{
		var s:String = runSave().data.lastLog;
		return s == null ? null : RunLog.load(s);
	}

	static function platform():String
	{
		#if html5
		return FlxG.onMobile ? "html5-mobile" : "html5";
		#elseif android
		return "android";
		#elseif ios
		return "ios";
		#elseif desktop
		return "desktop";
		#else
		return "other";
		#end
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
		var ls:String = save.data.log;
		log = ls == null ? null : RunLog.load(ls);
		if (log == null)
			log = new RunLog(platform());
		log.resume();
		return true;
	}

	/** Deletes the saved run (when a run ends). Its log is kept as the last run's. */
	public function deleteSave()
	{
		var s = runSave();
		if (log != null)
			s.data.lastLog = log.save();
		else if (s.data.log != null)
			s.data.lastLog = s.data.log;
		s.data.log = null;
		s.data.run = null;
		save.flush();
	}

	public function createEmitter()
	{
		emitter = new CsEmitter();
	}
}
