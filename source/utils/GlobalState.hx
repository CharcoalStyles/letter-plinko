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

	public function createEmitter()
	{
		emitter = new CsEmitter();
	}
}
