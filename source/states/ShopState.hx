package states;

import entities.BigButton;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.GlobalState;
import utils.Run;
import utils.Sfx;
import utils.Items;
import utils.Letters;
import utils.Relics;
import utils.Rules;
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
	static inline var CARD_H = 60.0;

	/** Height of a shelf of cards, with the text under them. */
	static inline var SHELF = 120.0;

	static inline var PLAIN:FlxColor = 0xff3a4252;
	static inline var LEVEL_COLOR:FlxColor = 0xff9fd0c8;
	static inline var ITEM_COLOR:FlxColor = 0xffb89ce0;
	static inline var RELIC_COLOR:FlxColor = 0xffe0b060;
	static inline var GAP = 12.0;

	var run:Run;
	var cleared:Int;
	var stageScore:Int;
	var target:Int;

	var coinsText:FlxText;
	var poolText:FlxText;
	var itemsText:FlxText;
	var relicsText:FlxText;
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
		var interest = run.has(Interest) ? Relics.interest(run.coins) : 0;
		run.coins += Run.COINS_STAGE + over + interest;

		var y = 16.0;
		y = text(y, 'STAGE $cleared CLEARED   $stageScore / $target', 24, FlxColor.WHITE) + 2;
		if (cleared == Run.TARGETS.length)
			y = text(y, "Run complete! It's endless from here.", 16, 0xff8be07a) + 2;
		var pay = ['+${Run.COINS_STAGE} for clearing'];
		if (over > 0)
			pay.push('+$over for going over');
		if (interest > 0)
			pay.push('+$interest interest');
		y = text(y, pay.join("   "), 16, C_GOLD) + 2;
		coinsText = new FlxText(MARGIN, y, FlxG.width - MARGIN * 2, "", 26);
		coinsText.alignment = CENTER;
		coinsText.color = C_GOLD;
		add(coinsText);
		y += 40;
		var random = () -> FlxG.random.float();

		y = text(y, "", 18, FlxColor.WHITE) + 4;
		poolText = lastText;
		var offers = Specials.offers(3, random);
		for (i in 0...offers.length)
		{
			var o = offers[i];
			addCard(i, y, o.name, o.about, () -> o.price, () -> run.buySpecial(o), true, Specials.color(o.kind));
		}
		y += SHELF;

		y = text(y, "LETTER LEVEL-UPS", 18, FlxColor.WHITE) + 4;
		var lo = Items.letterOffers(random);
		for (i in 0...lo.length)
		{
			var o = lo[i];
			var name = o.letters == "aeiou" ? "VOWELS" : o.letters.toUpperCase();
			addCard(i, y, '$name +1', o.letters.length == 1 ? "Worth 1 more point all run." : "Each worth 1 more point all run.",
				() -> o.price, () -> run.buyLetters(o), true, LEVEL_COLOR);
		}
		var len = Rules.MIN_WORD_LENGTH + Std.int(random() * (Rules.SCORE_RAMP.length - Rules.MIN_WORD_LENGTH));
		var last = len == Rules.SCORE_RAMP.length - 1;
		addCard(2, y, '$len${last ? "+" : ""} LETTER\nWORDS', "", () -> Items.lengthPrice(run.lengthLevel(len)), () -> run.buyLength(len), false,
			LEVEL_COLOR, () -> '+${Letters.LEVEL_BASE} points, +${Letters.LEVEL_MULT} mult (level ${run.lengthLevel(len)})');
		y += SHELF;

		y = text(y, "", 18, FlxColor.WHITE) + 4;
		itemsText = lastText;
		var co = Items.consumableOffers(3, random);
		for (i in 0...co.length)
		{
			var c = co[i];
			addCard(i, y, c.name, c.about, () -> c.price, () -> run.buyConsumable(c), true, ITEM_COLOR);
		}
		y += SHELF;

		y = text(y, "", 18, FlxColor.WHITE) + 4;
		relicsText = lastText;
		var relic = Relics.offer(run.relics, random);
		if (relic != null)
			addCard(0, y, relic.name, "", () -> relic.price, () -> run.buyRelic(relic), true, RELIC_COLOR, () -> relic.about, true);
		else
			text(y + 20, "You have every relic!", 16, C_DIM);
		y += SHELF - 24;

		y = text(y, "UPGRADES", 18, FlxColor.WHITE) + 4;
		addCard(0, y, '+${Run.PEGS_PER_UPGRADE} PEGS', "", () -> run.price(MorePegs), () -> run.buy(MorePegs), false, PLAIN,
			() -> 'Now ${run.pegs}, max ${Run.MAX_PEGS}');
		addCard(1, y, "+1 SHOT", "", () -> run.price(ExtraShot), () -> run.buy(ExtraShot), false, PLAIN, () -> 'Shots a round: ${run.shots}');
		addCard(2, y, "+1 ROUND", "", () -> run.price(ExtraRound), () -> run.buy(ExtraRound), false, PLAIN,
			() -> 'Rounds a stage: ${run.rounds}');
		y += SHELF;

		text(y, 'Next: stage ${run.stage}, target ${run.target()}', 18, C_DIM);
		add(new BigButton(MARGIN, FlxG.height - 84, FlxG.width - MARGIN * 2, 64, "NEXT STAGE", () -> FlxG.switchState(() -> new PlayState()), 26));
		refresh();
	}

	/**
	 * A shop item: a button with its name and price, and a line under it. `once` items sell out
	 * after one buy. `about` is fixed text; `describe`, if given, is redrawn after every buy.
	 */
	function addCard(col:Int, y:Float, name:String, about:String, price:Void->Int, buy:Void->Bool, once:Bool, color:FlxColor,
			?describe:Void->String, beside = false)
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
		}, 15);
		if (color != PLAIN)
			button.makeGraphic(Std.int(w), Std.int(CARD_H), color);
		button.label.color = color == PLAIN ? FlxColor.WHITE : 0xff1a1a1a;
		add(button);
		// `beside` puts the text in the two columns to the right, for a wordier item
		var t = beside ? new FlxText(x + w + GAP, y + 6, w * 2 + GAP, about, 15) : new FlxText(x, y + CARD_H + 3, w, about, 12);
		t.color = C_DIM;
		t.alignment = beside ? LEFT : CENTER;
		add(t);
		card = {name: name, price: price, button: button, about: t, describe: describe, sold: false};
		cards.push(card);
	}

	function refresh()
	{
		coinsText.text = '${run.coins} coins';
		poolText.text = 'SPECIAL PEGS (${run.pool.length} in your pool)';
		relicsText.text = 'RELIC (you have ${run.relics.length})';
		itemsText.text = 'ITEMS (holding ${run.consumables.length}/${run.slots}, use them while aiming)';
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
