package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import openfl.geom.Rectangle;
import plinko.Dict;
import plinko.DropRack;
import plinko.Letters;
import plinko.Trace;
import states.subStates.PauseState;
import utils.GlobalState;
import words.WordList;

/**
 * Minimal playable Drop-rack screen on top of the ported engine.
 * Drag on the board to aim (the ghost path follows), release to drop the selected tile.
 * While a tile falls, tap the left or right half of the board to nudge it.
 * This is a functional test bed, not final art or UX.
 */
class PlayState extends FlxState
{
	static inline var BOARD_X = 18.0;
	static inline var BOARD_Y = 96.0;

	static inline var C_BG = 0xff14161c;
	static inline var C_BOARD = 0xff1e222b;
	static inline var C_PEG = 0xff8a93a6;
	static inline var C_WALL = 0xff5a6273;
	static inline var C_TILE = 0xfff2d492;
	static inline var C_TILE_SEL = 0xffffa040;
	static inline var C_GHOST = 0xaa6fd3ff;
	static inline var C_TEXT_DARK = 0xff1a1a1a;

	static var dict:Dict;

	var globalState:GlobalState;
	var game:DropRack;

	var board:FlxSprite;
	var ghost:FlxSprite;
	var ball:Tile;
	var slotTiles:Array<Tile> = [];
	var rackTiles:Array<Tile> = [];
	var hud:FlxText;
	var status:FlxText;
	var fireBtn:Button;
	var passBtn:Button;
	var ghostBtn:Button;

	var aimX:Float;
	var aiming = false;
	var lastGhostX = -1.0;
	var fullGhost = false;

	override public function create()
	{
		super.create();
		bgColor = C_BG;
		FlxG.mouse.visible = true;
		globalState = FlxG.plugins.get(GlobalState);

		if (dict == null)
			dict = new Dict(WordList.load().words);

		game = new DropRack(dict, {seed: Std.int(Date.now().getTime() / 1000) % 100000});
		aimX = game.W / 2;

		board = new FlxSprite(BOARD_X, BOARD_Y);
		board.makeGraphic(Std.int(game.W), Std.int(game.H), C_BOARD, true);
		drawBoard();
		add(board);

		ghost = new FlxSprite(BOARD_X, BOARD_Y);
		ghost.makeGraphic(Std.int(game.W), Std.int(game.H), FlxColor.TRANSPARENT, true);
		add(ghost);

		for (s in 0...game.slots)
		{
			var t = new Tile(game.ballR);
			t.visible = false;
			slotTiles.push(t);
			add(t);
		}

		ball = new Tile(game.ballR);
		ball.visible = false;
		add(ball);

		var rackY = BOARD_Y + game.H + 24;
		for (i in 0...game.rackSize)
		{
			var t = new Tile(28);
			t.x = BOARD_X + 8 + i * 70;
			t.y = rackY;
			rackTiles.push(t);
			add(t);
		}

		hud = new FlxText(BOARD_X, 14, game.W, "", 22);
		add(hud);
		status = new FlxText(BOARD_X, 52, game.W, "", 16);
		status.color = 0xffb8c0d0;
		add(status);

		var btnY = rackY + 80;
		fireBtn = new Button(BOARD_X, btnY, 200, 56, "FIRE");
		passBtn = new Button(BOARD_X + 216, btnY, 130, 56, "PASS");
		ghostBtn = new Button(BOARD_X + 362, btnY, 142, 56, "GHOST 3");
		add(fireBtn);
		add(passBtn);
		add(ghostBtn);

		refreshAll();
	}

	function drawBoard()
	{
		for (s in game.world.segs)
		{
			if (s.x1 == s.x2 && s.y1 == s.y2)
				FlxSpriteUtil.drawCircle(board, s.x1, s.y1, s.r, C_PEG);
			else
				FlxSpriteUtil.drawRect(board, s.x1 - s.r, s.y1, s.r * 2, s.y2 - s.y1, C_WALL);
		}
		FlxSpriteUtil.drawRect(board, 0, game.floorY, game.W, 2, C_WALL);
	}

