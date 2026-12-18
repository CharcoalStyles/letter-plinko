package entities;

import flixel.addons.nape.FlxNapeSprite;
import flixel.tweens.FlxTween;
import nape.callbacks.CbType;
import nape.phys.Body;
import nape.phys.BodyType;
import nape.shape.Circle;
import utils.Specials;

/** A lettered peg: a static Nape circle. The first time the ball touches it, its letter is collected. */
class Peg extends FlxNapeSprite
{
	public static final CB_TYPE = new CbType();

	/** "" for a bumper. */
	public var letter(default, null):String;

	public var kind(default, null):PegKind;

	var radius:Float;

	/** Touched by the ball this shot. */
	public var spent:Bool = false;

	public function new(x:Float, y:Float, letter:String, points:Int, radius:Float, bounciness:Float, kind:PegKind)
	{
		super(x, y, null, false);
		this.radius = radius;
		redraw(letter, points, kind);
		// Build the body fully before it enters the Space: static bodies can't gain shapes afterwards.
		var b = new Body(BodyType.STATIC);
		b.shapes.add(new Circle(radius));
		addPremadeBody(b);
		setBodyMaterial(bounciness, 0, 0, 1, 0);
		body.cbTypes.add(CB_TYPE);
		body.userData.peg = this;
		updatePhysObjects();
	}

	/** Gives the peg a new letter or kind (consumables do this). Its body is unchanged. */
	public function redraw(letter:String, points:Int, kind:PegKind)
	{
		this.letter = letter;
		this.kind = kind;
		LetterTile.drawTile(this, letter, points, radius, kind, false);
	}

	/** Stops its tweens too, so none finish on a destroyed peg. */
	override public function destroy()
	{
		FlxTween.cancelTweensOf(this);
		FlxTween.cancelTweensOf(scale);
		super.destroy();
	}
}
