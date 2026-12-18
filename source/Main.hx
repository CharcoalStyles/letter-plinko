package;

import flixel.FlxGame;
import openfl.display.Sprite;
import states.FlxCstyLogo;
import states.MainMenuState;
import utils.Sfx;

class Main extends Sprite
{
	public function new()
	{
		super();
		addChild(new FlxGame(540, 960, () -> new FlxCstyLogo(new MainMenuState())));
		Sfx.init();
	}
}
