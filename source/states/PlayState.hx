package states;

import entities.AimGuide;
import entities.Ball;
import entities.BigButton;
import entities.LetterTile;
import entities.Peg;
import entities.Tape;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.addons.nape.FlxNapeSpace;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import nape.callbacks.CbEvent;
import nape.callbacks.InteractionCallback;
import nape.callbacks.InteractionListener;
import nape.callbacks.InteractionType;
import nape.geom.Vec2;
import nape.phys.Body;
import nape.phys.BodyType;
import nape.phys.Material;
import nape.shape.Polygon;
import states.subStates.PauseState;
import states.subStates.RoundSummarySubState;
import states.subStates.WordSubState;
import states.subStates.WordSubState.PlayedWord;
import utils.GlobalState;
import utils.Letters;
import utils.Rules;

enum Play_State
{
	/** Collect phase: drag or nudge to aim, then FIRE. */
	Aim;

	/** Collect phase: the ball is in the air. */
	Flying;

	/** Word phase: the board is locked and `WordSubState` is open. */
	Words;
}

/**
 * Ricochet. Each round is a collect phase (shoot the ball through lettered pegs; the first
 * touch of each peg adds its letter to the tape, and touched pegs vanish after the shot)
 * and then a word phase (`WordSubState`). The round's score is shown by `RoundSummarySubState`.
 */
class PlayState extends FlxState
{
	public static inline var BOARD_X = 18.0;
	public static inline var BOARD_Y = 96.0;
	public static inline var BOARD_W = 504.0;
	public static inline var BOARD_H = 594.0;

	static inline var CANNON_X = BOARD_X + BOARD_W / 2;
	static inline var CANNON_Y = BOARD_Y + 23.0;

	public static inline var C_DIM:FlxColor = 0xffb8c0d0;

	var globalState:GlobalState;
	var letters:Letters;

	var currentState:Play_State;

	var pegs:FlxTypedGroup<Peg>;
	var ball:Ball;
	var cannon:FlxSprite;
	var aimGuide:AimGuide;

	public var tape(default, null):Tape;

	var hud:FlxText;

	public var status(default, null):FlxText;

	var leftButton:BigButton;
	var fireButton:BigButton;
	var rightButton:BigButton;
	var doneButton:BigButton;

	var score = 0;
	var round = 1;
	var shotsLeft = 0;

	/** Cannon angle in radians: 0 is straight down, positive is to the right. */
	var aim = 0.0;

	var dragging = false;
	var guideAim = Math.NaN;
	var nudgeHeld = 0.0;

	var flightTime = 0.0;
	var stuckTimer = 0.0;
	var stuckFrom = FlxPoint.get();

