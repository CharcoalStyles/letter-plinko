package states;

import entities.BigButton;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.GlobalState;
import utils.Run;
import utils.Sfx;

/**
 * Between stages: pays out the stage-clear coins, then lets you spend coins on upgrades
 * before the next stage. Only board upgrades for now; more shelves come later.
 */
class ShopState extends FlxState
{
	static inline var MARGIN = 30.0;
	static inline var C_DIM:FlxColor = 0xffb8c0d0;
	static inline var C_GOLD:FlxColor = 0xfff2d492;

	var run:Run;
	var cleared:Int;
	var stageScore:Int;
	var target:Int;

	var coinsText:FlxText;
	var items:Array<{upgrade:Upgrade, button:BigButton, name:String, about:FlxText, describe:Void->String}> = [];

	/** `cleared` is the stage just finished, with `stageScore` against `target`. */
	public function new(cleared:Int, stageScore:Int, target:Int)
	{
		super();
		this.cleared = cleared;
		this.stageScore = stageScore;
		this.target = target;
	}

	override public function create()
	{
		super.create();
		bgColor = 0xff14161c;
		FlxG.mouse.visible = true;
		run = FlxG.plugins.get(GlobalState).run;

		var over = Run.overCoins(stageScore, target);
		run.coins += Run.COINS_STAGE + over;

		var y = 50.0;
		y = text(y, 'STAGE $cleared CLEARED', 32, FlxColor.WHITE) + 8;
		y = text(y, 'Score $stageScore / $target', 22, C_DIM) + 16;
		if (cleared == Run.TARGETS.length)
			y = text(y, "Run complete! It's endless from here. How far can you go?", 20, 0xff8be07a) + 16;
		var pay = ['Stage cleared   +${Run.COINS_STAGE} coins'];
		if (over > 0)
			pay.push('Over the target   +$over coins');
		y = text(y, pay.join("\n"), 20, C_GOLD) + 24;
		coinsText = new FlxText(MARGIN, y, FlxG.width - MARGIN * 2, "", 30);
		coinsText.alignment = CENTER;
		coinsText.color = C_GOLD;
		add(coinsText);
		y += 60;

		y = text(y, "SHOP", 28, FlxColor.WHITE) + 16;
		addItem(y, MorePegs, '+${Run.PEGS_PER_UPGRADE} PEGS', () -> 'More letters on the board.\nNow ${run.pegs}, max ${Run.MAX_PEGS}.');
		y += 110;
		addItem(y, ExtraShot, "+1 SHOT", () -> 'One more shot every round.\nNow ${run.shots}.');
		y += 110;
		addItem(y, ExtraRound, "+1 ROUND", () -> 'One more round every stage.\nNow ${run.rounds}.');
		y += 130;

		text(y, 'Next: stage ${run.stage}, target ${run.target()}', 20, C_DIM);
		add(new BigButton(MARGIN, FlxG.height - 120, FlxG.width - MARGIN * 2, 72, "NEXT STAGE", () -> FlxG.switchState(() -> new PlayState()), 28));
		refresh();
	}

	function addItem(y:Float, u:Upgrade, name:String, describe:Void->String)
	{
		var button = new BigButton(MARGIN, y, 200, 90, "", () -> buy(u), 20);
		add(button);
		var t = new FlxText(MARGIN + 216, y + 12, FlxG.width - MARGIN * 2 - 216, "", 18);
		t.color = C_DIM;
		add(t);
		items.push({upgrade: u, button: button, name: name, about: t, describe: describe});
	}

	function buy(u:Upgrade)
	{
		if (run.buy(u))
		{
			Sfx.play("word", 0.6);
			refresh();
		}
		else
			Sfx.play("invalid", 0.5);
	}

	function refresh()
	{
		coinsText.text = '${run.coins} coins';
		for (it in items)
		{
			var p = run.price(it.upgrade);
			it.button.text = p < 0 ? '${it.name}\nSOLD OUT' : '${it.name}\n$p coins';
			it.button.centerLabel();
			it.button.enabled = p >= 0 && run.coins >= p;
			it.about.text = it.describe();
		}
	}

	function text(y:Float, s:String, size:Int, color:FlxColor):Float
	{
		var t = new FlxText(MARGIN, y, FlxG.width - MARGIN * 2, s, size);
		t.alignment = CENTER;
		t.color = color;
		add(t);
		return y + t.height;
	}
}
