package entities;

import flixel.ui.FlxButton;
import flixel.util.FlxColor;
import utils.Sfx;

/** A flat, finger-sized FlxButton that clicks when pressed. */
class BigButton extends FlxButton
{
	public function new(x:Float, y:Float, width:Float, height:Float, text:String, ?onClick:Void->Void, textSize = 22)
	{
		super(x, y, text, onClick == null ? null : () ->
		{
			Sfx.play("button");
			onClick();
		});
		makeGraphic(Std.int(width), Std.int(height), 0xff3a4252);
		label.setFormat(null, textSize, FlxColor.WHITE, CENTER);
		centerLabel();
	}

	/** Call after changing the label text if its line count changed. */
	public function centerLabel()
	{
		for (i in 0...labelOffsets.length)
			labelOffsets[i].set(0, (height - label.height) / 2 + (i == PRESSED.toInt() ? 2 : 0));
	}

	public var enabled(get, set):Bool;

	function get_enabled()
		return status != DISABLED;

	function set_enabled(on:Bool)
	{
		if (on != enabled)
			status = on ? NORMAL : DISABLED;
		alpha = on ? 1 : 0.4;
		return on;
	}
}
