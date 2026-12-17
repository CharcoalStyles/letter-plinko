package states;

import entities.AimGuide;
import entities.Ball;
import entities.BigButton;
import entities.LetterTile;
import entities.Peg;
import entities.Rack;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.addons.effects.FlxTrail;
import flixel.addons.nape.FlxNapeSpace;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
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
import states.subStates.HowToPlaySubState;
import states.subStates.PauseState;
import states.subStates.WordSubState;
import utils.Bests;
import utils.GlobalState;
import utils.Items;
import utils.Letters;
import utils.Relics;
import utils.Rules;
import utils.Run;
import utils.Sfx;
import utils.Specials;

enum Play_State
{
	/** Collect phase: drag or nudge to aim, then FIRE. */
	Aim;

	/** Collect phase: the ball is in the air. */
	Flying;

	/** Word phase: the board is locked and `WordSubState` is open. */
	Words;

	/** The new round's pegs are popping in; aiming is locked until they've all landed. */
	Dealing;
}

/**
 * Ricochet. Each round is a collect phase (shoot the ball through lettered pegs; the first
 * touch of each peg adds its letter to the rack, and touched pegs are removed after the shot)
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
	var run:Run;

	var currentState:Play_State;

	var pegs:FlxTypedGroup<Peg>;

	/** The main ball. Split pegs add more to `balls`; a shot ends when every ball is gone. */
	var ball:Ball;

	var balls:FlxTypedGroup<Ball>;

	/** Split pegs hit during the physics step; their balls are launched in `update`. */
	var splits:Array<{
		x:Float,
		y:Float,
		vx:Float,
		vy:Float
	}> = [];

	var cannon:FlxSprite;
	var aimGuide:AimGuide;

	public var rack(default, null):Rack;

	var trail:FlxTrail;

	/** Expanding rings that pop out of pegs when they're hit. */
	var rings:FlxTypedGroup<FlxSprite>;

	/** Pegs hit so far this shot, for the rising peg notes and Chain Reaction. */
	var hitsThisShot = 0;

	/** Pegs hit by each shot this round, for the Combo relic. */
	public var shotHits(default, null):Array<Int> = [];

	var hud:FlxText;

	public var status(default, null):FlxText;

	var leftButton:BigButton;
	var fireButton:BigButton;
	var rightButton:BigButton;
	var doneButton:BigButton;

	public var pauseButton(default, null):BigButton;

	/** Consumable buttons, left of the pause button. */
	var itemButtons:FlxTypedGroup<BigButton>;

	static inline var ITEM_STEP = 52.0;

	/** An Echo was used: the next word this round scores double. */
	public var echo = false;

	var score = 0;
	var round = 1;
	var shotsLeft = 0;

	/** Cannon angle in radians: 0 is straight down, positive is to the right. */
	var aim = 0.0;

	var dragging = false;
	var guideAim = Math.NaN;
	var nudgeHeld = 0.0;

	var flightTime = 0.0;

	override public function create()
	{
		super.create();
		bgColor = 0xff14161c;
		FlxG.mouse.visible = true;
		globalState = FlxG.plugins.get(GlobalState);
		letters = globalState.letters;
		if (globalState.run == null)
			globalState.run = new Run();
		run = globalState.run;
		letters.bonus = run.letterBonus;
		letters.lengthLevels = run.lengthLevels;

		// FlxNapeSpace.init() adds a new stepping plugin every time it's called, and each one
		// steps the same space. Drop the last game's so there is only ever one.
		FlxG.plugins.removeAllByType(FlxNapeSpace);
		FlxNapeSpace.init();
		FlxNapeSpace.space.gravity.setxy(0, Rules.gravity() * (run.has(HeavyBall) ? Relics.HEAVY_GRAVITY : 1));
		Ball.radius = run.has(HeavyBall) ? Relics.HEAVY_RADIUS : Rules.BALL_RADIUS;
		FlxNapeSpace.space.listeners.add(new InteractionListener(CbEvent.BEGIN, InteractionType.COLLISION, Ball.CB_TYPE, Peg.CB_TYPE, onPegHit));
		createWalls();

		var board = new FlxSprite(BOARD_X, BOARD_Y);
		board.makeGraphic(Std.int(BOARD_W), Std.int(BOARD_H), 0xff1e222b);
		add(board);

		add(pegs = new FlxTypedGroup<Peg>());
		add(rings = new FlxTypedGroup<FlxSprite>());
		add(aimGuide = new AimGuide(BOARD_Y + BOARD_H));
		if (run.has(SteadyHand))
			aimGuide.bounces++;

		cannon = new FlxSprite();
		cannon.makeGraphic(34, 34, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(cannon, 17, 17, 17, 0xff3a4252);
		FlxSpriteUtil.drawRect(cannon, 13, 17, 8, 17, 0xff8a93a6);
		cannon.setPosition(CANNON_X - 17, CANNON_Y - 17);
		add(cannon);

		ball = new Ball();
		add(trail = new FlxTrail(ball, null, 10, 2, 0.35, 0.035));
		trail.visible = false;
		add(balls = new FlxTypedGroup<Ball>());
		balls.add(ball);

		var rackY = BOARD_Y + BOARD_H + 14;
		add(rack = new Rack(BOARD_X + 2, rackY + 1, letters));

		hud = new FlxText(BOARD_X, 6, BOARD_W - 60 - Items.CONSUMABLE_SLOTS * ITEM_STEP, "", 18);
		add(hud);
		add(pauseButton = new BigButton(BOARD_X + BOARD_W - 48, 8, 48, 40, "II", openPause, 20));
		add(itemButtons = new FlxTypedGroup<BigButton>());
		status = new FlxText(BOARD_X, 52, BOARD_W, "", 16);
		status.color = C_DIM;
		add(status);

		var w = (BOARD_W - 12 * 3) / 4, h = 64.0, y = rackY + 128;
		add(leftButton = new BigButton(BOARD_X, y, w, h, "<", null, 34));
		add(fireButton = new BigButton(BOARD_X + (w + 12), y, w, h, "FIRE", fire));
		add(rightButton = new BigButton(BOARD_X + (w + 12) * 2, y, w, h, ">", null, 34));
		add(doneButton = new BigButton(BOARD_X + (w + 12) * 3, y, w, h, "DONE", startWords));
		leftButton.onDown.callback = () -> nudge(-1);
		rightButton.onDown.callback = () -> nudge(1);

		startRound();
		if (!Bests.seenHowToPlay)
			openSubState(new HowToPlaySubState());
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

	/** A fresh board of randomly placed lettered pegs, an empty rack and a full set of shots. */
	function startRound()
	{
		for (p in pegs)
		{
			FlxTween.cancelTweensOf(p);
			FlxTween.cancelTweensOf(p.scale);
			p.destroy();
		}
		pegs.clear();
		rack.clear();

		var weights = letters.weights(Rules.VOWEL_BOOST);
		// the special pegs bought in the shop come first, so they always make it on
		var kinds = run.pool.copy();
		FlxG.random.shuffle(kinds);
		var tries = 0;
		while (pegs.length < run.pegs && tries++ < 4000)
		{
			var x = FlxG.random.float(BOARD_X + 36, BOARD_X + BOARD_W - 36);
			var y = FlxG.random.float(BOARD_Y + 108, BOARD_Y + BOARD_H - 99);
			var crowded = false;
			for (p in pegs)
				if (Vec2.distance(p.body.position, Vec2.weak(x, y)) <= Rules.PEG_SPACING)
					crowded = true;
			if (crowded)
				continue;
			var kind = pegs.length < kinds.length ? kinds[pegs.length] : Normal;
			if (kind == Bumper)
				pegs.add(new Peg(x, y, "", 0, Specials.BUMPER_RADIUS, Specials.BUMPER_BOUNCE, kind));
			else
			{
				var ch = letters.alphabet[FlxG.random.weightedPick(weights)];
				pegs.add(new Peg(x, y, ch, letters.points(ch), Rules.PEG_RADIUS, Rules.BOUNCINESS, kind));
			}
		}

		shotsLeft = run.shots;
		echo = false;
		shotHits = [];
		dealPegs();
	}

	/** Pops the new pegs in one after another, then hands over to the player. */
	function dealPegs()
	{
		if (pegs.length == 0)
		{
			setState(Aim);
			return;
		}
		setState(Dealing);
		var last = pegs.length - 1;
		for (i in 0...pegs.length)
		{
			var peg = pegs.members[i];
			peg.scale.set(0, 0);
			FlxTween.tween(peg.scale, {x: 1, y: 1}, 0.2, {
				ease: FlxEase.backOut,
				startDelay: i * 0.01,
				onComplete: i == last ? _ -> setState(Aim) : null
			});
		}
	}

	function setState(s:Play_State)
	{
		currentState = s;
		guideAim = Math.NaN;
		for (b in [leftButton, fireButton, rightButton, doneButton])
			b.visible = s != Words;
		for (b in [leftButton, fireButton, rightButton])
			b.enabled = s == Aim;
		doneButton.enabled = s == Aim && rack.tiles.length >= Rules.MIN_WORD_LENGTH;
		refreshItems();
		if (s != Aim)
			aimGuide.hide();
		status.text = switch (s)
		{
			case Aim: "Drag to aim, nudge with < >, then FIRE.";
			case Flying | Dealing: "";
			case Words: status.text;
		}
		updateHud();
	}

	function updateHud()
	{
		var stage = run.endless ? 'Endless stage ${run.stage}' : 'Stage ${run.stage}/${Run.TARGETS.length}';
		hud.text = '$stage   Score $score/${run.target()}\nRound $round/${run.rounds}   Shots $shotsLeft   Coins ${run.coins}';
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ESCAPE)
		{
			openPause();
			return;
		}

		#if debug
		// debug builds: T tops the stage score up to the target, C adds 50 coins (for testing the shop)
		if (FlxG.keys.justPressed.T)
		{
			score = Std.int(Math.max(score, run.target()));
			updateHud();
		}
		// R gives every relic (Heavy Ball and Steady Hand take effect next stage)
		if (FlxG.keys.justPressed.R)
		{
			run.coins += 1000;
			for (r in Relics.ALL)
				run.buyRelic(r);
			updateHud();
			refreshItems();
		}
		// P puts one of every special peg in the pool and re-deals the board
		if (FlxG.keys.justPressed.P && currentState == Aim)
		{
			for (sp in Specials.ALL)
				run.pool.push(sp.kind);
			startRound();
		}
		if (FlxG.keys.justPressed.C)
		{
			run.coins += 50;
			updateHud();
		}
		#end

		switch (currentState)
		{
			case Aim:
				updateAim(elapsed);
			case Flying:
				updateFlight(elapsed);
			case Words | Dealing:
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

	/** One button per consumable held, usable while aiming. */
	function refreshItems()
	{
		for (b in itemButtons)
			b.destroy();
		itemButtons.clear();
		for (i in 0...run.consumables.length)
		{
			var c = run.consumables[i];
			var info = Items.consumable(c);
			var b = new BigButton(pauseButton.x - (run.consumables.length - i) * ITEM_STEP, 8, ITEM_STEP - 6, 40, info.tag, () -> useItem(i), 16);
			b.makeGraphic(Std.int(ITEM_STEP - 6), 40, 0xff6a4fa0);
			b.enabled = currentState == Aim;
			itemButtons.add(b);
		}
	}

	/** Use the `i`th consumable held. */
	function useItem(i:Int)
	{
		if (currentState != Aim || i >= run.consumables.length)
			return;
		var c = run.consumables.splice(i, 1)[0];
		var info = Items.consumable(c);
		switch (c)
		{
			case Charm:
				convertPegs(LetterMult(2));
			case Midas:
				convertPegs(Gold);
			case Spare:
				shotsLeft++;
			case Reroll:
				var weights = letters.weights(Rules.VOWEL_BOOST);
				for (p in pegs)
					if (p != null && !p.spent && p.kind != Bumper)
					{
						var ch = letters.alphabet[FlxG.random.weightedPick(weights)];
						p.redraw(ch, letters.points(ch), p.kind);
						popPeg(p);
					}
			case Echo:
				echo = true;
		}
		Sfx.play("word", 0.6);
		status.text = '${info.name}: ${info.about}';
		guideAim = Math.NaN;
		updateHud();
		refreshItems();
	}

	/** Turn up to 3 random plain pegs into `kind`. */
	function convertPegs(kind:PegKind)
	{
		var plain = [for (p in pegs) if (p != null && !p.spent && p.kind == Normal) p];
		FlxG.random.shuffle(plain);
		for (p in plain.slice(0, 3))
		{
			p.redraw(p.letter, letters.points(p.letter), kind);
			popPeg(p);
		}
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
		removeSpentPegs(true);
		ball.fire(CANNON_X, CANNON_Y, aim);
		trail.resetTrail();
		trail.visible = true;
		hitsThisShot = 0;
		shotHits.push(0);
		Sfx.play("fire", 0.6);
		cannon.scale.set(1.25, 1.25);
		FlxTween.tween(cannon.scale, {x: 1, y: 1}, 0.2, {ease: FlxEase.quadOut});
		flightTime = 0;
		splits = [];
		setState(Flying);
	}

	function onPegHit(cb:InteractionCallback)
	{
		var peg:Peg = cb.int2.castBody.userData.peg;
		if (peg.kind == Bumper)
		{
			Sfx.play("tap", 0.5);
			popPeg(peg);
			return;
		}
		if (!peg.spent)
			collect(peg);
	}

	/** Mark a peg as hit, put its letter on the rack, and do what its kind does. */
	function collect(peg:Peg)
	{
		peg.spent = true;
		peg.color = LetterTile.SPENT;
		hitsThisShot++;
		shotHits[shotHits.length - 1] = hitsThisShot;
		// Chain Reaction: every 5th peg of a shot becomes a double letter
		var kind = peg.kind;
		if (run.has(ChainReaction) && kind == Normal && hitsThisShot % Relics.CHAIN_EVERY == 0)
			kind = LetterMult(2);
		rack.push(peg.letter, kind, shotHits.length - 1);
		Sfx.peg(hitsThisShot - 1);
		FlxG.camera.shake(0.002, 0.05);
		popPeg(peg);
		switch (peg.kind)
		{
			case ExtraBall:
				shotsLeft++;
				status.text = "Extra ball!";
				updateHud();
			case Split:
				// can't add bodies mid-step, so launch it in update
				splits.push({
					x: peg.body.position.x,
					y: peg.body.position.y - Rules.PEG_RADIUS - Ball.radius - 2,
					vx: FlxG.random.sign() * FlxG.random.float(150, 300) * Rules.TIME_SCALE,
					vy: -FlxG.random.float(150, 300) * Rules.TIME_SCALE
				});
				status.text = "Multiball!";
			case Bomb:
				// collect everything in range (bombs in range go off too)
				FlxG.camera.shake(0.008, 0.15);
				for (p in pegs.members.copy())
					if (p != null
						&& !p.spent
						&& p.kind != Bumper
						&& Vec2.distance(p.body.position, peg.body.position) <= Specials.BOMB_RADIUS)
						collect(p);
			default:
		}
	}

	/** A hit peg bumps up in size and throws out a ring. */
	function popPeg(peg:Peg)
	{
		peg.scale.set(1.5, 1.5);
		FlxTween.tween(peg.scale, {x: 1, y: 1}, 0.25, {ease: FlxEase.backOut});

		var ring = rings.recycle(FlxSprite, () ->
		{
			var r = new FlxSprite();
			r.makeGraphic(48, 48, FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawCircle(r, 24, 24, 21, FlxColor.TRANSPARENT, {thickness: 3, color: LetterTile.NORMAL});
			return r;
		});
		ring.setPosition(peg.body.position.x - 24, peg.body.position.y - 24);
		ring.scale.set(0.4, 0.4);
		ring.alpha = 1;
		FlxTween.tween(ring, {alpha: 0, "scale.x": 1.4, "scale.y": 1.4}, 0.35, {ease: FlxEase.quadOut, onComplete: _ -> ring.kill()});
	}

	function updateFlight(elapsed:Float)
	{
		flightTime += elapsed;
		for (sp in splits)
		{
			var b = balls.recycle(Ball, () -> new Ball());
			b.launch(sp.x, sp.y, sp.vx, sp.vy);
		}
		splits = [];

		var flying = 0;
		for (b in balls)
		{
			if (b == null || !b.alive || b.body == null)
				continue;
			var at = b.body.position;
			// kick a ball if it has balanced on a peg
			b.stuckTimer += elapsed;
			if (b.stuckTimer > 1)
			{
				if (Math.abs(at.x - b.stuckX) + Math.abs(at.y - b.stuckY) < 6)
					b.body.velocity.setxy(b.body.velocity.x + FlxG.random.sign() * 90, b.body.velocity.y - 60);
				b.stuckX = at.x;
				b.stuckY = at.y;
				b.stuckTimer = 0;
			}
			if (at.y > BOARD_Y + BOARD_H + Ball.radius || at.y < BOARD_Y - 200 || flightTime > 25)
			{
				if (b == ball)
					trail.visible = false;
				b.kill();
			}
			else
				flying++;
		}
		if (flying == 0)
			endShot();
	}

	/** The ball has left the board: clear the touched pegs and go on to the next shot or the word phase. */
	function endShot()
	{
		for (b in balls)
			if (b.alive)
				b.kill();
		trail.visible = false;
		removeSpentPegs(false);
		shotsLeft--;
		if (shotsLeft > 0)
			setState(Aim);
		else
			startWords();
	}

	/**
	 * Take every touched peg off the board for good: out of the physics, out of the group,
	 * destroyed. Fades them out unless `now`, in which case anything still fading goes at once.
	 */
	function removeSpentPegs(now:Bool)
	{
		for (p in pegs.members.copy())
		{
			if (p == null || !p.spent)
				continue;
			p.physicsEnabled = false;
			FlxTween.cancelTweensOf(p);
			FlxTween.cancelTweensOf(p.scale);
			if (now)
				pegs.remove(p, true).destroy();
			else
				FlxTween.tween(p, {alpha: 0}, 0.3, {onComplete: _ -> pegs.remove(p, true).destroy()});
		}
	}

	function startWords()
	{
		if (currentState == Words || (currentState == Aim && rack.tiles.length < Rules.MIN_WORD_LENGTH))
			return;
		setState(Words);
		// clear the board, so the word screen and the next deal start from an empty one
		for (p in pegs)
			p.spent = true;
		removeSpentPegs(false);
		var words = new WordSubState(this, round);
		words.closeCallback = nextRound;
		openSubState(words);
	}

	/** Adds a finished round's total and coins. Returns the line the round summary shows. */
	public function scoreRound(total:Int, coins:Int):String
	{
		score += total;
		run.coins += coins;
		updateHud();
		if (round < run.rounds)
			return 'Score $score/${run.target()}. Tap to start round ${round + 1}.';
		if (score >= run.target())
			return 'Stage ${run.stage} cleared with $score/${run.target()}! Tap for the shop.';
		var best = Bests.recordRun(run.stage, run.total + score) ? " New best run!" : "";
		return 'Out of rounds at $score/${run.target()}. The run ends at stage ${run.stage}.$best Tap to go back to the menu.';
	}

	function nextRound()
	{
		if (round < run.rounds)
		{
			round++;
			startRound();
		}
		else if (score >= run.target())
		{
			var target = run.target();
			var cleared = run.stage;
			run.nextStage(score);
			FlxG.switchState(() -> new ShopState(cleared, score, target));
		}
		else
		{
			globalState.run = null;
			FlxG.switchState(() -> new MainMenuState());
		}
	}

	function openPause()
	{
		if (subState != null)
			return;
		var physics = FlxG.plugins.get(FlxNapeSpace);
		physics.active = false;
		var pause = new PauseState(globalState.controllerId);
		pause.closeCallback = () -> physics.active = true;
		openSubState(pause);
	}

	override public function destroy()
	{
		// a deal in progress would otherwise finish on a destroyed state
		for (p in pegs)
			FlxTween.cancelTweensOf(p.scale);
		super.destroy();
	}
}
