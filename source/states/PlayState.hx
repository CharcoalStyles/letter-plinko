package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import openfl.geom.Rectangle;
import plinko.Dict;
import plinko.Ricochet;
import plinko.Trace;
import states.subStates.PauseState;
import ui.Button;
import ui.Tile;
import utils.GlobalState;
import words.WordList;

/**
 * Playable Ricochet screen (mode A). Each round has two phases:
 *
 * Collect: drag on the board to aim (the ghost path follows; letting go does not fire),
 * fine-tune with the < and > buttons, then press FIRE. The first touch of each peg adds
 * its letter to the tape, and touched pegs are cleared when the ball finishes.
 *
 * Words: after the last shot (or DONE) the board locks. Tap tape letters (they read left
 * to right) and SUBMIT (SHUFFLE reorders the bar, 3 times a round); the word joins the round's list, its letters leave the tape and the
 * rest close up. FINISH totals the round. Functional test bed, not final art or UX.
 */
class PlayState extends FlxState
{
	static inline var BOARD_X = 18.0;
	static inline var BOARD_Y = 96.0;

	/** Screen pixels per world unit (the 560-wide world is drawn 504 wide). */
	static inline var S = 0.9;

	static inline var C_BG = 0xff14161c;
	static inline var C_BOARD = 0xff1e222b;
	static inline var C_PEG = 0xfff2d492;
	static inline var C_PEG_SPENT = 0xff4a5060;
	static inline var C_TILE = 0xfff2d492;
	static inline var C_TILE_SEL = 0xffffa040;
	static inline var C_GHOST = 0xaa6fd3ff;
	static inline var C_OK = 0xff8be07a;
	static inline var C_BAD = 0xffb8c0d0;

	static inline var TAPE_PER_ROW = 12;

	/** Radians per tap of a nudge button (about a third of a degree). */
	static inline var NUDGE = 0.0005;

	static inline var NUDGE_DELAY = 0.35;
	static inline var NUDGE_REPEAT = 0.05;

	static var dict:Dict;

	var globalState:GlobalState;
	var game:Ricochet;

	var board:FlxSprite;
	var ghost:FlxSprite;
	var cannon:FlxSprite;
	var ball:FlxSprite;
	var pegTiles:Array<Tile> = [];
	var tapeTiles:Array<Tile> = [];
	var hud:FlxText;
	var status:FlxText;
	var wordText:FlxText;
	// collect phase
	var leftBtn:Button;
	var fireBtn:Button;
	var rightBtn:Button;
	var doneBtn:Button;
	// word phase
	var clearBtn:Button;
	var shuffleBtn:Button;
	var submitBtn:Button;
	var finishBtn:Button;

	/** Dims the locked board in the word phase and lists the round's words on it. */
	var wordsDim:FlxSprite;

	var wordsText:FlxText;
	var wordsTotal:FlxText;

	/** Full-screen round score shown after FINISH. */
	var summaryBg:FlxSprite;

	var summaryTitle:FlxText;
	var summaryList:FlxText;
	var summaryScore:FlxText;
	var summaryHint:FlxText;
	var showingSummary = false;

	var angle = 0.0;
	var aiming = false;
	var lastGhostAngle = 99.0;
	var shownPage = -1;
	var nudgeDir = 0;
	var nudgeHeld = 0.0;