	function drawGhost(t:Null<TraceResult>)
	{
		ghost.visible = t != null && t.pts.length > 1;
		if (ghost.visible)
		{
			ghost.pixels.fillRect(new Rectangle(0, 0, ghost.pixels.width, ghost.pixels.height), FlxColor.TRANSPARENT);
			var g = FlxSpriteUtil.flashGfx;
			g.clear();
			g.lineStyle(3, C_GHOST & 0xffffff, ((C_GHOST >>> 24) & 0xff) / 255);
			g.moveTo(t.pts[0].x, t.pts[0].y);
			for (i in 1...t.pts.length)
				g.lineTo(t.pts[i].x, t.pts[i].y);
			g.lineStyle(0, 0, 0);
			var end = t.pts[t.pts.length - 1];
			g.beginFill(C_GHOST & 0xffffff, 0.5);
			g.drawCircle(end.x, end.y, game.ballR);
			g.endFill();
			FlxSpriteUtil.updateSpriteGraphic(ghost, {smoothing: true});
			g.clear();
		}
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

		var mx = FlxG.mouse.x - BOARD_X, my = FlxG.mouse.y - BOARD_Y;
		var onBoard = mx >= 0 && mx <= game.W && my >= 0 && my <= game.H;

		switch (game.phase)
		{
			case Place:
				handleRackTap();
				if (FlxG.mouse.justPressed && onBoard)
					aiming = true;
				if (aiming)
					aimX = game.clampX(mx);
				#if FLX_KEYBOARD
				if (FlxG.keys.pressed.LEFT)
					aimX = game.clampX(aimX - 120 * elapsed);
				if (FlxG.keys.pressed.RIGHT)
					aimX = game.clampX(aimX + 120 * elapsed);
				if (FlxG.keys.justPressed.SPACE)
					dropTile();
				#end
				if (aiming && FlxG.mouse.justReleased)
				{
					aiming = false;
					if (onBoard)
						dropTile();
				}
				if (game.phase == Place)
				{
					if (aimX != lastGhostX && game.rack.length > 0)
					{
						lastGhostX = aimX;
						drawGhost(game.preview(aimX, fullGhost ? -1 : null));
					}
					ball.visible = game.rack.length > 0;
					ball.setLetter(game.rack[game.sel]);
					ball.centerAt(BOARD_X + aimX, BOARD_Y + game.dropY);
					ball.alpha = 0.6;
				}
				if (FlxG.mouse.justPressed && fireBtn.hit())
					onFire();
				else if (FlxG.mouse.justPressed && passBtn.hit())
					onPass();
				else if (FlxG.mouse.justPressed && ghostBtn.hit())
				{
					fullGhost = !fullGhost;
					ghostBtn.label.text = fullGhost ? "GHOST ALL" : "GHOST " + game.previewBounces;
					lastGhostX = -1;
				}

			case Fall:
				if (FlxG.mouse.justPressed && onBoard)
					nudge(mx < game.W / 2 ? -1 : 1);
				#if FLX_KEYBOARD
				if (FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A)
					nudge(-1);
				if (FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D)
					nudge(1);
				#end
				for (ev in game.update(elapsed))
					switch (ev)
					{
						case Landed(_, _, _):
							FlxG.camera.shake(0.003, 0.08);
						default:
					}
				ball.alpha = 1;
				ball.centerAt(BOARD_X + game.world.ball.x, BOARD_Y + game.world.ball.y);
				if (game.phase != Fall)
				{
					lastGhostX = -1;
					refreshAll();
				}

			case Won | Lost:
				if (FlxG.mouse.justPressed)
					FlxG.resetState();
		}
	}

	function handleRackTap()
	{
		if (!FlxG.mouse.justPressed)
			return;
		for (i in 0...rackTiles.length)
			if (rackTiles[i].visible && rackTiles[i].hit())
			{
				game.sel = i;
				refreshAll();
				return;
			}
	}

	function dropTile()
	{
		if (!game.drop(aimX))
			return;
		ball.setLetter(game.flying);
		drawGhost(fullGhost ? game.previewInFlight(-1) : null);
		refreshAll();
	}

	function nudge(dir:Int)
	{
		if (game.nudge(dir))
		{
			if (fullGhost)
				drawGhost(game.previewInFlight(-1));
			refreshAll();
		}
	}

