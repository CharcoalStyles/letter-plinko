package entities;

import flixel.FlxG;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import utils.Letters;

/**
 * The bar of collected letters under the board, in the order they were hit.
 * In the word phase, tapped tiles are selected; a word reads left to right.
 */
class Tape extends FlxTypedGroup<LetterTile>
{
	static inline var PER_ROW = 12;
	static inline var RADIUS = 19.0;
	static inline var STEP_X = 42.0;
	static inline var STEP_Y = 44.0;

	var x:Float;
	var y:Float;
	var letters:Letters;

	/** Tiles in tape order. (`members` is in the order they were added.) */
	public var tiles(default, null):Array<LetterTile> = [];

	public var selected(default, null):Array<LetterTile> = [];

	public function new(x:Float, y:Float, letters:Letters)
	{
		super();
		this.x = x;
		this.y = y;
		this.letters = letters;
	}

	/** The letters, left to right. */
	public function text():Array<String>
		return [for (t in tiles) t.letter];

	/** Tape positions of the selected tiles, sorted. */
	public function selectedIndexes():Array<Int>
	{
		var idx = [for (t in selected) tiles.indexOf(t)];
		idx.sort((a, b) -> a - b);
		return idx;
	}

	/** The selected letters as a word, read left to right. */
	public function selectedWord():String
		return [for (i in selectedIndexes()) tiles[i].letter].join("");

	public function push(letter:String)
	{
		var t = new LetterTile(letter, letters.points(letter), RADIUS);
		var p = slot(tiles.length);
		t.setPosition(p.x, p.y);
		t.scale.set(0.2, 0.2);
		FlxTween.tween(t.scale, {x: 1, y: 1}, 0.25, {ease: FlxEase.backOut});
		tiles.push(t);
		add(t);
	}

	/** The tile under the pointer, if any. */
	public function tileAtPointer():Null<LetterTile>
	{
		for (t in tiles)
			if (FlxG.mouse.overlaps(t))
				return t;
		return null;
	}

	public function toggle(t:LetterTile)
	{
		if (selected.remove(t))
			t.color = LetterTile.NORMAL;
		else
		{
			selected.push(t);
			t.color = LetterTile.SELECTED;
		}
	}

	public function clearSelection()
	{
		for (t in selected)
			t.color = LetterTile.NORMAL;
		selected = [];
	}

	/** Take the selected tiles off the tape; the rest slide together. */
	public function removeSelected()
	{
		for (t in selected)
		{
			tiles.remove(t);
			FlxTween.tween(t, {alpha: 0, "scale.x": 0.2, "scale.y": 0.2}, 0.2, {onComplete: _ -> remove(t, true).destroy()});
		}
		selected = [];
		layout();
	}

	public function shuffle()
	{
		clearSelection();
		var before = text().join("");
		var tries = 0;
		do
			FlxG.random.shuffle(tiles)
		while (text().join("") == before && ++tries < 10);
		layout();
	}

	/** Remove every tile (the round is over). */
	override public function clear()
	{
		for (t in members)
		{
			FlxTween.cancelTweensOf(t);
			t.destroy();
		}
		super.clear();
		tiles = [];
		selected = [];
	}

	function layout()
	{
		for (i in 0...tiles.length)
		{
			var p = slot(i);
			FlxTween.cancelTweensOf(tiles[i], ["x", "y"]);
			FlxTween.tween(tiles[i], {x: p.x, y: p.y}, 0.25, {ease: FlxEase.quadOut});
		}
	}

	function slot(i:Int):{x:Float, y:Float}
	{
		return {x: x + (i % PER_ROW) * STEP_X, y: y + Std.int(i / PER_ROW) * STEP_Y};
	}
}
