package states;

import csHxUtils.entities.CsMenu;
import csHxUtils.entities.SplitText;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import states.subStates.HowToPlaySubState;
import utils.Bests;
import utils.GlobalState;

class MainMenuState extends FlxState
{
	var gameName:String = "Letter Plinko";
	var globalState:GlobalState;

	override public function create()
	{
		super.create();
		globalState = FlxG.plugins.get(GlobalState);
		if (globalState == null)
			globalState = FlxG.plugins.addPlugin(new GlobalState());

		FlxG.mouse.visible = true;
		// no run between runs: plain letter points and length multipliers
		globalState.run = null;
		globalState.letters.bonus = [];
		globalState.letters.lengthLevels = [];

		var text = generateTitle();
		add(text);
		text.x = (FlxG.width - text.width) / 2;
		text.y = 96;

		var menu = new CsMenu(FlxG.width / 2, FlxG.height / 2, FlxTextAlign.CENTER, {
			keyboard: true,
			mouse: true,
			gamepad: true,
			gamepadId: 0
		});
		var mainPage = menu.createPage("Main");
		var settingsPage = menu.createPage("Settings");

		mainPage.addItem("Start Game", () ->
		{
			globalState.run = new utils.Run();
			FlxG.switchState(() -> new PlayState());
		});

		mainPage.addItem("How to Play", () -> openSubState(new HowToPlaySubState()));

		mainPage.addItem("Settings", () ->
		{
			menu.openPage("Settings");
		});

		#if !html5
		mainPage.addItem("Quit", () ->
		{
			Sys.exit(0);
		});
		#end

		settingsPage.addItem("Back", () ->
		{
			menu.openPage("Main");
		});
		settingsPage.addItem("Toggle Fullscreen", () -> FlxG.fullscreen = !FlxG.fullscreen);

		mainPage.show(true);
		settingsPage.hide(true);

		add(menu);

		var bests = new FlxText(0, FlxG.height - 120, FlxG.width, Bests.summary(), 18);
		bests.alignment = CENTER;
		bests.color = 0xffb8c0d0;
		add(bests);

		globalState.createEmitter();
		add(globalState.emitter.activeMembers);
	}

	function generateText(text:String, targetColour:FlxColor, onClick:(text:SplitText) -> Void)
	{
		var text = new SplitText(0, 0, text);
		text.color = 0xff000000;
		text.borderColor = 0xffffffff;
		text.borderQuality = 4;
		text.borderSize = 4;
		text.borderStyle = OUTLINE;
		text.onMouseIn = () ->
		{
			text.animateWave(36, 0.075, 0.6, true);
			text.animateColour(targetColour, 0.075, 0.6);
		}
		text.onMouseOut = () ->
		{
			text.stopAnimation();
		}
		text.onClick = () ->
		{
			onClick(text);
		};

		return text;
	}

	function generateTitle()
	{
		var text = new SplitText(0, 0, gameName, SplitText.naiieveScaleDefaultOptions(1.1));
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
