package states;

import entities.BigButton;
import entities.Label;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import utils.Bests;
import utils.Bosses;
import utils.Cards;
import utils.Colors;
import utils.GlobalState;
import utils.Relics;
import utils.Run;
import utils.Sfx;
import utils.Specials;

/**
 * After a board: how it went and what it paid, then a pick of upgrade cards (or relics after a
 * boss). Tap a card to take it and go on to the next board. FREEZE keeps a card for the next
 * pick. Coins buy more cards, a reroll, or a lost life back. The pick is part of the saved run,
 * so it looks the same after the game is reopened.
 */
class PickState extends FlxState
{
	static inline var MARGIN = 24.0;
	static inline var CARD_H = 84.0;
	static inline var CARD_GAP = 10.0;
	static inline var FREEZE_W = 100.0;
	static inline var GAP = 10.0;

	static inline var LEVEL_UP_COLOR:FlxColor = 0xff9fd0c8;
	static inline var NEW_COLOR:FlxColor = 0xffd8dde8;
	static inline var RELIC_COLOR:FlxColor = 0xffe0b060;
	static inline var FROZEN_COLOR:FlxColor = 0xff7ab8ff;

	var globalState:GlobalState;
	var run:Run;

	var statusText:FlxText;
	var cardsTop:Float;
	var cardParts:Array<flixel.FlxBasic> = [];
	var extraButton:BigButton;
	var rerollButton:BigButton;
	var lifeButton:BigButton;

	/** Set once a card is taken, so a second tap does nothing while the next board loads. */
	var done = false;

	override public function create()
	{
		super.create();
		bgColor = Colors.BG;
		FlxG.mouse.visible = true;
		globalState = FlxG.plugins.get(GlobalState);
		run = globalState.run;
		var pick = run.pick;
		var r = pick.result;

		var y = 16.0;
		var head = if (r.won) "RUN COMPLETE!" else if (pick.relic) 'ACT ${r.act} BOSS BEATEN' else if (r.cleared) 'ACT ${r.act} BOARD ${r.board} CLEARED' else
			'ACT ${r.act} BOARD ${r.board} LOST';
		y = bottom(text(y, head, 26, r.cleared ? Colors.GOOD : Colors.BAD)) + 2;
		y = bottom(text(y, 'Score ${r.score} / ${r.target}', 18)) + 2;
		var pay = [];
		if (r.clearCoins > 0)
			pay.push('+${r.clearCoins} for clearing');
		if (r.overCoins > 0)
			pay.push('+${r.overCoins} for going over');
		if (r.interest > 0)
			pay.push('+${r.interest} interest');
		if (r.lostLife)
			pay.push("-1 life");
		if (pay.length > 0)
			y = bottom(text(y, pay.join("   "), 16, Colors.TILE)) + 2;
		if (r.won)
			y = bottom(text(y, 'You beat all ${Run.ACTS} bosses! Pick a relic to keep going in endless, or end the run here.', 16, Colors.GOOD)) + 2;
		statusText = text(y + 4, "", 22, Colors.TILE);
		y = bottom(statusText) + 8;

		var act = (run.endless ? "endless act " : "act ") + run.act;
		var next = run.isBoss ? 'Next: $act BOSS, target ${run.target()}' : 'Next: $act board ${run.board}, target ${run.target()}';
		y = bottom(text(y, next, 16, Colors.DIM)) + 2;
		var b = Bosses.info(run.boss);
		y = bottom(text(y, 'This act\'s boss: ${b.name}. ${Bosses.about(run.boss, run.bossLetter)}', 16, Colors.DIM)) + 14;

		y = bottom(text(y, pick.relic ? "PICK A RELIC" : "PICK AN UPGRADE", 22)) + 8;
		cardsTop = y;

		// coins: more cards, reroll, a life back
		var row = BigButton.row(MARGIN, FlxG.height - 168, FlxG.width - MARGIN * 2, [
			{text: "", onClick: buyExtra, size: 16},
			{text: "", onClick: reroll, size: 16},
			{text: "", onClick: buyLife, size: 16}
		]);
		extraButton = row[0];
		rerollButton = row[1];
		lifeButton = row[2];
		for (bt in row)
			add(bt);

		if (r.won)
			add(new BigButton(MARGIN, FlxG.height - 88, FlxG.width - MARGIN * 2, 64, "END RUN", endRun, 24));
		else if (pick.offers.length == 0)
			add(new BigButton(MARGIN, FlxG.height - 88, FlxG.width - MARGIN * 2, 64, "NOTHING LEFT: CONTINUE", skip, 22));

		refresh();
	}

