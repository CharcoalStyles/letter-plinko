package entities;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import utils.Colors;
import utils.Letters;
import utils.Specials;

/**
 * The box that pops up when you tap a peg: a big copy of its tile, its letter and points, and
 * what it does if it's special. Tap anywhere (or start aiming) to close it.
 */
class PegInfo extends FlxSpriteGroup
{
	static inline var W = 300.0;
	static inline var PAD = 14.0;

	/** The tile is drawn at this radius and shown at `TILE_ZOOM` times. */
	static inline var TILE_DRAW_R = 15.0;

	static inline var TILE_ZOOM = 2;
	static inline var TILE_R = TILE_DRAW_R * TILE_ZOOM;

	var bg:FlxSprite;
	var tile:FlxSprite;
	var title:Label;
	var about:Label;

	/** The board, which the box stays inside. */
	var bx:Float;

	var by:Float;
	var bw:Float;
	var bh:Float;

	public function new(boardX:Float, boardY:Float, boardW:Float, boardH:Float)
	{
		super();
		bx = boardX;
		by = boardY;
		bw = boardW;
		bh = boardH;
		add(bg = new FlxSprite());
		add(title = new Label(0, 0, W - PAD * 3 - TILE_R * 2, "", 20));
		add(about = new Label(0, 0, W - PAD * 3 - TILE_R * 2, "", 16, Colors.DIM));
		kill();
	}

	/** Shows the box for `peg`, beside it, inside the board. */
	public function showFor(peg:Peg, letters:Letters)
	{
		FlxTween.cancelTweensOf(this);
		if (tile != null)
		{
			remove(tile, true);
			tile.destroy();
		}
		var info = Specials.info(peg.kind);
		var pts = peg.letter == "" ? 0 : letters.points(peg.letter);
		// just the letter, like the peg: the text beside it says the rest
		tile = new FlxSprite();
		LetterTile.drawTile(tile, peg.letter, pts, TILE_DRAW_R, peg.kind, false);
		if (peg.letter == "")
			title.text = info.name;
		else
		{
			title.text = 'Letter ${peg.letter.toUpperCase()}   $pts pt${pts == 1 ? "" : "s"}';
			if (info != null)
				title.text += '\n${info.name}';
		}
		about.text = info == null ? "A plain letter peg." : info.about;
		if (peg.spent)
			about.text += " Already collected.";

		var textH = title.height + 6 + about.height;
		var h = Math.max(TILE_R * 2, textH) + PAD * 2;
		bg.makeGraphic(Std.int(W), Std.int(h), FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(bg, 1, 1, W - 2, h - 2, 16, 16, 0xf0262b36, {thickness: 2, color: Specials.color(peg.kind)});

		// beside the peg if it fits, otherwise flipped to the other side; above it if near the bottom
		var px = peg.body.position.x, py = peg.body.position.y;
		var x = px + 24;
		if (x + W > bx + bw)
			x = px - 24 - W;
		x = Math.max(bx + 4, Math.min(x, bx + bw - W - 4));
		var y = py - h / 2;
		y = Math.max(by + 4, Math.min(y, by + bh - h - 4));

		revive();
		add(tile);
		bg.setPosition(x, y);
		tile.scale.set(TILE_ZOOM, TILE_ZOOM);
		tile.setPosition(x + PAD + TILE_R - TILE_DRAW_R, y + h / 2 - TILE_DRAW_R);
		title.setPosition(x + PAD * 2 + TILE_R * 2, y + h / 2 - textH / 2);
		about.setPosition(title.x, title.y + title.height + 6);

		alpha = 0;
		FlxTween.tween(this, {alpha: 1}, 0.12);
	}

	public function close()
	{
		if (!alive)
			return;
		FlxTween.cancelTweensOf(this);
		kill();
	}
}
