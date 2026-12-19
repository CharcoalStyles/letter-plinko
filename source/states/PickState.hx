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
 * boss). The first card is free; coins buy a 2nd and 3rd, then NEXT BOARD goes on. A relic
 * pick goes on as soon as a relic is taken. FREEZE keeps a card for the next pick. Coins also
 * buy more cards, a reroll or a lost life back, and on the YOUR UPGRADES tab, level-ups of the
 * upgrades you own. Under the cards, the letter shop sells +1 point for a few letters. The pick
 * is part of the saved run, so it looks the same after the game is reopened.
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
	var pickTab:BigButton;
	var upgradesTab:BigButton;
	var nextButton:BigButton;

	/** Showing the YOUR UPGRADES tab, and which page of it. */
	var showUpgrades = false;

	var page = 0;

	static inline var ROW_H = 52.0;
	static inline var ROWS = 8;
	static inline var TAB_COLOR:FlxColor = 0xff5a6478;

	/** The letter shop row, just above the coin buttons. */
	static inline var SHOP_H = 60.0;

	static inline var SHOP_GAP = 8.0;
	static inline var SHOP_LABEL_H = 22.0;

	var shopTop:Float;
	var shopParts:Array<flixel.FlxBasic> = [];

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

		var tw = (FlxG.width - MARGIN * 2 - GAP) / 2;
		add(pickTab = new BigButton(MARGIN, y, tw, 44, pick.relic ? "PICK A RELIC" : "PICK", () -> setTab(false), 18));
		add(upgradesTab = new BigButton(MARGIN + tw + GAP, y, tw, 44, "", () -> setTab(true), 18));
		y += 44 + 12;
		cardsTop = y;

		// the letter shop sits just above the coin buttons
		shopTop = FlxG.height - 168 - 12 - SHOP_H - SHOP_LABEL_H;
		add(new Label(MARGIN, shopTop, FlxG.width - MARGIN * 2, "LETTER SHOP: +1 POINT FOR THIS RUN", 14, Colors.DIM, CENTER));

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
		else if (!pick.relic)
			add(nextButton = new BigButton(MARGIN, FlxG.height - 88, FlxG.width - MARGIN * 2, 64, "NEXT BOARD", nextBoard, 24));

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
		pickTab.makeGraphic(Std.int(pickTab.width), 44, showUpgrades ? Colors.BUTTON : TAB_COLOR);
		upgradesTab.makeGraphic(Std.int(upgradesTab.width), 44, showUpgrades ? TAB_COLOR : Colors.BUTTON);
		upgradesTab.text = 'YOUR UPGRADES (${run.owned().length})';
		if (showUpgrades)
			drawUpgrades();
		else
			drawPick();
		refreshButtons();
	}

	function drawPick()
	{
		var pick = run.pick;
		var y = cardsTop;
		var extra = run.extraPickPrice();
		var w = FlxG.width - MARGIN * 2 - (pick.relic ? 0 : FREEZE_W + GAP);
		// shrink the cards when there are many, so they stay above the letter shop
		var room = shopTop - 8 - cardsTop - (pick.relic ? 0 : 20);
		var cardH = pick.offers.length == 0 ? CARD_H : Math.min(CARD_H, Math.floor(room / pick.offers.length - CARD_GAP));
		var aboutY = cardH >= CARD_H ? 38 : cardH - 24;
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
				var taken = run.pickTaken(id);
				var lv = run.level(id) + (taken ? 0 : 1);
				var max = Cards.maxLevel(id);
				name = Cards.name(id) + (lv > 1 ? '   LEVEL $lv/$max' : (max > 1 ? '   NEW (max $max)' : "   NEW"));
				if (taken)
					name = 'TAKEN: ${Cards.name(id)}   LEVEL $lv/$max';
				else if (extra >= 0)
					name += '   $extra coins';
				about = Cards.about(id, lv);
				var kind = Cards.pegKind(id, lv);
				color = lv > 1 ? LEVEL_UP_COLOR : kind != null ? Specials.color(kind) : NEW_COLOR;
			}
			var card = new BigButton(MARGIN, y, w, cardH, "", () -> take(id), 16);
			card.makeGraphic(Std.int(w), Std.int(cardH), color);
			part(card);
			if (!pick.relic && (run.pickTaken(id) || (extra < 0 && run.pick.taken.length > 0) || (extra >= 0 && run.coins < extra)))
				card.enabled = false;
			part(new Label(MARGIN + 12, y + (cardH >= CARD_H ? 10 : 5), w - 24, name, 18, Colors.INK));
			part(new Label(MARGIN + 12, y + aboutY, w - 24, about, 15, Colors.INK));
			if (!pick.relic && !run.pickTaken(id))
			{
				var frozen = pick.frozen == id;
				var f = new BigButton(MARGIN + w + GAP, y, FREEZE_W, cardH, frozen ? "FROZEN" : "FREEZE", () -> freeze(id), 16);
				if (frozen)
				{
					f.makeGraphic(Std.int(FREEZE_W), Std.int(cardH), FROZEN_COLOR);
					f.label.color = Colors.INK;
				}
				part(f);
			}
			y += cardH + CARD_GAP;
		}
		if (!pick.relic)
		{
			var hint = pick.taken.length == 0 ? "Tap a card to take it. A frozen card comes back in your next pick." : extra >= 0 ? 'Take another for $extra coins, or NEXT BOARD.' : "That's the most from one pick. NEXT BOARD when you're ready.";
			part(new Label(MARGIN, y, FlxG.width - MARGIN * 2, hint, 14, Colors.DIM, CENTER));
		}
	}

	/** The YOUR UPGRADES tab: every upgrade owned with its level, and coins to level it up; then the relics. */
	function drawUpgrades()
	{
		var ids = run.owned();
		var pages = Std.int(Math.max(1, Math.ceil(ids.length / ROWS)));
		if (page >= pages)
			page = pages - 1;
		var y = cardsTop;
		var bw = 130.0;
		var w = FlxG.width - MARGIN * 2;
		if (ids.length == 0)
		{
			part(new Label(MARGIN, y + 10, w, "No upgrades yet. Take some from the pick, then level them up here with coins.", 16, Colors.DIM, CENTER));
			y += 60;
		}
		for (id in ids.slice(page * ROWS, page * ROWS + ROWS))
		{
			var lv = run.level(id);
			var max = Cards.maxLevel(id);
			var kind = Cards.pegKind(id, lv);
			var bg = new flixel.FlxSprite(MARGIN, y).makeGraphic(Std.int(w - bw - GAP), Std.int(ROW_H), kind != null ? Specials.color(kind) : NEW_COLOR);
			part(bg);
			part(new Label(MARGIN + 10, y + 5, w - bw - GAP - 20, '${Cards.name(id)}   LEVEL $lv/$max', 16, Colors.INK));
			var nextAbout = lv < max ? 'Next: ' + Cards.about(id, lv + 1) : Cards.about(id, lv);
			part(new Label(MARGIN + 10, y + 27, w - bw - GAP - 20, nextAbout, 13, Colors.INK));
			var p = run.levelPrice(id);
			var b = new BigButton(MARGIN + w - bw, y, bw, ROW_H, p < 0 ? "MAX" : '+1 LEVEL\n$p coins', () -> levelUp(id), 15);
			b.enabled = p >= 0 && run.coins >= p;
			part(b);
			y += ROW_H + 6;
		}
		if (pages > 1)
		{
			var pw = 110.0;
			var prev = new BigButton(MARGIN, y + 2, pw, 40, "< PREV", () -> turn(-1), 16);
			prev.enabled = page > 0;
			part(prev);
			var nextP = new BigButton(MARGIN + w - pw, y + 2, pw, 40, "NEXT >", () -> turn(1), 16);
			nextP.enabled = page < pages - 1;
			part(nextP);
			part(new Label(MARGIN + pw, y + 12, w - pw * 2, 'Page ${page + 1}/$pages', 15, Colors.DIM, CENTER));
			y += 48;
		}
		var ups = [for (ch in run.letterUps.keys()) ch];
		ups.sort((a, b) -> a < b ? -1 : 1);
		if (ups.length > 0)
		{
			part(new Label(MARGIN, y + 4, w, 'Letters: ' + [for (ch in ups) '${ch.toUpperCase()} +${run.letterUp(ch)}'].join(", "), 14, Colors.DIM, CENTER));
			y += 24;
		}
		var relics = [for (r in run.relics) Relics.info(r).name];
		part(new Label(MARGIN, y + 4, w, relics.length == 0 ? "Relics: none yet (beat a boss for one)." : 'Relics: ${relics.join(", ")}', 14, Colors.DIM, CENTER));
	}

	function refreshButtons()
	{
		var pick = run.pick;
		statusText.text = 'Coins ${run.coins}   Lives ${run.lives}/${run.maxLives}';
		var ep = run.extraPrice();
		extraButton.text = ep < 0 ? "+1 CARD\n-" : '+1 CARD\n$ep coins';
		extraButton.enabled = ep >= 0 && run.coins >= ep;
		var rp = run.rerollPrice();
		rerollButton.text = rp < 0 ? "REROLL\n-" : 'REROLL\n$rp coins';
		rerollButton.enabled = rp >= 0 && run.coins >= rp && pick.offers.length > 0;
		lifeButton.text = run.lives >= run.maxLives ? "+1 LIFE\nfull" : '+1 LIFE\n${run.lifePrice()} coins';
		lifeButton.enabled = run.canBuyLife();
		for (bt in [extraButton, rerollButton, lifeButton, upgradesTab, pickTab])
			bt.centerLabel();
		if (nextButton != null)
			nextButton.enabled = pick.taken.length > 0;
		drawShop();
	}

	/** The letter shop: a tile per letter on offer, showing its points now and its +1 price. */
	function drawShop()
	{
		for (p in shopParts)
		{
			remove(p, true);
			p.destroy();
		}
		shopParts = [];
		var shop = run.pick.shop;
		if (shop == null || shop.length == 0)
			return;
		var y = shopTop + SHOP_LABEL_H;
		var tw = (FlxG.width - MARGIN * 2 - SHOP_GAP * (shop.length - 1)) / shop.length;
		for (i in 0...shop.length)
		{
			var ch = shop[i];
			var bought = run.pick.shopBought.indexOf(ch) >= 0;
			var p = run.letterPrice(ch);
			var pts = globalState.letters.points(ch);
			var x = MARGIN + i * (tw + SHOP_GAP);
			if (bought)
			{
				// a plain tile, not a button, so it stays easy to read
				var bg = new flixel.FlxSprite(x, y).makeGraphic(Std.int(tw), Std.int(SHOP_H), Colors.GOOD);
				var l = new Label(x, y, tw, '${ch.toUpperCase()}  $pts\nBOUGHT', 14, Colors.INK, CENTER);
				l.y = y + (SHOP_H - l.height) / 2;
				for (b in ([bg, l] : Array<flixel.FlxBasic>))
				{
					add(b);
					shopParts.push(b);
				}
				continue;
			}
			var t = new BigButton(x, y, tw, SHOP_H, '${ch.toUpperCase()}  $pts\n+1: $p coins', () -> buyLetter(ch), 14);
			t.makeGraphic(Std.int(tw), Std.int(SHOP_H), Colors.TILE);
			t.label.color = Colors.INK;
			t.centerLabel();
			t.enabled = p >= 0 && run.coins >= p;
			add(t);
			shopParts.push(t);
		}
	}

	function buyLetter(ch:String)
		if (!done)
			spent(run.buyLetter(ch));

	function setTab(upgrades:Bool)
	{
		showUpgrades = upgrades;
		refresh();
	}

	function turn(dir:Int)
	{
		page += dir;
		refresh();
	}

	function levelUp(id:String)
		if (!done)
			spent(run.buyLevel(id));

	function part(b:flixel.FlxBasic)
	{
		add(b);
		cardParts.push(b);
	}

	function take(id:String)
	{
		if (done)
			return;
		var relic = run.pick.relic;
		if (!run.take(id))
		{
			Sfx.play("invalid", 0.5);
			return;
		}
		Sfx.play("word", 0.7);
		globalState.saveRun();
		if (relic)
		{
			done = true;
			FlxG.switchState(() -> new PlayState());
		}
		else
			refresh();
	}

	/** NEXT BOARD: closes the pick once a card is taken. */
	function nextBoard()
	{
		if (done || !run.finishPick())
			return;
		done = true;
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
