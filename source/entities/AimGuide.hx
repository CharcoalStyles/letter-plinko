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
 *
 * While the aim is changing the dots sit still. Once it has stayed put for `Rules.GUIDE_DELAY`
 * seconds, the dots start flowing along the path, easing up to `Rules.GUIDE_SPEED` times the
 * real shot's speed over `Rules.GUIDE_RAMP` seconds.
 */
class AimGuide extends FlxGroup
{
	static inline var COLOR:FlxColor = 0xff6fd3ff;

	/** A dot every this many physics steps. */
	static inline var DOT_EVERY = 3;

	static inline var MAX_STEPS = 1200;

	/** Peg hits shown before the guide stops. */
	public var bounces = Rules.PREVIEW_BOUNCES;

	var dots = new FlxTypedGroup<FlxSprite>();
	var endMarker:FlxSprite;

	/** Below this the ball has left the board. */
	var floorY:Float;

	/** The simulated ball's position after each physics step, as x, y pairs. */
	var path:Array<Float> = [];

	/** Seconds since the path last changed. */
	var still = 0.0;

	/** How far the dots have flowed along the path, in physics steps (wraps at `DOT_EVERY`). */
	var flow = 0.0;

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
		endMarker.kill();
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		if (!endMarker.alive || path.length < 4)
			return;
		still += elapsed;
		if (still < Rules.GUIDE_DELAY)
			return;
		// ease in from stopped to full flow speed
		var ramp = Math.min(1, (still - Rules.GUIDE_DELAY) / Rules.GUIDE_RAMP);
		var speed = Rules.GUIDE_SPEED * ramp * ramp;
		// the real ball moves one physics step per FlxG.elapsed
		flow = (flow + speed * elapsed / FlxG.elapsed) % DOT_EVERY;
		placeDots();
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

		path = [ball.position.x, ball.position.y];
		var steps = 0;
		while (hits <= bounces && steps < MAX_STEPS && ball.position.y < floorY)
		{
			space.step(FlxG.elapsed, FlxNapeSpace.velocityIterations, FlxNapeSpace.positionIterations);
			steps++;
			path.push(ball.position.x);
			path.push(ball.position.y);
		}
		space.clear();
		placeDots();
		endMarker.revive();
		endMarker.setPosition(ball.position.x - endMarker.width / 2, ball.position.y - endMarker.height / 2);
	}

	public function hide()
	{
		dots.killMembers();
		endMarker.kill();
		still = 0;
		flow = 0;
	}

	/** One dot every `DOT_EVERY` steps along the path, shifted `flow` steps on. */
	function placeDots()
	{
		dots.killMembers();
		var last = path.length / 2 - 1;
		var t = DOT_EVERY + flow;
		while (t < last)
		{
			var i = Std.int(t);
			var f = t - i;
			dot(path[i * 2] + (path[i * 2 + 2] - path[i * 2]) * f, path[i * 2 + 1] + (path[i * 2 + 3] - path[i * 2 + 1]) * f);
			t += DOT_EVERY;
		}
	}

	function dot(x:Float, y:Float)
	{
		var d = dots.recycle(FlxSprite, () -> new FlxSprite().makeGraphic(4, 4, COLOR));
		d.setPosition(x - 2, y - 2);
		d.alpha = 0.7;
	}
}