	override public function create()
	{
		super.create();
		bgColor = C_BG;
		FlxG.mouse.visible = true;
		globalState = FlxG.plugins.get(GlobalState);

		if (dict == null)
			dict = new Dict(WordList.load().words);

		game = new Ricochet(dict, {seed: Std.int(Date.now().getTime() / 1000) % 100000});

		var bw = Std.int(game.W * S), bh = Std.int(game.H * S);
		board = new FlxSprite(BOARD_X, BOARD_Y);
		board.makeGraphic(bw, bh, C_BOARD, true);
		add(board);

		ghost = new FlxSprite(BOARD_X, BOARD_Y);
		ghost.makeGraphic(bw, bh, FlxColor.TRANSPARENT, true);
		add(ghost);

		cannon = new FlxSprite();
		cannon.makeGraphic(34, 34, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(cannon, 17, 17, 17, 0xff3a4252);
		FlxSpriteUtil.drawRect(cannon, 13, 17, 8, 17, 0xff8a93a6);
		cannon.origin.set(17, 17);
		cannon.setPosition(sx(game.cannonX) - 17, sy(game.cannonY) - 17);
		add(cannon);

		// pegs are created per page in syncPegs()

		ball = new FlxSprite();
		var br = Std.int(Math.ceil(game.ballR * S));
		ball.makeGraphic(br * 2, br * 2, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(ball, br, br, br, FlxColor.WHITE);
		ball.visible = false;
		add(ball);

		wordsDim = new FlxSprite(BOARD_X, BOARD_Y);
		wordsDim.makeGraphic(bw, bh, 0xd0101218, true);
		add(wordsDim);
		wordsText = new FlxText(BOARD_X, BOARD_Y + 24, bw, "", 24);
		wordsText.alignment = CENTER;
		add(wordsText);
		wordsTotal = new FlxText(BOARD_X, BOARD_Y + bh - 60, bw, "", 30);
		wordsTotal.alignment = CENTER;
		wordsTotal.color = C_OK;
		add(wordsTotal);

		var tapeY = BOARD_Y + bh + 14;
		for (i in 0...TAPE_PER_ROW * 2)
		{
			var t = new Tile(19);
			t.centerAt(BOARD_X + 21 + (i % TAPE_PER_ROW) * 42, tapeY + 20 + Std.int(i / TAPE_PER_ROW) * 44);
			t.visible = false;
			tapeTiles.push(t);
			add(t);
		}

		hud = new FlxText(BOARD_X, 14, bw, "", 22);
		add(hud);
		status = new FlxText(BOARD_X, 52, bw, "", 16);
		status.color = C_BAD;
		add(status);

		wordText = new FlxText(BOARD_X, tapeY + 92, bw, "", 22);
		wordText.alignment = CENTER;
		add(wordText);

		var btnY = tapeY + 128, btnH = 64.0, gap = 12.0;
		// collect phase: < FIRE > are the same size, DONE beside them
		var w4 = (bw - gap * 3) / 4;
		leftBtn = new Button(BOARD_X, btnY, w4, btnH, "");
		fireBtn = new Button(BOARD_X + (w4 + gap), btnY, w4, btnH, "FIRE");
		rightBtn = new Button(BOARD_X + (w4 + gap) * 2, btnY, w4, btnH, "");
		doneBtn = new Button(BOARD_X + (w4 + gap) * 3, btnY, w4, btnH, "DONE");
		leftBtn.add(arrow(w4, btnH, -1));
		rightBtn.add(arrow(w4, btnH, 1));
		// word phase
		clearBtn = new Button(BOARD_X, btnY, w4, btnH, "CLEAR");
		shuffleBtn = new Button(BOARD_X + (w4 + gap), btnY, w4, btnH, "");
		shuffleBtn.label.size = 18;
		submitBtn = new Button(BOARD_X + (w4 + gap) * 2, btnY, w4, btnH, "SUBMIT");
		finishBtn = new Button(BOARD_X + (w4 + gap) * 3, btnY, w4, btnH, "FINISH");
		for (b in [leftBtn, fireBtn, rightBtn, doneBtn, clearBtn, shuffleBtn, submitBtn, finishBtn])
			add(b);

		summaryBg = new FlxSprite(0, 0);
		summaryBg.makeGraphic(FlxG.width, FlxG.height, 0xf0101218, true);
		add(summaryBg);
		summaryTitle = new FlxText(0, 120, FlxG.width, "", 28);
		summaryTitle.alignment = CENTER;
		add(summaryTitle);
		summaryList = new FlxText(0, 180, FlxG.width, "", 24);
		summaryList.alignment = CENTER;
		add(summaryList);
		summaryScore = new FlxText(0, 600, FlxG.width, "", 72);
		summaryScore.alignment = CENTER;
		summaryScore.color = C_OK;
		add(summaryScore);
		summaryHint = new FlxText(0, 720, FlxG.width, "", 20);
		summaryHint.alignment = CENTER;
		summaryHint.color = C_BAD;
		add(summaryHint);
		hideSummary();

		syncPegs();
		refresh();
	}

	/** A triangle pointing left (dir -1) or right (dir 1), centred in a w x h button. */
	function arrow(w:Float, h:Float, dir:Int):FlxSprite
	{
		var a = new FlxSprite();
		a.makeGraphic(Std.int(w), Std.int(h), FlxColor.TRANSPARENT, true);
		var cx = w / 2, cy = h / 2, r = Math.min(w, h) * 0.28;
		var pts = [
			FlxPoint.get(cx + dir * r, cy),
			FlxPoint.get(cx - dir * r * 0.7, cy - r),
			FlxPoint.get(cx - dir * r * 0.7, cy + r)
		];
		FlxSpriteUtil.drawPolygon(a, pts, FlxColor.WHITE);
		for (p in pts)
			p.put();
		return a;
	}

	inline function sx(x:Float):Float
		return BOARD_X + x * S;

	inline function sy(y:Float):Float
		return BOARD_Y + y * S;

	/** Rebuild peg sprites when a new page (board) starts. */
	function syncPegs()
	{
		if (shownPage == game.page && pegTiles.length > 0)
			return;
		shownPage = game.page;
		for (t in pegTiles)
		{
			remove(t, true);
			t.destroy();
		}
		pegTiles = [];
		for (p in game.pegs)
		{
			var t = new Tile(game.pegR * S);
			t.setLetter(p.ch);
			t.centerAt(sx(p.x), sy(p.y));
			pegTiles.push(t);
			insert(members.indexOf(cannon), t);
		}
		lastGhostAngle = 99;
	}

	function drawGhost(t:Null<TraceResult>)
	{
		ghost.visible = t != null && t.pts.length > 1;
		if (!ghost.visible)
			return;
		ghost.pixels.fillRect(new Rectangle(0, 0, ghost.pixels.width, ghost.pixels.height), FlxColor.TRANSPARENT);
		var g = FlxSpriteUtil.flashGfx;
		g.clear();
		g.lineStyle(3, C_GHOST & 0xffffff, ((C_GHOST >>> 24) & 0xff) / 255);
		g.moveTo(t.pts[0].x * S, t.pts[0].y * S);
		for (i in 1...t.pts.length)
			g.lineTo(t.pts[i].x * S, t.pts[i].y * S);
		g.lineStyle(0, 0, 0);
		var end = t.pts[t.pts.length - 1];
		g.beginFill(C_GHOST & 0xffffff, 0.5);
		g.drawCircle(end.x * S, end.y * S, game.ballR * S);
		g.endFill();
		FlxSpriteUtil.updateSpriteGraphic(ghost, {smoothing: true});
		g.clear();
		ghost.dirty = true;
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);

		#if FLX_KEYBOARD
		if (FlxG.keys.justPressed.ESCAPE)
		{
			openPause();
			return;
		}
		#end

		var wx = (FlxG.mouse.x - BOARD_X) / S,
			wy = (FlxG.mouse.y - BOARD_Y) / S;
		var onBoard = wx >= 0 && wx <= game.W && wy >= 0 && wy <= game.H;
		var pressed = FlxG.mouse.justPressed;

		if (showingSummary)
		{
			if (pressed)
			{
				if (game.phase == Won || game.phase == Lost)
					FlxG.resetState();
				else
				{
					hideSummary();
					refresh();
				}
			}
			return;
		}

		switch (game.phase)
		{
			case Aim:
				// dragging only aims; letting go never fires
				if (pressed && onBoard)
					aiming = true;
				if (aiming && FlxG.mouse.pressed)
					angle = aimAt(wx, wy);
				if (!FlxG.mouse.pressed)
					aiming = false;
				updateNudge(elapsed, pressed);
				#if FLX_KEYBOARD
				if (FlxG.keys.pressed.LEFT)
					angle = clampAngle(angle - 0.4 * elapsed);
				if (FlxG.keys.pressed.RIGHT)
					angle = clampAngle(angle + 0.4 * elapsed);
				if (FlxG.keys.justPressed.SPACE)
					launch();
				#end
				if (pressed && !onBoard)
					handleButtons();
				if (game.phase == Aim && angle != lastGhostAngle)
				{
					lastGhostAngle = angle;
					drawGhost(game.preview(angle));
				}
				cannon.angle = -angle * 180 / Math.PI;

			case Fly:
				for (ev in game.update(elapsed))
					switch (ev)
					{
						case Collect(_, _, _):
							FlxG.camera.shake(0.002, 0.05);
							refresh();
						default:
					}
				if (game.phase == Fly)
				{
					ball.visible = true;
					ball.setPosition(sx(game.world.ball.x) - ball.width / 2, sy(game.world.ball.y) - ball.height / 2);
				}
				else
				{
					ball.visible = false;
					lastGhostAngle = 99;
					refresh();
				}

			case Pick:
				if (pressed)
					handleButtons();

			case Won | Lost:
				if (pressed)
					FlxG.resetState();
		}
	}

	/** Tap < or > to nudge the aim; hold to keep nudging. Left on screen is a smaller angle. */
	function updateNudge(elapsed:Float, pressed:Bool)
	{
		if (pressed)
		{
			nudgeDir = leftBtn.hit() ? -1 : rightBtn.hit() ? 1 : 0;
			nudgeHeld = 0;
			if (nudgeDir != 0)
				angle = clampAngle(angle + nudgeDir * NUDGE);
			return;
		}
		if (nudgeDir == 0)
			return;
		var btn = nudgeDir < 0 ? leftBtn : rightBtn;
		if (!FlxG.mouse.pressed || !btn.hit())
		{
			nudgeDir = 0;
			return;
		}
		var before = nudgeHeld;
		nudgeHeld += elapsed;
		if (nudgeHeld < NUDGE_DELAY)
			return;
		var ticks = Std.int((nudgeHeld - NUDGE_DELAY) / NUDGE_REPEAT) - Std.int(Math.max(0, before - NUDGE_DELAY) / NUDGE_REPEAT);
		if (before < NUDGE_DELAY)
			ticks++;
		if (ticks > 0)
			angle = clampAngle(angle + nudgeDir * NUDGE * ticks);
	}

	function aimAt(wx:Float, wy:Float):Float
	{
		var dy = Math.max(10, wy - game.cannonY);
		return clampAngle(Math.atan2(wx - game.cannonX, dy));
	}

	inline function clampAngle(a:Float):Float
		return Math.max(-1.4, Math.min(1.4, a));

	function launch()
	{
		if (game.launch(angle))
		{
			drawGhost(null);
			refresh();
		}
	}

	function handleButtons()
	{
		switch (game.phase)
		{
			case Aim:
				if (fireBtn.hit())
					launch();
				else if (doneBtn.visible && doneBtn.hit())
				{
					game.stopEarly();
					refresh();
				}

			case Pick:
				for (i in 0...tapeTiles.length)
					if (tapeTiles[i].visible && tapeTiles[i].hit())
					{
						game.toggle(i);
						refresh();
						return;
					}
				if (submitBtn.hit())
				{
					var c = game.current();
					var w = game.submit();
					status.text = w == null ? (c.word.length == 0 ? "Tap letters below to spell a word." : '${c.word.toUpperCase()} is not a word.') : '${w.word.toUpperCase()} for ${w.dmg}!';
					refresh(false);
				}
				else if (shuffleBtn.hit())
				{
					if (game.shuffle())
						status.text = game.shufflesLeft == 1 ? "Shuffled. 1 shuffle left." : 'Shuffled. ${game.shufflesLeft} shuffles left.';
					else
						status.text = "No shuffles left this round.";
					refresh(false);
				}
				else if (clearBtn.hit())
				{
					game.sel = [];
					refresh();
				}
				else if (finishBtn.hit())
				{
					var round = game.page + 1;
					var r = game.finish();
					showSummary(round, r.words, r.total);
					syncPegs();
					refresh();
				}

			default:
		}
	}

	function showSummary(round:Int, words:Array<RicochetWord>, total:Int)
	{
		showingSummary = true;
		summaryTitle.text = 'ROUND $round';
		summaryList.text = words.length == 0 ? "No words this round." : [for (w in words) '${w.word.toUpperCase()}   +${w.dmg}'].join("\n");
		summaryScore.text = '+$total';
		summaryHint.text = switch (game.phase)
		{
			case Won: 'You win with ${game.score}! Tap to play again.';
			case Lost: 'Out of rounds at ${game.score}/${game.target}. Tap to try again.';
			default: 'Score ${game.score}/${game.target}. Tap to start round ${game.page + 1}.';
		}
		for (o in [summaryBg, summaryTitle, summaryList, summaryScore, summaryHint])
			o.visible = true;
	}

	function hideSummary()
	{
		showingSummary = false;
		for (o in [summaryBg, summaryTitle, summaryList, summaryScore, summaryHint])
			o.visible = false;
	}

	function refresh(clearStatus = true)
	{
		var collect = game.phase == Aim || game.phase == Fly;
		var words = game.phase == Pick;
		hud.text = 'Score ${game.score}/${game.target}  Round ${Std.int(Math.min(game.page + 1, game.pages))}/${game.pages}  Shots ${game.ballsLeft}';
		// touched pegs dim while the ball is in flight, then vanish (the engine removes them)
		for (i in 0...pegTiles.length)
		{
			var spent = game.pegs[i].spent;
			pegTiles[i].visible = !(spent && game.phase != Fly);
			pegTiles[i].tint(spent ? C_PEG_SPENT : C_PEG);
		}
		for (i in 0...tapeTiles.length)
		{
			var t = tapeTiles[i];
			t.visible = i < game.tape.length;
			if (t.visible)
			{
				t.setLetter(game.tape[i].ch);
				t.tint(game.sel.indexOf(i) >= 0 ? C_TILE_SEL : C_TILE);
			}
		}
		var c = game.current();
		wordText.text = c.word.length == 0 ? "" : c.word.toUpperCase() + (c.valid ? '  +${c.dmg}' : "");
		wordText.color = c.valid ? C_OK : C_BAD;

		for (b in [leftBtn, fireBtn, rightBtn])
		{
			b.visible = collect;
			b.alpha = game.phase == Aim ? 1 : 0.4;
		}
		doneBtn.visible = collect;
		doneBtn.alpha = game.phase == Aim && game.tape.length >= game.minLen ? 1 : 0.4;
		for (b in [clearBtn, shuffleBtn, submitBtn, finishBtn])
			b.visible = words;
		submitBtn.alpha = c.valid ? 1 : 0.4;
		shuffleBtn.alpha = game.shufflesLeft > 0 && game.tape.length > 1 ? 1 : 0.4;
		var shufText = 'SHUFFLE\n${game.shufflesLeft} LEFT';
		if (shuffleBtn.label.text != shufText)
		{
			shuffleBtn.label.text = shufText;
			shuffleBtn.label.y = shuffleBtn.y + (64 - shuffleBtn.label.height) / 2;
		}

		wordsDim.visible = wordsText.visible = wordsTotal.visible = words;
		if (words)
		{
			wordsText.text = "WORDS THIS ROUND\n\n"
				+ (game.roundWords.length == 0 ? "(none yet)" : [for (w in game.roundWords) '${w.word.toUpperCase()}   +${w.dmg}'].join("\n"));
			wordsTotal.text = 'Round total ${game.roundScore}';
			drawGhost(null);
		}

		switch (game.phase)
		{
			case Won | Lost:
				drawGhost(null);
			case Aim if (clearStatus):
				status.text = "Drag to aim, nudge with < >, then FIRE.";
			case Fly if (clearStatus):
				status.text = "";
			case Pick if (clearStatus):
				var b = game.best();
				status.text = b != null ? 'Tap letters (left to right), then SUBMIT. Best: ${b.dmg}' : "No more words. Press FINISH.";
			default:
		}
	}

	function openPause()
	{
		this.subState = new PauseState(globalState != null ? globalState.controllerId : 0);
		this.subState.create();
		this.subState.closeCallback = () ->
		{
			this.subState = null;
		}
	}
}
