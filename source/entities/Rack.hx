package entities;

import flixel.FlxG;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import utils.Letters;
import utils.Specials;

/**
 * The letters collected this round, under the board. In the word phase, tap tiles in any
 * order to spell a word: the word is the selected tiles in the order they were tapped.
 */
class Rack extends FlxTypedGroup<LetterTile>
{
	static inline var PER_ROW = 12;
	static inline var RADIUS = 19.0;
	static inline var STEP_X = 42.0;
	static inline var STEP_Y = 44.0;

	var x:Float;
	var y:Float;
	var letters:Letters;

	/** Tiles in rack order. (`members` is in the order they were added.) */
	public var tiles(default, null):Array<LetterTile> = [];

	/** Selected tiles, in the order they were tapped. */
	public var selected(default, null):Array<LetterTile> = [];

	public function new(x:Float, y:Float, letters:Letters)
	{
		super();
		this.x = x;
		this.y = y;
		this.letters = letters;
	}

	/** The rack's letters, in order. */
	public function text():String
		return [for (t in tiles) t.letter].join("");

	/** What the selected tiles do to the word's score, in tap order. */
	public function selectedMods():Array<TileMods>
		return [for (t in selected) t.mods];

	/** The selected letters as a word, in tap order. */
	public function selectedWord():String
		return [for (t in selected) t.letter].join("");

	public function push(letter:String, kind:PegKind, shot:Int)
	{
		var t = new LetterTile(letter, letters.points(letter), RADIUS, kind);
		t.shot = shot;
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

	/** Tapping an unselected tile adds it to the end of the word; tapping a selected one takes it out. */
	public function toggle(t:LetterTile)
	{
		if (selected.remove(t))
			t.color = t.baseColor;
		else
		{
			selected.push(t);
			t.color = LetterTile.SELECTED;
		}
		FlxTween.cancelTweensOf(t.scale);
		t.scale.set(1.2, 1.2);
		FlxTween.tween(t.scale, {x: 1, y: 1}, 0.15, {ease: FlxEase.quadOut});
	}

	public function clearSelection()
	{
		for (t in selected)
			t.color = t.baseColor;
		selected = [];
	}

	/** Take the selected tiles off the rack; the rest slide together. */
	public function removeSelected()
	{
		for (t in selected)
		{
			tiles.remove(t);
			FlxTween.cancelTweensOf(t.scale);
			FlxTween.tween(t, {alpha: 0, "scale.x": 0.2, "scale.y": 0.2}, 0.2, {onComplete: _ -> remove(t, true).destroy()});
		}
		selected = [];
		layout();
	}

	/** Mix the rack up to help spot words. The word being built is kept. */
	public function shuffle()
	{
		var before = text();
		var tries = 0;
		do
			FlxG.random.shuffle(tiles)
		while (text() == before && ++tries < 10);
		layout();
	}

	/** Remove every tile (the round is over). */
	override public function clear()
	{
		for (t in members)
		{
			FlxTween.cancelTweensOf(t);
			FlxTween.cancelTweensOf(t.scale);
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
