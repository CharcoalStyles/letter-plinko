package entities;

import flixel.ui.FlxButton;
import flixel.util.FlxColor;
import utils.Colors;
import utils.Fonts;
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
		makeGraphic(Std.int(width), Std.int(height), Colors.BUTTON);
		label.setFormat(Fonts.UI, Fonts.size(textSize), FlxColor.WHITE, CENTER);
		centerLabel();
	}

	/**
	 * A row of four equal buttons across `width`, as used under the board. Each entry is a
	 * label, its click handler (null for none) and its text size.
	 */
	public static function row(x:Float, y:Float, width:Float, buttons:Array<{text:String, ?onClick:Void->Void, ?size:Int}>):Array<BigButton>
	{
		var gap = 12.0, h = 64.0;
		var w = (width - gap * (buttons.length - 1)) / buttons.length;
		return [
			for (i in 0...buttons.length)
				new BigButton(x + i * (w + gap), y, w, h, buttons[i].text, buttons[i].onClick, buttons[i].size == null ? 22 : buttons[i].size)
		];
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