	function onFire()
	{
		var w = game.fire();
		if (w == null)
			status.text = "No word in the slots yet.";
		else
			status.text = '${w.word.toUpperCase()} for ${w.dmg}!';
		lastGhostX = -1;
		refreshAll(false);
	}

	function onPass()
	{
		if (game.pass())
		{
			status.text = "Passed.";
			lastGhostX = -1;
			refreshAll(false);
		}
	}

	function refreshAll(clearStatus = true)
	{
		hud.text = 'Score ${game.score}/${game.target}   Page ${Std.int(Math.min(game.page + 1, game.pages))}/${game.pages}   Nudges ${game.nudgesLeft}';
		for (s in 0...game.slots)
		{
			var ch = game.row[s];
			slotTiles[s].visible = ch != null;
			if (ch != null)
			{
				slotTiles[s].setLetter(ch);
				slotTiles[s].centerAt(BOARD_X + (s + 0.5) * game.slotW, BOARD_Y + game.floorY - game.ballR);
			}
		}
		for (i in 0...rackTiles.length)
		{
			var t = rackTiles[i];
			t.visible = i < game.rack.length;
			if (t.visible)
			{
				t.setLetter(game.rack[i]);
				t.setSelected(i == game.sel);
			}
		}
		var b = game.best();
		switch (game.phase)
		{
			case Won:
				status.text = 'You win with ${game.score}! Tap to play again.';
				drawGhost(null);
				ball.visible = false;
			case Lost:
				status.text = 'Out of pages at ${game.score}. Tap to try again.';
				drawGhost(null);
				ball.visible = false;
			case Place if (clearStatus):
				status.text = b != null ? 'Fire for ${b.word.toUpperCase()} (${b.dmg})' : game.rack.length == 0 ? "Rack empty: fire or pass." : "Drag on the board to aim, release to drop.";
				if (game.rack.length == 0)
					drawGhost(null);
			case Fall:
				status.text = "Tap left/right side to nudge.";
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

/** A round letter tile with its value. */
class Tile extends FlxSpriteGroup
{
	var disc:FlxSprite;
	var letter:FlxText;
	var value:FlxText;
	var radius:Float;

	public function new(radius:Float)
	{
		super();
		this.radius = radius;
		var d = Std.int(Math.ceil(radius * 2));
		disc = new FlxSprite();
		disc.makeGraphic(d, d, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(disc, radius, radius, radius, FlxColor.WHITE);
		disc.color = 0xfff2d492;
		add(disc);
		letter = new FlxText(0, 0, d, "", Std.int(radius * 1.2));
		letter.alignment = CENTER;
		letter.color = 0xff1a1a1a;
		letter.y = radius - letter.height / 2;
		add(letter);
		value = new FlxText(radius * 1.05, radius * 1.15, radius, "", Std.int(Math.max(8, radius * 0.45)));
		value.color = 0xff1a1a1a;
		add(value);
	}

	public function setLetter(ch:Null<String>)
	{
		letter.text = ch == null ? "" : ch.toUpperCase();
		value.text = ch == null ? "" : Std.string(Letters.value(ch));
	}

	public function setSelected(on:Bool)
	{
		disc.color = on ? 0xffffa040 : 0xfff2d492;
	}

	public function centerAt(cx:Float, cy:Float)
	{
		x = cx - radius;
		y = cy - radius;
	}

	public function hit():Bool
	{
		var mx = FlxG.mouse.x, my = FlxG.mouse.y;
		var dx = mx - (x + radius), dy = my - (y + radius);
		return dx * dx + dy * dy <= radius * radius;
	}
}

class Button extends FlxSpriteGroup
{
	public var label:FlxText;

	var w:Float;
	var h:Float;

	public function new(x:Float, y:Float, w:Float, h:Float, text:String)
	{
		super(x, y);
		this.w = w;
		this.h = h;
		var bg = new FlxSprite();
		bg.makeGraphic(Std.int(w), Std.int(h), 0xff3a4252, true);
		add(bg);
		label = new FlxText(0, 0, w, text, 22);
		label.alignment = CENTER;
		label.y = (h - label.height) / 2;
		add(label);
	}

	public function hit():Bool
	{
		var mx = FlxG.mouse.x, my = FlxG.mouse.y;
		return mx >= x && mx <= x + w && my >= y && my <= y + h;
	}
}
