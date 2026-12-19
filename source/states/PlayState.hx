package states;

import csHxUtils.entities.CsEmitter;
import entities.AimGuide;
import entities.Ball;
import entities.BigButton;
import entities.Label;
import entities.LetterTile;
import entities.Peg;
import entities.PegInfo;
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
import utils.Colors;
import utils.GlobalState;
import utils.Bosses;
import utils.Letters;
import utils.Relics;
import utils.Rules;
import utils.Run;
import utils.RunLog;
import utils.Sfx;
import utils.Specials;

enum Play_State
{
	/** Collect phase: swipe or nudge to aim, tap pegs for info, then FIRE. */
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
	public static inline var BOARD_Y = 72.0;
	public static inline var BOARD_W = 504.0;
	public static inline var BOARD_H = 594.0;

	/** The row of four buttons under the rack. */
	public static inline var BUTTONS_Y = 832.0;

	static inline var CANNON_X = BOARD_X + BOARD_W / 2;
	static inline var CANNON_Y = BOARD_Y + 23.0;

	var globalState:GlobalState;
	var letters:Letters;
	var run:Run;

	/** The run's record, for exporting playtest data. */
	public var log(default, null):RunLog;

	var currentState:Play_State;

	var pegs:FlxTypedGroup<Peg>;

	/** The main ball. Split pegs add more to `balls`; a shot ends when every ball is gone. */
	var ball:Ball;

	var balls:FlxTypedGroup<Ball>;

	/** Split pegs hit during the physics step; their balls are launched in `update`. */
	var splits:Array<
		{
			x:Float,
			y:Float,
			vx:Float,
			vy:Float
		}> = [];

	var cannon:FlxSprite;
	var aimGuide:AimGuide;

	/** What a tapped peg is and does. */
	var pegInfo:PegInfo;

	public var rack(default, null):Rack;

	var trail:FlxTrail;

	/** Expanding rings that pop out of pegs when they're hit. */
	var rings:FlxTypedGroup<FlxSprite>;

	/** Pegs hit by each shot this round (the last is the shot in the air), for the Combo relic, Chain Reaction and the rising peg notes. */
	public var shotHits(default, null):Array<Int> = [];

	var hud:FlxText;

	public var status(default, null):FlxText;

	var leftButton:BigButton;
	var fireButton:BigButton;
	var rightButton:BigButton;
	var doneButton:BigButton;

	public var pauseButton(default, null):BigButton;

	/** Words played on this board so far, for the No Repeats boss. */
	public var boardWords(default, null):Array<String> = [];

	/** The boss rule, along the bottom of the board (hidden in the word phase). */
	var bossLabel:Label;

	/** This board's boss rule, or null on a normal board. */
	public var bossRule(default, null):Null<BossRule> = null;

	var score = 0;
	var round = 1;
	var shotsLeft = 0;

	/** Cannon angle in radians: 0 is straight down, positive is to the right. */
	var aim = 0.0;

	/** A touch that started on the board: where it went down, and whether it has moved far enough to be a swipe. */
	var touching = false;

	var swiping = false;
	var touchX = 0.0;
	var touchY = 0.0;

	/** The x the last swipe movement was measured from. */
	var swipeX = 0.0;

	var guideAim = Math.NaN;
	var nudgeHeld = 0.0;

	var flightTime = 0.0;

	var emitter:CsEmitter;

