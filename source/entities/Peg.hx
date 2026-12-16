package entities;

import flixel.addons.nape.FlxNapeSprite;
import nape.callbacks.CbType;
import nape.phys.Body;
import nape.phys.BodyType;
import nape.shape.Circle;

/** A lettered peg: a static Nape circle. The first time the ball touches it, its letter is collected. */
class Peg extends FlxNapeSprite
{
	public static final CB_TYPE = new CbType();

	public var letter(default, null):String;

	/** Touched by the ball this shot. */
	public var spent:Bool = false;

	public function new(x:Float, y:Float, letter:String, points:Int, radius:Float, bounciness:Float)
	{
		super(x, y, null, false);
		this.letter = letter;
		LetterTile.drawTile(this, letter, points, radius);
		// Build the body fully before it enters the Space: static bodies can't gain shapes afterwards.
		var b = new Body(BodyType.STATIC);
		b.shapes.add(new Circle(radius));
		addPremadeBody(b);
		setBodyMaterial(bounciness, 0, 0, 1, 0);
		body.cbTypes.add(CB_TYPE);
		body.userData.peg = this;
		updatePhysObjects();
	}
}
