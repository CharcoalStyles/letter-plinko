package entities;

import flixel.addons.nape.FlxNapeSpace;
import flixel.addons.nape.FlxNapeSprite;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import nape.callbacks.CbType;
import nape.geom.Vec2;
import nape.phys.Body;
import nape.phys.BodyType;
import nape.phys.Material;
import nape.shape.Circle;
import utils.Rules;

/** The shot. Lives in `FlxNapeSpace` while it flies; killed (out of the space) otherwise. */
class Ball extends FlxNapeSprite
{
	public static final CB_TYPE = new CbType();

	/** Set before making a `Ball` (the Heavy Ball relic makes it bigger). */
	public static var radius = Rules.BALL_RADIUS;

	public function new()
	{
		super(0, 0, null, false, false);
		var r = radius;
		makeGraphic(Math.ceil(r * 2), Math.ceil(r * 2), FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(this, r, r, r, FlxColor.WHITE);
		kill();
	}

	/**
	 * A fresh ball body. The aim guide simulates the shot with one of these, and `fire()`
	 * uses another, so the guide matches the real shot step for step.
	 */
	public static function makeBody(x:Float, y:Float, angle:Float):Body
	{
		var b = new Body(BodyType.DYNAMIC, Vec2.weak(x, y));
		b.shapes.add(new Circle(radius, null, new Material(Rules.BOUNCINESS, 0, 0, 1, 0)));
		b.cbTypes.add(CB_TYPE);
		b.isBullet = true;
		b.velocity.setxy(Math.sin(angle) * Rules.shotSpeed(), Math.cos(angle) * Rules.shotSpeed());
		return b;
	}

	/** Seconds since the stuck check last looked, and where the ball was then. */
	public var stuckTimer = 0.0;

	public var stuckX = 0.0;
	public var stuckY = 0.0;

	/** Launch from (x, y) with velocity (vx, vy). Used for split balls. */
	public function launch(x:Float, y:Float, vx:Float, vy:Float)
	{
		revive();
		centerOffsets(false);
		body = makeBody(x, y, 0);
		body.velocity.setxy(vx, vy);
		body.space = FlxNapeSpace.space;
		stuckTimer = 0;
		stuckX = x;
		stuckY = y;
		updatePhysObjects();
	}

	/** Launch from (x, y); `angle` is in radians, 0 is straight down, positive is to the right. */
	public function fire(x:Float, y:Float, angle:Float)
	{
		revive();
		centerOffsets(false);
		body = makeBody(x, y, angle);
		body.space = FlxNapeSpace.space;
		stuckTimer = 0;
		stuckX = x;
		stuckY = y;
		updatePhysObjects();
	}

	override public function kill()
	{
		super.kill();
		body = null;
	}
}