	override public function create()
	{
		super.create();
		bgColor = Colors.BG;
		FlxG.mouse.visible = true;
		globalState = FlxG.plugins.get(GlobalState);
		letters = globalState.letters;
		if (globalState.run == null)
			globalState.startRun();
		run = globalState.run;
		log = globalState.runLog();
		log.startBoard(run);
		globalState.saveLog();
		bossRule = run.isBoss ? run.boss : null;
		letters.dead = bossRule == DeadLetter ? run.bossLetter : "";

		// FlxNapeSpace.init() adds a new stepping plugin every time it's called, and each one
		// steps the same space. Drop the last game's so there is only ever one.
		FlxG.plugins.removeAllByType(FlxNapeSpace);
		FlxNapeSpace.init();
		FlxNapeSpace.space.gravity.setxy(0, Rules.gravity() * (run.has(HeavyBall) ? Relics.HEAVY_GRAVITY : 1));
		Ball.radius = run.has(HeavyBall) ? Relics.HEAVY_RADIUS : Rules.BALL_RADIUS;
		FlxNapeSpace.space.listeners.add(new InteractionListener(CbEvent.BEGIN, InteractionType.COLLISION, Ball.CB_TYPE, Peg.CB_TYPE, onPegHit));
		// Wonky Pegs: each bounce off a peg comes out a little off where it should
		if (bossRule == WonkyPegs)
			FlxNapeSpace.space.listeners.add(new InteractionListener(CbEvent.END, InteractionType.COLLISION, Ball.CB_TYPE, Peg.CB_TYPE, wobble));
		createWalls();

		var board = new FlxSprite(BOARD_X, BOARD_Y);
		board.makeGraphic(Std.int(BOARD_W), Std.int(BOARD_H), bossRule != null ? 0xff2e1c26 : 0xff1e222b);
		add(board);

		add(pegs = new FlxTypedGroup<Peg>());
		add(rings = new FlxTypedGroup<FlxSprite>());
		add(aimGuide = new AimGuide(BOARD_Y + BOARD_H));
		if (run.has(SteadyHand))
			aimGuide.bounces++;
		if (bossRule == WonkyPegs)
			aimGuide.bounces = Bosses.WONKY_GUIDE_BOUNCES;

		cannon = new FlxSprite();
		cannon.makeGraphic(34, 34, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(cannon, 17, 17, 17, Colors.BUTTON);
		FlxSpriteUtil.drawRect(cannon, 13, 17, 8, 17, 0xff8a93a6);
		cannon.setPosition(CANNON_X - 17, CANNON_Y - 17);
		add(cannon);

		ball = new Ball();
		add(trail = new FlxTrail(ball, null, 10, 2, 0.35, 0.035));
		trail.visible = false;
		add(balls = new FlxTypedGroup<Ball>());
		balls.add(ball);

		emitter = new CsEmitter();
		add(emitter.activeMembers); // once, in your state

		var rackY = BOARD_Y + BOARD_H + 14;
		add(rack = new Rack(BOARD_X + 2, rackY + 1, letters));

		add(hud = new Label(BOARD_X, 6, BOARD_W - 60, "", 18));
		add(pauseButton = new BigButton(BOARD_X + BOARD_W - 48, 8, 48, 40, "II", openPause, 20));
		add(status = new Label(BOARD_X, 52, BOARD_W, "", 16, Colors.DIM));
		if (bossRule != null)
			add(bossLabel = new Label(BOARD_X + 12, BOARD_Y + BOARD_H - 46, BOARD_W - 24, bossLine(), 14, 0xffe0a0b8, CENTER));
		add(pegInfo = new PegInfo(BOARD_X, BOARD_Y, BOARD_W, BOARD_H));

		var row = BigButton.row(BOARD_X, BUTTONS_Y, BOARD_W, [
			{text: "<", size: 34},
			{text: "FIRE", onClick: fire},
			{text: ">", size: 34},
			{text: "DONE", onClick: startWords}
		]);
		for (b in row)
			add(b);
		leftButton = row[0];
		fireButton = row[1];
		rightButton = row[2];
		doneButton = row[3];
		leftButton.onDown.callback = () -> nudge(-1);
		rightButton.onDown.callback = () -> nudge(1);

		startRound();
		if (!Bests.seenHowToPlay)
			openSubState(new HowToPlaySubState());
		else if (bossRule != null)
			Sfx.play("round", 0.7);
	}

	/** The boss rule's one-line description, shown while aiming on a boss board. */
	function bossLine():String
		return bossRule == null ? "" : 'BOSS ${Bosses.info(bossRule).name}: ${Bosses.about(bossRule, run.bossLetter)}';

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
			p.destroy();
		pegs.clear();
		rack.clear();

		// the special pegs from cards come first, so they always make it on
		var kinds = run.pool.copy();
		FlxG.random.shuffle(kinds);
		var radius = Rules.PEG_RADIUS;
		var spacing = bossRule == SplitBoard ? Rules.PEG_SPACING * 0.8 : Rules.PEG_SPACING;
		// Theme Letter: the first few plain pegs carry the boss letter
		var themed = 0;
		var tries = 0;
		while (pegs.length < run.pegs && tries++ < 4000)
		{
			var x = FlxG.random.float(BOARD_X + 36, BOARD_X + BOARD_W - 36);
			var y = FlxG.random.float(BOARD_Y + 108, BOARD_Y + BOARD_H - 99);
			if (bossRule == SplitBoard && Math.abs(x - CANNON_X) < Bosses.SPLIT_GAP)
				continue;
			var crowded = false;
			for (p in pegs)
				if (Vec2.distance(p.body.position, Vec2.weak(x, y)) <= spacing)
					crowded = true;
			if (crowded)
				continue;
			var kind = pegs.length < kinds.length ? kinds[pegs.length] : Normal;
			if (kind == Bumper)
				pegs.add(new Peg(x, y, "", 0, Specials.BUMPER_RADIUS, Specials.BUMPER_BOUNCE, kind));
			else
			{
				var ch = randomLetter();
				if (bossRule == ThemeLetter && kind == Normal && themed < Bosses.THEME_PEGS)
				{
					ch = run.bossLetter;
					themed++;
				}
				pegs.add(new Peg(x, y, ch, letters.points(ch), radius, Rules.BOUNCINESS, kind));
			}
		}

		shotsLeft = run.shots;
		shotHits = [];
		log.startRound(round, [for (p in pegs) RunLog.tile(p.letter, p.kind)]);
		dealPegs();
	}

