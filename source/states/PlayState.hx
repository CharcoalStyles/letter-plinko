package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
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
 * Playable Ricochet screen (mode A): aim the cannon, bounce a ball through lettered pegs,
 * and the first touch of each peg adds its letter to the tape. Touched pegs are cleared
 * from the board when the ball finishes. Tap tape letters (in order)
 * to spell a word, then FIRE. Functional test bed, not final art or UX.
 *
 * Drag on the board to aim (the ghost path follows), release to fire the ball.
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
	var fireBtn:Button;
	var doneBtn:Button;
	var passBtn:Button;
	var ghostBtn:Button;

	var angle = 0.0;
	var aiming = false;
	var lastGhostAngle = 99.0;
	var fullGhost = false;
	var shownPage = -1;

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

		var btnY = tapeY + 128;
		fireBtn = new Button(BOARD_X, btnY, 150, 52, "FIRE");
		doneBtn = new Button(BOARD_X + 160, btnY, 110, 52, "DONE");
		passBtn = new Button(BOARD_X + 280, btnY, 100, 52, "PASS");
		ghostBtn = new Button(BOARD_X + 390, btnY, 114, 52, "GHOST " + game.previewBounces);
		add(fireBtn);
		add(doneBtn);
		add(passBtn);
		add(ghostBtn);

		syncPegs();
		refresh();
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

		var wx = (FlxG.mouse.x - BOARD_X) / S, wy = (FlxG.mouse.y - BOARD_Y) / S;
		var onBoard = wx >= 0 && wx <= game.W && wy >= 0 && wy <= game.H;
		var pressed = FlxG.mouse.justPressed;

		switch (game.phase)
		{
			case Aim:
				if (pressed && onBoard)
					aiming = true;
				if (aiming)
					angle = aimAt(wx, wy);
				#if FLX_KEYBOARD
				if (FlxG.keys.pressed.LEFT)
					angle = clampAngle(angle + 0.8 * elapsed);
				if (FlxG.keys.pressed.RIGHT)
					angle = clampAngle(angle - 0.8 * elapsed);
				if (FlxG.keys.justPressed.SPACE)
					launch();
				#end
				if (aiming && FlxG.mouse.justReleased)
				{
					aiming = false;
					if (onBoard)
						launch();
				}
				if (game.phase == Aim && angle != lastGhostAngle)
				{
					lastGhostAngle = angle;
					drawGhost(game.preview(angle, fullGhost ? -1 : null));
				}
				cannon.angle = -angle * 180 / Math.PI;
				if (pressed && !onBoard)
					handleButtons();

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
		for (i in 0...tapeTiles.length)
			if (tapeTiles[i].visible && tapeTiles[i].hit())
			{
				game.toggle(i);
				refresh();
				return;
			}
		if (fireBtn.hit())
		{
			var c = game.current();
			var w = game.fire();
			status.text = w == null ? (c.word.length == 0 ? "Tap letters below to spell a word." : '${c.word.toUpperCase()} is not a word.') : '${w.word.toUpperCase()} for ${w.dmg}!';
			syncPegs();
			refresh(false);
		}
		else if (doneBtn.hit())
		{
			game.stopEarly();
			refresh();
		}
		else if (passBtn.hit())
		{
			game.pass();
			status.text = "Passed.";
			syncPegs();
			refresh(false);
		}
		else if (ghostBtn.hit())
		{
			fullGhost = !fullGhost;
			ghostBtn.label.text = fullGhost ? "GHOST ALL" : "GHOST " + game.previewBounces;
			lastGhostAngle = 99;
		}
	}

	function refresh(clearStatus = true)
	{
		hud.text = 'Score ${game.score}/${game.target}  Page ${Std.int(Math.min(game.page + 1, game.pages))}/${game.pages}  Balls ${game.ballsLeft}';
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
		doneBtn.visible = game.phase == Aim && game.tape.length >= game.minLen;
		switch (game.phase)
		{
			case Won:
				status.text = 'You win with ${game.score}! Tap to play again.';
				drawGhost(null);
			case Lost:
				status.text = 'Out of pages at ${game.score}. Tap to try again.';
				drawGhost(null);
			case Aim if (clearStatus):
				status.text = "Drag on the board to aim, release to fire.";
			case Fly if (clearStatus):
				status.text = "";
			case Pick if (clearStatus):
				var b = game.best();
				status.text = "Tap letters in order, then FIRE." + (b != null ? ' (best: ${b.dmg})' : " No word possible: PASS.");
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