	/** Redraws the cards and the coin buttons. */
	function refresh()
	{
		for (p in cardParts)
		{
			remove(p, true);
			p.destroy();
		}
		cardParts = [];
		var pick = run.pick;
		var y = cardsTop;
		var w = FlxG.width - MARGIN * 2 - (pick.relic ? 0 : FREEZE_W + GAP);
		for (id in pick.offers)
		{
			var name:String, about:String, color:FlxColor;
			if (pick.relic)
			{
				var info = Relics.info(Type.createEnum(Relic, id));
				name = info.name;
				about = info.about;
				color = RELIC_COLOR;
			}
			else
			{
				var lv = run.level(id) + 1;
				var max = Cards.maxLevel(id);
				name = Cards.name(id) + (lv > 1 ? '   LEVEL $lv/$max' : (max > 1 ? '   NEW (max $max)' : "   NEW"));
				about = Cards.about(id, lv);
				var kind = Cards.pegKind(id, lv);
				color = lv > 1 ? LEVEL_UP_COLOR : kind != null ? Specials.color(kind) : NEW_COLOR;
			}
			var card = new BigButton(MARGIN, y, w, CARD_H, "", () -> take(id), 16);
			card.makeGraphic(Std.int(w), Std.int(CARD_H), color);
			part(card);
			part(new Label(MARGIN + 12, y + 10, w - 24, name, 18, Colors.INK));
			part(new Label(MARGIN + 12, y + 38, w - 24, about, 15, Colors.INK));
			if (!pick.relic)
			{
				var frozen = pick.frozen == id;
				var f = new BigButton(MARGIN + w + GAP, y, FREEZE_W, CARD_H, frozen ? "FROZEN" : "FREEZE", () -> freeze(id), 16);
				if (frozen)
				{
					f.makeGraphic(Std.int(FREEZE_W), Std.int(CARD_H), FROZEN_COLOR);
					f.label.color = Colors.INK;
				}
				part(f);
			}
			y += CARD_H + CARD_GAP;
		}
		if (!pick.relic)
			part(new Label(MARGIN, y, FlxG.width - MARGIN * 2, "A frozen card comes back in your next pick.", 14, Colors.DIM, CENTER));

		statusText.text = 'Coins ${run.coins}   Lives ${run.lives}/${run.maxLives}';
		var ep = run.extraPrice();
		extraButton.text = ep < 0 ? "+1 CARD\nmax" : '+1 CARD\n$ep coins';
		extraButton.enabled = ep >= 0 && run.coins >= ep;
		var rp = run.rerollPrice();
		rerollButton.text = 'REROLL\n$rp coins';
		rerollButton.enabled = run.coins >= rp && pick.offers.length > 0;
		lifeButton.text = run.lives >= run.maxLives ? "+1 LIFE\nfull" : '+1 LIFE\n${run.lifePrice()} coins';
		lifeButton.enabled = run.canBuyLife();
		for (bt in [extraButton, rerollButton, lifeButton])
			bt.centerLabel();
	}

	function part(b:flixel.FlxBasic)
	{
		add(b);
		cardParts.push(b);
	}

	function take(id:String)
	{
		if (done || !run.take(id))
			return;
		done = true;
		Sfx.play("word", 0.7);
		globalState.saveRun();
		FlxG.switchState(() -> new PlayState());
	}

	function skip()
	{
		if (done)
			return;
		done = true;
		run.skipPick();
		globalState.saveRun();
		FlxG.switchState(() -> new PlayState());
	}

	function freeze(id:String)
	{
		if (done)
			return;
		run.toggleFreeze(id);
		globalState.saveRun();
		refresh();
	}

	function spent(ok:Bool)
	{
		if (!ok)
		{
			Sfx.play("invalid", 0.5);
			return;
		}
		Sfx.play("word", 0.6);
		globalState.saveRun();
		refresh();
	}

	function buyExtra()
		if (!done)
			spent(run.buyExtra(() -> FlxG.random.float()));

	function reroll()
		if (!done)
			spent(run.reroll(() -> FlxG.random.float()));

	function buyLife()
		if (!done)
			spent(run.buyLife());

	function endRun()
	{
		if (done)
			return;
		done = true;
		globalState.deleteSave();
		globalState.endRun();
		FlxG.switchState(() -> new MainMenuState());
	}

	/** Adds a centred line across the screen at `y`. */
	function text(y:Float, s:String, size:Int, color:FlxColor = FlxColor.WHITE):FlxText
	{
		var t = new Label(MARGIN, y, FlxG.width - MARGIN * 2, s, size, color, CENTER);
		add(t);
		return t;
	}

	static function bottom(t:FlxText):Float
		return t.y + t.height;
}