	/** A letter for a peg, picked by letter weight with vowels boosted (and the boss's changes). */
	function randomLetter():String
	{
		var w = letters.weights(bossRule == VowelDrought ? Bosses.DROUGHT_VOWELS : Rules.VOWEL_BOOST);
		if (bossRule == HeavyLetters)
			for (i in 0...letters.alphabet.length)
				if (Bosses.HEAVY.indexOf(letters.alphabet[i]) >= 0)
					w[i] *= Bosses.HEAVY_WEIGHT;
		return letters.alphabet[FlxG.random.weightedPick(w)];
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
		if (bossLabel != null)
			bossLabel.visible = s != Words;
		if (s != Aim)
		{
			aimGuide.hide();
			pegInfo.close();
			touching = swiping = false;
		}
		status.text = switch (s)
		{
			case Aim | Flying | Dealing: "";
			case Words: status.text;
		}
		updateHud();
	}

	function updateHud()
	{
		var where = (run.endless ? 'Endless act ${run.act}' : 'Act ${run.act}/${Run.ACTS}') + (bossRule != null ? "  BOSS" : '  Board ${run.board}');
		hud.text = '$where   Score $score/${run.target()}\nRound $round/${run.rounds}   Shots $shotsLeft   Lives ${run.lives}   Coins ${run.coins}';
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
		// debug builds: T tops the board score up to the target, C adds 50 coins (for testing picks)
		if (FlxG.keys.justPressed.T)
		{
			log.cheat("T");
			score = Std.int(Math.max(score, run.target()));
			updateHud();
		}
		// R gives every relic (Heavy Ball, Steady Hand and Spare Ball take effect next board)
		if (FlxG.keys.justPressed.R)
		{
			log.cheat("R");
			for (r in Relics.ALL)
				run.addRelic(r.kind);
			updateHud();
		}
		// P puts one of every special peg in the pool and re-deals the board
		if (FlxG.keys.justPressed.P && currentState == Aim)
		{
			log.cheat("P");
			for (sp in Specials.ALL)
				run.pool.push(sp.kind);
			startRound();
		}
		// B jumps to this act's boss with the next boss rule
		if (FlxG.keys.justPressed.B && currentState == Aim)
		{
			log.cheat("B");
			run.debugNextBoss();
			FlxG.switchState(() -> new PlayState());
			return;
		}
		if (FlxG.keys.justPressed.C)
		{
			log.cheat("C");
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
		// swiping left and right on the board turns the cannon (lift and swipe again to go
		// further); a tap shows what a peg is. FIRE shoots.
		if (FlxG.mouse.justPressed)
		{
			if (FlxRect.weak(BOARD_X, BOARD_Y, BOARD_W, BOARD_H).containsXY(FlxG.mouse.x, FlxG.mouse.y))
			{
				touching = true;
				swiping = false;
				touchX = FlxG.mouse.x;
				touchY = FlxG.mouse.y;
			}
			else
				pegInfo.close();
		}
		if (touching)
		{
			if (!swiping && Math.abs(FlxG.mouse.x - touchX) + Math.abs(FlxG.mouse.y - touchY) > Rules.TAP_SLOP)
			{
				swiping = true;
				swipeX = touchX;
				pegInfo.close();
			}
			if (swiping)
			{
				aim = clampAim(aim + (FlxG.mouse.x - swipeX) * Rules.SWIPE_AIM);
				swipeX = FlxG.mouse.x;
			}
			if (!FlxG.mouse.pressed)
			{
				if (!swiping)
					tapPeg(touchX, touchY);
				touching = swiping = false;
			}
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

	/** Shows the info box for the peg at (x, y), or closes it if there's none there. */
	function tapPeg(x:Float, y:Float)
	{
		var best:Peg = null;
		var bestD = Rules.PEG_RADIUS + 16.0;
		for (p in pegs)
		{
			if (p == null || !p.alive || p.body == null)
				continue;
			var d = Vec2.distance(p.body.position, Vec2.weak(x, y)) - (p.kind == Bumper ? Specials.BUMPER_RADIUS - Rules.PEG_RADIUS : 0);
			if (d < bestD)
			{
				best = p;
				bestD = d;
			}
		}
		if (best == null)
			pegInfo.close();
		else
		{
			Sfx.play("tap", 0.4);
			pegInfo.showFor(best, letters);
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
		pegInfo.close();
		removeSpentPegs(true);
		ball.fire(CANNON_X, CANNON_Y, aim);
		log.startShot(aim);
		trail.resetTrail();
		trail.visible = true;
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
			log.bump();
			popPeg(peg);
			return;
		}
		if (!peg.spent)
			collect(peg);
	}

	/** Turns a ball leaving a peg by a random angle of up to `Bosses.WONKY_WOBBLE` degrees either way. */
	function wobble(cb:InteractionCallback)
	{
		var v = cb.int1.castBody.velocity;
		var a = FlxG.random.float(-Bosses.WONKY_WOBBLE, Bosses.WONKY_WOBBLE) * Math.PI / 180;
		var c = Math.cos(a), sn = Math.sin(a);
		v.setxy(v.x * c - v.y * sn, v.x * sn + v.y * c);
	}

	/** Mark a peg as hit, put its letter on the rack, and do what its kind does. */
	function collect(peg:Peg)
	{
		peg.spent = true;
		peg.color = LetterTile.SPENT;
		var shot = shotHits.length - 1;
		var hits = ++shotHits[shot];
		// Chain Reaction: every 5th peg of a shot becomes a double letter
		var kind = peg.kind;
		if (run.has(ChainReaction) && kind == Normal && hits % Relics.CHAIN_EVERY == 0)
			kind = LetterMult(2);
		rack.push(peg.letter, kind, shot);
		log.hit(peg.letter, kind);
		Sfx.peg(hits - 1);
		FlxG.camera.shake(0.002 + hits * 0.001, 0.05);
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
		pegEmitParticles(peg);
	}

	function pegEmitParticles(peg:Peg)
	{
		var burstRad = peg.kind == PegKind.Normal ? 400 : 700;
		var liveSpanAdd = peg.kind == PegKind.Normal ? 0 : 0.15;
		var scaleAdd = peg.kind == PegKind.Normal ? 0 : 0.2;

		emitter.burst(peg.x + peg.width / 2, peg.y + peg.height / 2, 20, () -> [
			CsEmitter.burstEmit(Specials.color(peg.kind), burstRad, {
				lifespan: () -> FlxG.random.float(0.1 + liveSpanAdd, 0.3 + liveSpanAdd),
				scaleExtended: () -> [
					{t: 0, value: FlxPoint.get(0.4 + scaleAdd, 0.4 + scaleAdd)},
					{t: 1, value: FlxPoint.get(0.1, 0.1)}
				]
			})
		]);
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
			FlxSpriteUtil.drawCircle(r, 24, 24, 21, FlxColor.TRANSPARENT, {thickness: 3, color: Colors.TILE});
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
		globalState.saveLog();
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

	/** Adds a finished round's total and coins, and logs the round. Returns the line the round summary shows. */
	public function scoreRound(total:Int, coins:Int, leftover:String, leftoverBonus:Int):String
	{
		score += total;
		run.coins += coins;
		log.endRound(leftover, leftoverBonus, total, coins, score);
		globalState.saveLog();
		updateHud();
		if (round < run.rounds)
			return 'Score $score/${run.target()}. Tap to start round ${round + 1}.';
		if (score >= run.target())
			return (bossRule != null ? 'Boss beaten with $score/${run.target()}! Tap to pick a relic.' : 'Board cleared with $score/${run.target()}! Tap to pick an upgrade.');
		if (bossRule == null && run.lives > 1)
			return 'Out of rounds at $score/${run.target()}. You lose a life. Tap to go on.';
		var best = Bests.recordRun(run.boardNumber, run.total + score) ? " New best run!" : "";
		return 'Out of rounds at $score/${run.target()}. ${bossRule != null ? "The boss wins" : "That was your last life"}: the run is over.$best Tap to go back to the menu.';
	}

	function nextRound()
	{
		if (round < run.rounds)
		{
			round++;
			startRound();
		}
		else
		{
			letters.dead = "";
			var result = run.finishBoard(score, () -> FlxG.random.float());
			log.endBoard(result, run);
			if (result.ended)
			{
				globalState.deleteSave();
				globalState.endRun();
				FlxG.switchState(() -> new MainMenuState());
				return;
			}
			if (result.won)
				Bests.recordRun(run.boardNumber - 1, run.total);
			globalState.saveRun();
			FlxG.switchState(() -> new PickState());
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
}