	override public function create()
	{
		super.create();
		bgColor = 0xff14161c;
		FlxG.mouse.visible = true;
		globalState = FlxG.plugins.get(GlobalState);
		letters = globalState.letters;

		FlxNapeSpace.init();
		FlxNapeSpace.space.gravity.setxy(0, Rules.GRAVITY);
		FlxNapeSpace.space.listeners.add(new InteractionListener(CbEvent.BEGIN, InteractionType.COLLISION, Ball.CB_TYPE, Peg.CB_TYPE, onPegHit));
		createWalls();

		var board = new FlxSprite(BOARD_X, BOARD_Y);
		board.makeGraphic(Std.int(BOARD_W), Std.int(BOARD_H), 0xff1e222b);
		add(board);

		add(pegs = new FlxTypedGroup<Peg>());
		add(aimGuide = new AimGuide(BOARD_Y + BOARD_H));

		cannon = new FlxSprite();
		cannon.makeGraphic(34, 34, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(cannon, 17, 17, 17, 0xff3a4252);
		FlxSpriteUtil.drawRect(cannon, 13, 17, 8, 17, 0xff8a93a6);
		cannon.setPosition(CANNON_X - 17, CANNON_Y - 17);
		add(cannon);

		add(ball = new Ball());

		var tapeY = BOARD_Y + BOARD_H + 14;
		add(tape = new Tape(BOARD_X + 2, tapeY + 1, letters));

		hud = new FlxText(BOARD_X, 14, BOARD_W, "", 22);
		add(hud);
		status = new FlxText(BOARD_X, 52, BOARD_W, "", 16);
		status.color = C_DIM;
		add(status);

		var w = (BOARD_W - 12 * 3) / 4, h = 64.0, y = tapeY + 128;
		add(leftButton = new BigButton(BOARD_X, y, w, h, "<", null, 34));
		add(fireButton = new BigButton(BOARD_X + (w + 12), y, w, h, "FIRE", fire));
		add(rightButton = new BigButton(BOARD_X + (w + 12) * 2, y, w, h, ">", null, 34));
		add(doneButton = new BigButton(BOARD_X + (w + 12) * 3, y, w, h, "DONE", startWords));
		leftButton.onDown.callback = () -> nudge(-1);
		rightButton.onDown.callback = () -> nudge(1);

		startRound();
	}

	/** Static left and right walls the ball bounces off. The bottom is open. */
	function createWalls()
	{
		var walls = new Body(BodyType.STATIC);
		var material = new Material(Rules.BOUNCINESS, 0, 0, 1, 0);
		walls.shapes.add(new Polygon(Polygon.rect(BOARD_X - 50, BOARD_Y - 1000, 50, BOARD_H + 2000), material));
		walls.shapes.add(new Polygon(Polygon.rect(BOARD_X + BOARD_W, BOARD_Y - 1000, 50, BOARD_H + 2000), material));
		walls.space = FlxNapeSpace.space;
	}

	/** A fresh board of randomly placed lettered pegs, an empty tape and a full set of shots. */
	function startRound()
	{
		for (p in pegs)
			p.destroy();
		pegs.clear();
		tape.clear();

		var weights = letters.weights(Rules.VOWEL_BOOST);
		var tries = 0;
		while (pegs.length < Rules.PEG_COUNT && tries++ < 4000)
		{
			var x = FlxG.random.float(BOARD_X + 36, BOARD_X + BOARD_W - 36);
			var y = FlxG.random.float(BOARD_Y + 108, BOARD_Y + BOARD_H - 99);
			var crowded = false;
			for (p in pegs)
				if (Vec2.distance(p.body.position, Vec2.weak(x, y)) <= Rules.PEG_SPACING)
					crowded = true;
			if (crowded)
				continue;
			var ch = letters.alphabet[FlxG.random.weightedPick(weights)];
			pegs.add(new Peg(x, y, ch, letters.points(ch), Rules.PEG_RADIUS, Rules.BOUNCINESS));
		}

		shotsLeft = Rules.SHOTS_PER_ROUND;
		setState(Aim);
	}

	function setState(s:Play_State)
	{
		currentState = s;
		guideAim = Math.NaN;
		for (b in [leftButton, fireButton, rightButton, doneButton])
			b.visible = s != Words;
		for (b in [leftButton, fireButton, rightButton])
			b.enabled = s == Aim;
		doneButton.enabled = s == Aim && tape.tiles.length >= Rules.MIN_WORD_LENGTH;
		if (s != Aim)
			aimGuide.hide();
		status.text = switch (s)
		{
			case Aim: "Drag to aim, nudge with < >, then FIRE.";
			case Flying: "";
			case Words: status.text;
		}
		updateHud();
	}

	function updateHud()
	{
		hud.text = 'Score $score/${Rules.TARGET}  Round $round/${Rules.ROUNDS}  Shots $shotsLeft';
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ESCAPE)
		{
			openPause();
			return;
		}

		switch (currentState)
		{
			case Aim:
				updateAim(elapsed);
			case Flying:
				updateFlight(elapsed);
			case Words:
		}
	}

	function updateAim(elapsed:Float)
	{
		// dragging on the board only aims; FIRE shoots
		if (FlxG.mouse.justPressed && FlxRect.weak(BOARD_X, BOARD_Y, BOARD_W, BOARD_H).containsXY(FlxG.mouse.x, FlxG.mouse.y))
			dragging = true;
		if (!FlxG.mouse.pressed)
			dragging = false;
		if (dragging)
		{
			var dy = Math.max(10, FlxG.mouse.y - CANNON_Y);
			aim = clampAim(Math.atan2(FlxG.mouse.x - CANNON_X, dy));
		}

		// hold a nudge button to keep nudging
		var held = leftButton.pressed ? -1 : rightButton.pressed ? 1 : 0;
		if (held != 0)
		{
			var before = nudgeHeld;
			nudgeHeld += elapsed;
			var ticks = repeats(nudgeHeld) - repeats(before);
			if (ticks > 0)
				aim = clampAim(aim + held * Rules.NUDGE * ticks);
		}

		if (FlxG.keys.pressed.LEFT)
			aim = clampAim(aim - 0.4 * elapsed);
		if (FlxG.keys.pressed.RIGHT)
			aim = clampAim(aim + 0.4 * elapsed);
		if (FlxG.keys.justPressed.SPACE)
			fire();

		if (aim != guideAim)
		{
			guideAim = aim;
			aimGuide.show(CANNON_X, CANNON_Y, aim);
		}
		cannon.angle = -aim * 180 / Math.PI;
	}

