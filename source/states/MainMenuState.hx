package states;

import csHxUtils.entities.CsMenu;
import csHxUtils.entities.SplitText;
import entities.Label;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import states.subStates.HowToPlaySubState;
import states.subStates.RunLogSubState;
import utils.Bests;
import utils.Colors;
import utils.GlobalState;
import utils.Version;

class MainMenuState extends FlxState
{
	var globalState:GlobalState;

	override public function create()
	{
		super.create();
		globalState = FlxG.plugins.get(GlobalState);
		if (globalState == null)
			globalState = FlxG.plugins.addPlugin(new GlobalState());

		FlxG.mouse.visible = true;
		globalState.endRun();

		var text = generateTitle();
		add(text);
		text.x = (FlxG.width - text.width) / 2;
		text.y = 96;

		var menu = new CsMenu(FlxG.width / 2, FlxG.height * 0.44, FlxTextAlign.CENTER, {
			keyboard: true,
			mouse: true,
			gamepad: true,
			gamepadId: 0
		});
		var mainPage = menu.createPage("Main");
		if (globalState.hasSave())
			mainPage.addItem("Continue Run", () ->
			{
				goFullscreen();
				if (!globalState.loadRun())
					return;
				var picking = globalState.run.pick != null;
				FlxG.switchState(() -> picking ? new PickState() : new PlayState());
			});
		mainPage.addItem(globalState.hasSave() ? "New Run" : "Start Game", () ->
		{
			goFullscreen();
			globalState.deleteSave();
			globalState.startRun();
			FlxG.switchState(() -> new PlayState());
		});
		mainPage.addItem("How to Play", () -> openSubState(new HowToPlaySubState()));
		var last = globalState.lastLog();
		if (last != null)
			mainPage.addItem("Last Run Log", () -> openSubState(new RunLogSubState(last, "LAST RUN LOG")));
		if (!FlxG.onMobile)
			mainPage.addItem("Toggle Fullscreen", () -> FlxG.fullscreen = !FlxG.fullscreen);
		#if desktop
		mainPage.addItem("Quit", () -> Sys.exit(0));
		#end
		mainPage.show(true);

		add(menu);

		add(new Label(0, FlxG.height - 120, FlxG.width, Bests.summary(), 18, Colors.DIM, CENTER));
		add(new Label(0, FlxG.height - 28, FlxG.width - 8, 'v${Version.label()}', 12, Colors.DIM, RIGHT));

		globalState.createEmitter();
		add(globalState.emitter.activeMembers);
	}

	/** Phones are always fullscreen: native builds by Project.xml, browsers from this tap (browsers only allow it from a user gesture; iPhone Safari ignores it). */
	function goFullscreen()
	{
		#if html5
		if (FlxG.onMobile)
			FlxG.fullscreen = true;
		#end
	}

	function generateTitle()
	{
		var text = new SplitText(0, 0, "Letter Plinko", SplitText.naiieveScaleDefaultOptions(1.1));
		text.color = 0xff000000;
		text.borderColor = 0xffffffff;
		text.borderQuality = 4;
		text.borderSize = 4;
		text.borderStyle = OUTLINE;
		text.animateWave(5, 0.1, 1.5, false);
		text.animateColourByArray([0xffa05080, 0xff80a050, 0xff5080a0], 0.075, 0.6,);

		return text;
	}
}
