package states.subStates;

import csHxUtils.entities.CsMenu;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.text.FlxText;
import utils.GlobalState;

class PauseState extends FlxSubState
{
	var controllerId:Int;

	public function new(cId:Int)
	{
		super(0xff101010);
		controllerId = cId;
	}

	public override function create():Void
	{
		super.create();

		var menu = new CsMenu(FlxG.width / 2, FlxG.height / 4, FlxTextAlign.CENTER, {
			keyboard: true,
			mouse: true,
			gamepad: true,
			gamepadId: controllerId
		});
		var mainPage = menu.createPage("Main");
		mainPage.addLabel("PAUSED");
		mainPage.addLabel(" ");
		mainPage.addItem("Resume", close);
		mainPage.addItem("How to Play", () -> openSubState(new HowToPlaySubState()));
		mainPage.addItem("Export Run Log", () -> openSubState(new RunLogSubState(FlxG.plugins.get(GlobalState).log)));
		if (!FlxG.onMobile)
			mainPage.addItem("Toggle Fullscreen", () -> FlxG.fullscreen = !FlxG.fullscreen);
		mainPage.addItem("Quit", () ->
		{
			FlxG.plugins.get(GlobalState).saveLog();
			FlxG.switchState(() -> new MainMenuState());
		});

		mainPage.show(true);

		add(menu);
	}
}