	/** Nudges a held button has made after `t` seconds (not counting the first tap). */
	static function repeats(t:Float):Int
	{
		return t < Rules.NUDGE_DELAY ? 0 : 1 + Std.int((t - Rules.NUDGE_DELAY) / Rules.NUDGE_REPEAT);
	}

	function nudge(dir:Int)
	{
		nudgeHeld = 0;
		if (currentState == Aim)
			aim = clampAim(aim + dir * Rules.NUDGE);
	}

	static inline function clampAim(a:Float):Float
		return FlxMath.bound(a, -Rules.MAX_AIM, Rules.MAX_AIM);

	function fire()
	{
		if (currentState != Aim)
			return;
		ball.fire(CANNON_X, CANNON_Y, aim);
		flightTime = stuckTimer = 0;
		stuckFrom.set(CANNON_X, CANNON_Y);
		setState(Flying);
	}

	function onPegHit(cb:InteractionCallback)
	{
		var peg:Peg = cb.int2.castBody.userData.peg;
		if (peg.spent)
			return;
		peg.spent = true;
		peg.color = LetterTile.SPENT;
		tape.push(peg.letter);
		FlxG.camera.shake(0.002, 0.05);
	}

	function updateFlight(elapsed:Float)
	{
		var at = ball.body.position;
		flightTime += elapsed;
		stuckTimer += elapsed;
		// kick the ball if it has balanced on a peg
		if (stuckTimer > 1)
		{
			if (FlxMath.distanceToPoint(ball, stuckFrom) < 6)
				ball.body.velocity.setxy(ball.body.velocity.x + FlxG.random.sign() * 90, ball.body.velocity.y - 60);
			stuckFrom.set(at.x, at.y);
			stuckTimer = 0;
		}
		if (at.y > BOARD_Y + BOARD_H + Rules.BALL_RADIUS || at.y < BOARD_Y - 200 || flightTime > 25)
			endShot();
	}

	/** The ball has left the board: clear the touched pegs and go on to the next shot or the word phase. */
	function endShot()
	{
		ball.kill();
		for (p in pegs)
			if (p.spent && p.physicsEnabled)
			{
				p.physicsEnabled = false;
				FlxTween.tween(p, {alpha: 0}, 0.3, {onComplete: _ -> p.kill()});
			}
		shotsLeft--;
		if (shotsLeft > 0)
			setState(Aim);
		else
			startWords();
	}

	function startWords()
	{
		if (currentState == Words || (currentState == Aim && tape.tiles.length < Rules.MIN_WORD_LENGTH))
			return;
		setState(Words);
		var words = new WordSubState(this, round);
		words.closeCallback = () -> finishRound(words.roundWords, words.roundTotal);
		openSubState(words);
	}

	function finishRound(words:Array<PlayedWord>, total:Int)
	{
		score += total;
		var finished = score >= Rules.TARGET || round >= Rules.ROUNDS;
		var hint = if (score >= Rules.TARGET) 'You win with $score! Tap to play again.' else if (finished)
			'Out of rounds at $score/${Rules.TARGET}. Tap to try again.' else 'Score $score/${Rules.TARGET}. Tap to start round ${round + 1}.';
		var summary = new RoundSummarySubState(round, words, total, hint);
		summary.closeCallback = () ->
		{
			if (finished)
				FlxG.resetState();
			else
			{
				round++;
				startRound();
			}
		};
		openSubState(summary);
		updateHud();
	}

	function openPause()
	{
		var physics = FlxG.plugins.get(FlxNapeSpace);
		physics.active = false;
		var pause = new PauseState(globalState.controllerId);
		pause.closeCallback = () -> physics.active = true;
		openSubState(pause);
	}

	override public function destroy()
	{
		stuckFrom.put();
		super.destroy();
	}
}
