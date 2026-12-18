package entities;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.nape.FlxNapeSpace;
import flixel.group.FlxGroup;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import nape.callbacks.CbEvent;
import nape.callbacks.InteractionListener;
import nape.callbacks.InteractionType;
import nape.space.Space;
import utils.Rules;

/**
 * The dotted ghost path. It copies the board's static bodies into a scratch Nape space and
 * flies a ball through it with the same step size as `FlxNapeSpace`, so the dots are exactly
 * where the real shot will go, up to `Rules.PREVIEW_BOUNCES` peg hits.
 */
class AimGuide extends FlxGroup
{
	static inline var COLOR:FlxColor = 0xff6fd3ff;

	/** Put a dot every this many physics steps. */
	static inline var DOT_EVERY = 3;

	static inline var MAX_STEPS = 1200;

	/** Peg hits shown before the guide stops. */
	public var bounces = Rules.PREVIEW_BOUNCES;

	var dots = new FlxTypedGroup<FlxSprite>();
	var endMarker:FlxSprite;

	/** Below this the ball has left the board. */
	var floorY:Float;

	public function new(floorY:Float)
	{
		super();
		this.floorY = floorY;
		add(dots);
		var r = Ball.radius;
		endMarker = new FlxSprite();
		endMarker.makeGraphic(Math.ceil(r * 2), Math.ceil(r * 2), FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(endMarker, r, r, r, COLOR);
		endMarker.alpha = 0.5;
		add(endMarker);
	}

	public function show(x:Float, y:Float, angle:Float)
	{
		hide();
		var space = new Space(FlxNapeSpace.space.gravity);
		for (b in FlxNapeSpace.space.bodies)
			if (b.isStatic())
				b.copy().space = space;
		var hits = 0;
		space.listeners.add(new InteractionListener(CbEvent.BEGIN, InteractionType.COLLISION, Ball.CB_TYPE, Peg.CB_TYPE, _ -> hits++));
		var ball = Ball.makeBody(x, y, angle);
		ball.space = space;

		var steps = 0;
		while (hits <= bounces && steps < MAX_STEPS && ball.position.y < floorY)
		{
			space.step(FlxG.elapsed, FlxNapeSpace.velocityIterations, FlxNapeSpace.positionIterations);
			steps++;
			if (steps % DOT_EVERY == 0)
				dot(ball.position.x, ball.position.y);
		}
		endMarker.revive();
		endMarker.setPosition(ball.position.x - endMarker.width / 2, ball.position.y - endMarker.height / 2);
		space.clear();
	}

	public function hide()
	{
		dots.killMembers();
		endMarker.kill();
	}

	function dot(x:Float, y:Float)
	{
		var d = dots.recycle(FlxSprite, () -> new FlxSprite().makeGraphic(4, 4, COLOR));
		d.setPosition(x - 2, y - 2);
		d.alpha = 0.7;
	}
}
