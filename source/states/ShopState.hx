package states;

import entities.BigButton;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.GlobalState;
import utils.Run;
import utils.Sfx;
import utils.Specials;

typedef Card =
{
	var name:String;
	var price:Void->Int;
	var button:BigButton;
	var about:FlxText;
	var describe:Null<Void->String>;
	var sold:Bool;
}

/**
 * Between stages: pays out the stage-clear coins, then lets you spend coins on upgrades
 * before the next stage: three special pegs (different each visit) and board upgrades.
 */
class ShopState extends FlxState
{
	static inline var MARGIN = 30.0;
	static inline var C_DIM:FlxColor = 0xffb8c0d0;
	static inline var C_GOLD:FlxColor = 0xfff2d492;
	static inline var CARD_H = 84.0;
	static inline var GAP = 12.0;

	var run:Run;
	var cleared:Int;
	var stageScore:Int;
	var target:Int;

	var coinsText:FlxText;
	var poolText:FlxText;
	var cards:Array<Card> = [];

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

		var y = 30.0;
		y = text(y, 'STAGE $cleared CLEARED', 30, FlxColor.WHITE) + 4;
		y = text(y, 'Score $stageScore / $target', 20, C_DIM) + 8;
		if (cleared == Run.TARGETS.length)
			y = text(y, "Run complete! It's endless from here.", 18, 0xff8be07a) + 8;
		var pay = ['Stage cleared   +${Run.COINS_STAGE} coins'];
		if (over > 0)
			pay.push('Over the target   +$over coins');
		y = text(y, pay.join("\n"), 18, C_GOLD) + 10;
		coinsText = new FlxText(MARGIN, y, FlxG.width - MARGIN * 2, "", 28);
		coinsText.alignment = CENTER;
		coinsText.color = C_GOLD;
		add(coinsText);
		y += 48;

		y = text(y, "SPECIAL PEGS", 22, FlxColor.WHITE) + 8;
		var offers = Specials.offers(3, () -> FlxG.random.float());
		for (i in 0...offers.length)
		{
			var o = offers[i];
			addCard(i, y, o.name, o.about, () -> o.price, () -> run.buySpecial(o), true, Specials.color(o.kind));
		}
		y += CARD_H + 80;
		y = text(y, 'In your pool: ${run.pool.length}', 16, C_DIM) + 14;
		poolText = lastText;

		y = text(y, "UPGRADES", 22, FlxColor.WHITE) + 8;
		addCard(0, y, '+${Run.PEGS_PER_UPGRADE} PEGS', "", () -> run.price(MorePegs), () -> run.buy(MorePegs), false, 0xff3a4252,
			() -> 'Now ${run.pegs}, max ${Run.MAX_PEGS}');
		addCard(1, y, "+1 SHOT", "", () -> run.price(ExtraShot), () -> run.buy(ExtraShot), false, 0xff3a4252, () -> 'Shots a round: ${run.shots}');
		addCard(2, y, "+1 ROUND", "", () -> run.price(ExtraRound), () -> run.buy(ExtraRound), false, 0xff3a4252,
			() -> 'Rounds a stage: ${run.rounds}');
		y += CARD_H + 50;

		text(y, 'Next: stage ${run.stage}, target ${run.target()}', 20, C_DIM);
		add(new BigButton(MARGIN, FlxG.height - 110, FlxG.width - MARGIN * 2, 72, "NEXT STAGE", () -> FlxG.switchState(() -> new PlayState()), 28));
		refresh();
	}

	/**
	 * A shop item: a button with its name and price, and a line under it. `once` items sell out
	 * after one buy. `about` is fixed text; `describe`, if given, is redrawn after every buy.
	 */
	function addCard(col:Int, y:Float, name:String, about:String, price:Void->Int, buy:Void->Bool, once:Bool, color:FlxColor,
			?describe:Void->String)
	{
		var w = (FlxG.width - MARGIN * 2 - GAP * 2) / 3;
		var x = MARGIN + col * (w + GAP);
		var card:Card = null;
		var button = new BigButton(x, y, w, CARD_H, "", () ->
		{
			if (card.sold || !buy())
			{
				Sfx.play("invalid", 0.5);
				return;
			}
			Sfx.play("word", 0.6);
			card.sold = once;
			refresh();
		}, 16);
		if (color != 0xff3a4252)
			button.makeGraphic(Std.int(w), Std.int(CARD_H), color);
		button.label.color = color == 0xff3a4252 ? FlxColor.WHITE : 0xff1a1a1a;
		add(button);
		var t = new FlxText(x, y + CARD_H + 4, w, about, 13);
		t.color = C_DIM;
		t.alignment = CENTER;
		add(t);
		card = {name: name, price: price, button: button, about: t, describe: describe, sold: false};
		cards.push(card);
	}

	function refresh()
	{
		coinsText.text = '${run.coins} coins';
		poolText.text = 'Special pegs in your pool: ${run.pool.length}';
		for (c in cards)
		{
			var p = c.price();
			var out = c.sold || p < 0;
			c.button.text = out ? '${c.name}\nSOLD' : '${c.name}\n$p coins';
			c.button.centerLabel();
			c.button.enabled = !out && run.coins >= p;
			if (c.describe != null)
				c.about.text = c.describe();
		}
	}

	function text(y:Float, s:String, size:Int, color:FlxColor):Float
	{
		var t = new FlxText(MARGIN, y, FlxG.width - MARGIN * 2, s, size);
		t.alignment = CENTER;
		t.color = color;
		add(t);
		lastText = t;
		return y + t.height;
	}

	var lastText:FlxText;
}
