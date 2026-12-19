package states.subStates;

import entities.BigButton;
import entities.Label;
import flixel.FlxG;
import flixel.FlxSubState;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import utils.Colors;
import utils.RunLog;
import utils.Version;

/**
 * The run log as JSON in a plain text box, to copy out for playtest notes. COPY puts it on the
 * clipboard; in a browser SAVE FILE downloads it as a .json file too. The box is an OpenFL
 * TextField on top of the game, so it can be selected and scrolled.
 */
class RunLogSubState extends FlxSubState
{
	static inline var MARGIN = 24.0;
	static inline var BOX_TOP = 110.0;
	static inline var BOX_BOTTOM = 190.0;

	var log:Null<RunLog>;
	var title:String;
	var json = "";
	var box:TextField;
	var status:Label;

	public function new(log:Null<RunLog>, title = "RUN LOG")
	{
		super(0xff101218);
		this.log = log;
		this.title = title;
	}

	override public function create()
	{
		super.create();
		add(new Label(MARGIN, 20, FlxG.width - MARGIN * 2, title, 26, Colors.GOOD, CENTER));
		add(status = new Label(MARGIN, 58, FlxG.width - MARGIN * 2, "", 14, Colors.DIM, CENTER));

		if (log == null)
			status.text = "Nothing logged yet.";
		else
		{
			json = log.export();
			var boards = log.data.boards.length;
			status.text = 'Version ${Version.label()}. $boards ${boards == 1 ? "board" : "boards"}, ${Math.round(json.length / 102.4) / 10} KB. Copy it and paste it into the project chat.';
		}

		box = new TextField();
		box.defaultTextFormat = new TextFormat("_typewriter", 12, 0xffd8dde8);
		box.background = true;
		box.backgroundColor = 0x1e222b;
		box.border = true;
		box.borderColor = 0x5a6478;
		box.multiline = true;
		box.wordWrap = true;
		box.selectable = true;
		// an input box lets a keyboard select all and copy; on a phone that would pop the keyboard up
		box.type = FlxG.onMobile ? TextFieldType.DYNAMIC : TextFieldType.INPUT;
		box.text = json;
		FlxG.game.addChild(box);
		placeBox();

		var w = FlxG.width - MARGIN * 2;
		#if html5
		var row = BigButton.row(MARGIN, FlxG.height - BOX_BOTTOM + 24, w, [
			{text: "COPY", onClick: copy},
			{text: "SAVE FILE", onClick: download, size: 18},
			{text: "BACK", onClick: close}
		]);
		#else
		var row = BigButton.row(MARGIN, FlxG.height - BOX_BOTTOM + 24, w, [{text: "COPY", onClick: copy}, {text: "BACK", onClick: close}]);
		#end
		for (b in row)
		{
			b.enabled = b.text == "BACK" || json != "";
			add(b);
		}
	}

	/** The game scale the box was last placed for. */
	var placedScale = 0.0;

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		// the window can be resized (or a phone turned) while this is open
		if (FlxG.scaleMode.scale.x != placedScale)
			placeBox();
		if (FlxG.keys.justPressed.ESCAPE)
			close();
	}

	/** Lines the box up with the game area, which the scale mode may have scaled and moved. */
	function placeBox()
	{
		var sx = FlxG.scaleMode.scale.x, sy = FlxG.scaleMode.scale.y;
		placedScale = sx;
		box.x = MARGIN * sx;
		box.y = BOX_TOP * sy;
		box.width = (FlxG.width - MARGIN * 2) * sx;
		box.height = (FlxG.height - BOX_TOP - BOX_BOTTOM) * sy;
		var f = box.defaultTextFormat;
		f.size = Std.int(Math.max(10, 13 * sy));
		box.defaultTextFormat = f;
		box.setTextFormat(f);
	}

	function copy()
	{
		lime.system.Clipboard.text = json;
		#if html5
		try
		{
			var nav:Dynamic = js.Browser.navigator;
			if (nav.clipboard != null)
			{
				// may be refused (no permission): Lime's copy above has already had a go
				var done:Dynamic = nav.clipboard.writeText(json);
				done.then(null, (_) -> null);
			}
		}
		catch (e:Dynamic) {}
		#end
		status.text = "Copied! Paste it into the project chat, or a file.";
	}

	#if html5
	function download()
	{
		var blob = new js.html.Blob([json], {type: "application/json"});
		var url = js.html.URL.createObjectURL(blob);
		var a:js.html.AnchorElement = cast js.Browser.document.createElement("a");
		a.href = url;
		a.download = fileName();
		js.Browser.document.body.appendChild(a);
		a.click();
		a.remove();
		haxe.Timer.delay(() -> js.html.URL.revokeObjectURL(url), 1000);
		status.text = 'Saved ${a.download}.';
	}
	#end

	function fileName():String
	{
		var started = log == null ? "" : StringTools.replace(StringTools.replace(log.data.started, " ", "_"), ":", "");
		return 'letter-plinko-run_${Version.NUMBER}_$started.json';
	}

	override public function destroy()
	{
		if (box != null && box.parent != null)
			box.parent.removeChild(box);
		box = null;
		super.destroy();
	}
}
