package funkin.play;

import flixel.FlxG;
import flixel.FlxCamera;
import flixel.FlxCamera.FlxCameraFollowStyle;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.gamepad.FlxGamepad;
import flixel.math.FlxMath;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.ui.FlxBar;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import funkin.Conductor;
import funkin.backend.ClientPrefs;
import funkin.backend.Highscore;
import funkin.backend.MusicBeatState;
import funkin.play.characters.Character;
import funkin.play.notes.Note;
import funkin.play.song.Song;
import funkin.play.song.Song.SongNote;
import funkin.play.stage.Stage;
import funkin.ui.freeplay.FreeplayState;
import funkin.ui.pause.PauseSubState;
import funkin.ui.story.StoryMenuState;
import funkin.util.HapticUtil;
import openfl.Assets;
#if sys
import sys.FileSystem;
#end

class PlayState extends MusicBeatState {
	public static var instance:PlayState;
	public static var currentSong:String = "tutorial";
	public static var currentDifficulty:String = "normal";

	public static var isStoryMode:Bool = false;
	public static var storyWeek:String = "week1";
	public static var storyPlaylist:Array<String> = [];
	public static var campaignScore:Int = 0;

	public var songData:Song;
	public var stage:Stage;

	public var boyfriend:Character;
	public var dad:Character;
	public var gf:Character;

	public var camGame:FlxCamera;
	public var camHUD:FlxCamera;
	public var camFollow:FlxObject;

	public var playerReceptors:Array<FlxSprite> = [];
	public var opponentReceptors:Array<FlxSprite> = [];

	public var allNotes:FlxTypedGroup<Note>;
	public var unspawnNotes:Array<SongNote> = [];

	public var health:Float = 1.0;
	public var songScore:Int = 0;
	public var songMisses:Int = 0;
	public var combo:Int = 0;
	public var totalNotesHit:Int = 0;
	public var totalNotesPlayed:Int = 0;
	public var ratingSum:Float = 0;

	public var songPosition:Float = 0;
	public var songLength:Float = 0;
	public var startedCountdown:Bool = false;
	public var startedSong:Bool = false;
	public var paused:Bool = false;
	public var endingSong:Bool = false;

	public var vocalsBF:FlxSound;
	public var vocalsDad:FlxSound;

	// HUD
	var healthBarBG:FlxSprite;
	var healthBar:FlxBar;
	var scoreTxt:FlxText;
	var timeBarBG:FlxSprite;
	var timeBar:FlxBar;
	var timeTxt:FlxText;
	var songPercent:Float = 0;
	var songNameTxt:FlxText;
	var judgementTxt:FlxText;
	var judgementTween:FlxTween;
	var scoreTxtTween:FlxTween;

	var defaultCamZoom:Float = 1.05;
	var startTimer:FlxTimer;

	static inline var NOTE_SPAWN_TIME:Float = 1800;
	static inline var HIT_WINDOW:Float = 166;
	static inline var MISS_WINDOW:Float = 200;

	static final SING_ANIMS:Array<String> = ["singLEFT", "singDOWN", "singUP", "singRIGHT"];
	static final DIR_CAPS:Array<String> = ["Left", "Down", "Up", "Right"];
	static final LANE_COLORS:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	public function new() {
		super();
		instance = this;
	}

	override public function create():Void {
		super.create();

		camGame = new FlxCamera();
		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camHUD, false);

		songData = Song.loadSong(currentSong, currentDifficulty);
		if (songData != null) {
			unspawnNotes = songData.notes.copy();
			Conductor.instance.bpm = songData.bpm > 0 ? songData.bpm : 100;
		} else {
			Conductor.instance.bpm = 100;
		}

		var playData:Dynamic = (songData != null && songData.metadata != null) ? songData.metadata.playData : null;
		var characters:Dynamic = playData != null ? Reflect.field(playData, "characters") : null;
		var stageName:String = (playData != null && Reflect.field(playData, "stage") != null)
			? Reflect.field(playData, "stage")
			: "mainStage";

		stage = new Stage(stageName);
		add(stage);
		defaultCamZoom = stage.defaultZoom;

		var bfName:String = (characters != null && Reflect.field(characters, "player") != null)
			? Reflect.field(characters, "player") : "bf";
		var dadName:String = (characters != null && Reflect.field(characters, "opponent") != null)
			? Reflect.field(characters, "opponent") : "dad";

		gf = new Character(stage.gfPos[0], stage.gfPos[1], "gf", false);
		dad = new Character(stage.dadPos[0], stage.dadPos[1], dadName, false);
		boyfriend = new Character(stage.bfPos[0], stage.bfPos[1], bfName, true);

		add(gf);
		add(dad);
		add(boyfriend);

		camFollow = new FlxObject();
		camFollow.setPosition(boyfriend.getMidpoint().x - 100, boyfriend.getMidpoint().y - 100);
		add(camFollow);

		camGame.follow(camFollow, FlxCameraFollowStyle.LOCKON, 0.04);
		camGame.zoom = defaultCamZoom;

		var strumY:Float = ClientPrefs.data.downScroll ? (FlxG.height - 150) : 50;
		var oppX:Float = 90;
		var plyX:Float = ClientPrefs.data.middleScroll ? (FlxG.width * 0.5 - 224) : (FlxG.width - 540);

		buildReceptors(oppX, strumY, opponentReceptors, ClientPrefs.data.middleScroll || !ClientPrefs.data.opponentStrums);
		buildReceptors(plyX, strumY, playerReceptors, false);

		allNotes = new FlxTypedGroup<Note>();
		allNotes.cameras = [camHUD];
		add(allNotes);

		buildHUD();
		startCountdown();
	}

	function buildReceptors(baseX:Float, yPos:Float, target:Array<FlxSprite>, hidden:Bool):Void {
		var strumPng = "assets/gameplay/notestyles/funkin/note-strumline.png";
		var strumXml = "assets/gameplay/notestyles/funkin/note-strumline.xml";
		var hasAtlas = assetExists(strumPng) && assetExists(strumXml);

		var sharedFrames:FlxAtlasFrames = hasAtlas ? FlxAtlasFrames.fromSparrow(strumPng, strumXml) : null;

		for (i in 0...4) {
			var spr = new FlxSprite(baseX + i * Note.noteWidth, yPos);
			if (sharedFrames != null) {
				spr.frames = sharedFrames;
				var dir = DIR_CAPS[i];
				spr.animation.addByPrefix("static", 'static$dir', 24, false);
				spr.animation.addByPrefix("pressed", 'press$dir', 24, false);
				spr.animation.addByPrefix("confirm", 'confirm$dir', 24, false);
				spr.animation.play("static");
				spr.setGraphicSize(Std.int(spr.width * 0.7));
				spr.updateHitbox();
			} else {
				spr.makeGraphic(96, 96, LANE_COLORS[i]);
				spr.alpha = 0.65;
			}
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.visible = !hidden;
			spr.cameras = [camHUD];
			target.push(spr);
			add(spr);
		}
	}

	function buildHUD():Void {
		var timeY:Float = ClientPrefs.data.downScroll ? (FlxG.height - 44) : 18;

		timeBarBG = new FlxSprite(0, timeY).makeGraphic(400, 18, FlxColor.BLACK);
		timeBarBG.screenCenter(X);
		timeBarBG.cameras = [camHUD];
		add(timeBarBG);

		timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, 392, 10, this, "songPercent", 0, 1);
		timeBar.createFilledBar(0xFF222222, 0xFFFFFFFF);
		timeBar.cameras = [camHUD];
		add(timeBar);

		timeTxt = new FlxText(0, timeY - 6, FlxG.width, "0:00", 24);
		timeTxt.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 24, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		timeTxt.cameras = [camHUD];
		add(timeTxt);

		var barY:Float = ClientPrefs.data.downScroll ? 55 : FlxG.height - 65;

		healthBarBG = new FlxSprite(0, barY).makeGraphic(604, 22, FlxColor.BLACK);
		healthBarBG.screenCenter(X);
		healthBarBG.cameras = [camHUD];
		add(healthBarBG);

		healthBar = new FlxBar(healthBarBG.x + 4, healthBarBG.y + 4, RIGHT_TO_LEFT, 596, 14, this, "health", 0, 2);
		healthBar.createFilledBar(0xFFFF0000, 0xFF66FF33);
		healthBar.cameras = [camHUD];
		add(healthBar);

		scoreTxt = new FlxText(0, barY + 26, FlxG.width, "Score: 0  |  Misses: 0  |  Rating: ?", 20);
		scoreTxt.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 20, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		scoreTxt.cameras = [camHUD];
		add(scoreTxt);

		songNameTxt = new FlxText(14, FlxG.height - 26, 500, '${currentSong.toUpperCase()} - ${currentDifficulty.toUpperCase()}', 16);
		songNameTxt.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 16, 0xFFDDDDDD, LEFT, OUTLINE, FlxColor.BLACK);
		songNameTxt.cameras = [camHUD];
		add(songNameTxt);

		judgementTxt = new FlxText(0, FlxG.height * 0.42, FlxG.width, "", 36);
		judgementTxt.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 36, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		judgementTxt.alpha = 0;
		judgementTxt.cameras = [camHUD];
		add(judgementTxt);

		if (ClientPrefs.data.hideHud) {
			timeBarBG.visible = false;
			timeBar.visible = false;
			timeTxt.visible = false;
			healthBarBG.visible = false;
			healthBar.visible = false;
			scoreTxt.visible = false;
			songNameTxt.visible = false;
		}
	}

	function assetExists(path:String):Bool {
		if (Assets.exists(path)) return true;
		#if sys
		if (FileSystem.exists(path)) return true;
		#end
		return false;
	}

	function startCountdown():Void {
		startedCountdown = true;
		var beatSec:Float = 60.0 / (Conductor.instance.bpm > 0 ? Conductor.instance.bpm : 100);
		songPosition = -beatSec * 5000.0;

		var swagCounter:Int = 0;
		var countdownBase = "assets/gameplay/notestyles/funkin/countdown";

		startTimer = new FlxTimer().start(beatSec, function(tmr:FlxTimer) {
			if (paused || endingSong) return;

			if (gf != null) gf.dance();
			if (dad != null) dad.dance();
			if (boyfriend != null) boyfriend.dance();

			switch (swagCounter) {
				case 0:
					playSoundSafe('$countdownBase/sound/intro-three.ogg');
				case 1:
					playSoundSafe('$countdownBase/sound/intro-two.ogg');
					spawnCountdownGraphic('$countdownBase/graphics/ready.png', beatSec);
				case 2:
					playSoundSafe('$countdownBase/sound/intro-one.ogg');
					spawnCountdownGraphic('$countdownBase/graphics/set.png', beatSec);
				case 3:
					playSoundSafe('$countdownBase/sound/intro-go.ogg');
					spawnCountdownGraphic('$countdownBase/graphics/go.png', beatSec);
				case 4:
					startSong();
			}
			swagCounter++;
		}, 5);
	}

	function playSoundSafe(path:String, vol:Float = 0.7):Void {
		if (assetExists(path)) {
			FlxG.sound.play(path, vol);
		}
	}

	function spawnCountdownGraphic(imgPath:String, duration:Float):Void {
		if (!assetExists(imgPath)) return;
		var spr = new FlxSprite().loadGraphic(imgPath);
		spr.scrollFactor.set();
		spr.cameras = [camHUD];
		spr.screenCenter();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);

		FlxTween.tween(spr, { y: spr.y + 40, alpha: 0 }, duration, {
			ease: FlxEase.cubeInOut,
			onComplete: function(_) {
				spr.destroy();
			}
		});
	}

	function loadSoundSafe(path:String):FlxSound {
		if (!assetExists(path)) return null;
		var snd = new FlxSound();
		snd.loadEmbedded(path, false, false);
		FlxG.sound.list.add(snd);
		return snd;
	}

	function startSong():Void {
		stopSongAudio();

		var base = 'assets/gameplay/songs/$currentSong';
		var instPath = '$base/Inst.ogg';
		if (assetExists(instPath)) {
			FlxG.sound.playMusic(instPath, 1.0, false);
			if (FlxG.sound.music != null) {
				FlxG.sound.music.onComplete = endSong;
				songLength = FlxG.sound.music.length;
			}
		}

		vocalsBF = loadSoundSafe('$base/Voices-bf.ogg');
		if (vocalsBF == null) vocalsBF = loadSoundSafe('$base/Voices.ogg');
		if (vocalsBF != null) vocalsBF.play();

		vocalsDad = loadSoundSafe('$base/Voices-dad.ogg');
		if (vocalsDad != null) vocalsDad.play();

		songPosition = 0;
		startedSong = true;
	}

	public static function stopSongAudio():Void {
		if (FlxG.sound.music != null) {
			FlxG.sound.music.onComplete = null;
			FlxG.sound.music.stop();
		}
		if (instance != null) {
			if (instance.vocalsBF != null) instance.vocalsBF.stop();
			if (instance.vocalsDad != null) instance.vocalsDad.stop();
		}
	}

	public function pauseAudio():Void {
		paused = true;
		if (startTimer != null) startTimer.active = false;
		if (FlxG.sound.music != null) FlxG.sound.music.pause();
		if (vocalsBF != null) vocalsBF.pause();
		if (vocalsDad != null) vocalsDad.pause();
	}

	public function resumeAudio():Void {
		paused = false;
		if (startTimer != null) startTimer.active = true;
		if (FlxG.sound.music != null) FlxG.sound.music.resume();
		if (vocalsBF != null && FlxG.sound.music != null) {
			vocalsBF.time = FlxG.sound.music.time;
			vocalsBF.resume();
		}
		if (vocalsDad != null && FlxG.sound.music != null) {
			vocalsDad.time = FlxG.sound.music.time;
			vocalsDad.resume();
		}
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		if (paused || endingSong) return;

		if (startedSong) {
			if (FlxG.sound.music != null && FlxG.sound.music.playing) {
				songPosition = FlxG.sound.music.time;
				if (songLength <= 0 && FlxG.sound.music.length > 0) songLength = FlxG.sound.music.length;
			} else {
				songPosition += elapsed * 1000.0;
			}

			if (songLength > 0) {
				songPercent = FlxMath.bound(songPosition / songLength, 0, 1);
				var remSec = Math.max(0, Math.floor((songLength - songPosition) / 1000.0));
				var mins = Math.floor(remSec / 60);
				var secs = Std.int(remSec % 60);
				timeTxt.text = '$mins:' + (secs < 10 ? '0$secs' : '$secs');
			}
		} else if (startedCountdown) {
			songPosition += elapsed * 1000.0;
		}

		// Pause check
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		if ((FlxG.keys.justPressed.ENTER && !FlxG.keys.pressed.ALT)
			|| FlxG.keys.justPressed.ESCAPE
			|| (gp != null && gp.justPressed.START)) {
			pauseAudio();
			openSubState(new PauseSubState());
			return;
		}

		// Reset check
		if (!ClientPrefs.data.noReset && FlxG.keys.justPressed.R) {
			health = 0;
		}

		// Spawn notes ahead of songPosition
		while (unspawnNotes.length > 0 && unspawnNotes[0].t - songPosition < NOTE_SPAWN_TIME) {
			var sn = unspawnNotes.shift();
			var note = new Note(sn.t, sn.d, null, false);
			var isPlayerNote = (sn.d < 4);
			var lane = sn.d % 4;
			var receptors = isPlayerNote ? playerReceptors : opponentReceptors;
			if (lane >= 0 && lane < receptors.length) {
				note.x = receptors[lane].x;
				note.visible = receptors[lane].visible;
			}
			allNotes.add(note);
		}

		// Scroll & auto-hit opponent notes
		var speed = (songData != null ? songData.speed : 1.0) * ClientPrefs.data.scrollSpeed * 0.45;
		var downScroll = ClientPrefs.data.downScroll;

		allNotes.forEachAlive(function(note:Note) {
			var isPlayerNote = (note.noteData < 4);
			var lane = note.noteData % 4;
			var receptors = isPlayerNote ? playerReceptors : opponentReceptors;
			var targetY = (lane < receptors.length) ? receptors[lane].y : 50.0;
			var dist = (note.strumTime - songPosition) * speed;

			note.y = downScroll ? (targetY - dist) : (targetY + dist);

			if (!isPlayerNote && !note.wasGoodHit && note.strumTime <= songPosition) {
				note.wasGoodHit = true;
				if (dad != null) dad.playAnim(SING_ANIMS[lane], true);
				if (lane < opponentReceptors.length && opponentReceptors[lane].animation != null) {
					opponentReceptors[lane].animation.play("confirm", true);
				}
				note.kill();
				allNotes.remove(note, true);
			} else if (isPlayerNote && !note.wasGoodHit && songPosition - note.strumTime > MISS_WINDOW) {
				noteMiss(lane);
				note.kill();
				allNotes.remove(note, true);
			}
		});

		// Reset opponent confirm anims back to static when finished
		for (r in opponentReceptors) {
			if (r.animation != null && r.animation.curAnim != null && r.animation.curAnim.name == "confirm" && r.animation.curAnim.finished) {
				r.animation.play("static");
			}
		}

		handleInput();

		// Camera zoom lerp
		camGame.zoom = FlxMath.lerp(defaultCamZoom, camGame.zoom, Math.exp(-elapsed * 6));
		camHUD.zoom = FlxMath.lerp(1.0, camHUD.zoom, Math.exp(-elapsed * 6));

		if (health <= 0) {
			health = 0;
			openSubState(new GameOverSubState());
		}
	}

	function handleInput():Void {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		var justPressed:Array<Bool> = [
			FlxG.keys.justPressed.LEFT  || FlxG.keys.justPressed.A || (gp != null && (gp.justPressed.DPAD_LEFT  || gp.justPressed.X)),
			FlxG.keys.justPressed.DOWN  || FlxG.keys.justPressed.S || (gp != null && (gp.justPressed.DPAD_DOWN  || gp.justPressed.A)),
			FlxG.keys.justPressed.UP    || FlxG.keys.justPressed.W || (gp != null && (gp.justPressed.DPAD_UP    || gp.justPressed.Y)),
			FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D || (gp != null && (gp.justPressed.DPAD_RIGHT || gp.justPressed.B))
		];
		var held:Array<Bool> = [
			FlxG.keys.pressed.LEFT  || FlxG.keys.pressed.A || (gp != null && (gp.pressed.DPAD_LEFT  || gp.pressed.X)),
			FlxG.keys.pressed.DOWN  || FlxG.keys.pressed.S || (gp != null && (gp.pressed.DPAD_DOWN  || gp.pressed.A)),
			FlxG.keys.pressed.UP    || FlxG.keys.pressed.W || (gp != null && (gp.pressed.DPAD_UP    || gp.pressed.Y)),
			FlxG.keys.pressed.RIGHT || FlxG.keys.pressed.D || (gp != null && (gp.pressed.DPAD_RIGHT || gp.pressed.B))
		];

		#if mobile
		for (touch in FlxG.touches.list) {
			var lane = Std.int(FlxMath.bound(Math.floor((touch.viewX / FlxG.width) * 4), 0, 3));
			if (touch.justPressed) justPressed[lane] = true;
			if (touch.pressed) held[lane] = true;
		}
		#end

		for (lane in 0...4) {
			if (lane < playerReceptors.length && playerReceptors[lane].animation != null) {
				if (justPressed[lane]) {
					playerReceptors[lane].animation.play("pressed", true);
				} else if (!held[lane]) {
					playerReceptors[lane].animation.play("static");
				}
			}

			if (!justPressed[lane]) continue;

			var bestNote:Note = null;
			var bestDiff:Float = HIT_WINDOW + 1;
			allNotes.forEachAlive(function(n:Note) {
				if (n.noteData == lane && !n.wasGoodHit) {
					var diff = Math.abs(n.strumTime - songPosition);
					if (diff <= HIT_WINDOW && diff < bestDiff) {
						bestDiff = diff;
						bestNote = n;
					}
				}
			});

			if (bestNote != null) {
				goodNoteHit(bestNote, bestDiff);
			} else if (!ClientPrefs.data.ghostTapping && startedSong) {
				noteMiss(lane);
			}
		}
	}

	function goodNoteHit(note:Note, diff:Float):Void {
		note.wasGoodHit = true;
		var lane = note.noteData % 4;

		var ratingKey = "sick";
		var ratingLabel = "SICK!!";
		var ratingWeight = 1.0;
		var scoreAdd = 350;
		var color = 0xFF00FFFF;

		if (diff > 135) {
			ratingKey = "shit";
			ratingLabel = "SHIT";
			ratingWeight = 0.25;
			scoreAdd = 50;
			color = 0xFFFF4444;
		} else if (diff > 90) {
			ratingKey = "bad";
			ratingLabel = "BAD";
			ratingWeight = 0.5;
			scoreAdd = 100;
			color = 0xFFFFAA00;
		} else if (diff > 45) {
			ratingKey = "good";
			ratingLabel = "GOOD!";
			ratingWeight = 0.75;
			scoreAdd = 200;
			color = 0xFF55FF55;
		}

		combo++;
		totalNotesPlayed++;
		totalNotesHit++;
		ratingSum += ratingWeight;
		songScore += scoreAdd;
		health = Math.min(2.0, health + 0.045);

		if (boyfriend != null) boyfriend.playAnim(SING_ANIMS[lane], true);
		if (lane < playerReceptors.length && playerReceptors[lane].animation != null) {
			playerReceptors[lane].animation.play("confirm", true);
		}
		HapticUtil.vibrateFor(0, 0.25, 0.25, 18);

		spawnRatingPopup(ratingKey, ratingLabel, color);
		updateScoreText();

		note.kill();
		allNotes.remove(note, true);
	}

	function noteMiss(lane:Int):Void {
		combo = 0;
		songMisses++;
		totalNotesPlayed++;
		songScore -= 10;
		health = Math.max(0, health - 0.09);

		if (boyfriend != null) boyfriend.playAnim(SING_ANIMS[lane] + "miss", true);
		HapticUtil.vibrateFor(0, 0.6, 0.6, 40);

		showJudgement("MISS", 0xFFFF3333);
		updateScoreText();
	}

	function spawnRatingPopup(ratingKey:String, fallbackLabel:String, color:Int):Void {
		if (ClientPrefs.data.hideHud) return;
		var popupPath = 'assets/gameplay/notestyles/funkin/popup/$ratingKey.png';
		if (assetExists(popupPath)) {
			var spr = new FlxSprite(FlxG.width * 0.55 - 40, FlxG.height * 0.4).loadGraphic(popupPath);
			spr.setGraphicSize(Std.int(spr.width * 0.7));
			spr.updateHitbox();
			spr.acceleration.y = 550;
			spr.velocity.y = -FlxG.random.int(140, 175);
			spr.velocity.x = -FlxG.random.int(0, 10);
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [camHUD];
			add(spr);

			FlxTween.tween(spr, { alpha: 0 }, 0.25, {
				startDelay: 0.35,
				onComplete: function(_) spr.destroy()
			});

			// Combo digits
			var comboStr = Std.string(combo);
			while (comboStr.length < 3) comboStr = "0" + comboStr;
			for (i in 0...comboStr.length) {
				var dPath = 'assets/gameplay/notestyles/funkin/popup/digit-${comboStr.charAt(i)}.png';
				if (!assetExists(dPath)) continue;
				var num = new FlxSprite((FlxG.width * 0.55 - 90) + (43 * i), FlxG.height * 0.5).loadGraphic(dPath);
				num.setGraphicSize(Std.int(num.width * 0.5));
				num.updateHitbox();
				num.acceleration.y = FlxG.random.int(200, 300);
				num.velocity.y = -FlxG.random.int(140, 160);
				num.velocity.x = FlxG.random.float(-5, 5);
				num.antialiasing = ClientPrefs.data.antialiasing;
				num.cameras = [camHUD];
				add(num);

				FlxTween.tween(num, { alpha: 0 }, 0.25, {
					startDelay: 0.4,
					onComplete: function(_) num.destroy()
				});
			}
		} else {
			showJudgement('$fallbackLabel\n${combo}x', color);
		}
	}

	function showJudgement(label:String, color:Int):Void {
		if (ClientPrefs.data.hideHud) return;
		judgementTxt.text = label;
		judgementTxt.color = color;
		judgementTxt.alpha = 1.0;
		judgementTxt.y = FlxG.height * 0.42;
		if (judgementTween != null) judgementTween.cancel();
		judgementTween = FlxTween.tween(judgementTxt, { alpha: 0, y: judgementTxt.y - 25 }, 0.45);
	}

	function updateScoreText():Void {
		var acc:Float = totalNotesPlayed > 0 ? Math.round((ratingSum / totalNotesPlayed) * 10000) / 100 : 0;
		var grade = totalNotesPlayed == 0 ? "?" : (acc >= 95 ? "S" : acc >= 85 ? "A" : acc >= 70 ? "B" : acc >= 55 ? "C" : "D");
		scoreTxt.text = 'Score: $songScore  |  Misses: $songMisses  |  Rating: $grade (${acc}%)';

		if (ClientPrefs.data.scoreZoom) {
			if (scoreTxtTween != null) scoreTxtTween.cancel();
			scoreTxt.scale.set(1.075, 1.075);
			scoreTxtTween = FlxTween.tween(scoreTxt.scale, { x: 1, y: 1 }, 0.2);
		}
	}

	override public function beatHit(beat:Int):Void {
		super.beatHit(beat);
		if (gf != null) gf.dance();
		if (boyfriend != null && (boyfriend.animation.curAnim == null || !StringTools.startsWith(boyfriend.animation.curAnim.name, "sing"))) {
			boyfriend.dance();
		}
		if (dad != null && (dad.animation.curAnim == null || !StringTools.startsWith(dad.animation.curAnim.name, "sing"))) {
			dad.dance();
		}
		if (ClientPrefs.data.camZooms && beat % 4 == 0) {
			camGame.zoom += 0.025;
			camHUD.zoom += 0.03;
		}
	}

	function endSong():Void {
		if (endingSong) return;
		endingSong = true;
		stopSongAudio();

		var acc:Float = totalNotesPlayed > 0 ? (ratingSum / totalNotesPlayed) : 1.0;
		Highscore.saveScore(currentSong, songScore, currentDifficulty, acc);

		if (isStoryMode) {
			campaignScore += songScore;
			storyPlaylist.shift();
			if (storyPlaylist.length > 0) {
				currentSong = storyPlaylist[0];
				FlxG.resetState();
				return;
			} else {
				Highscore.saveWeekScore(storyWeek, campaignScore, currentDifficulty);
				MusicBeatState.switchState(() -> new StoryMenuState());
				return;
			}
		}

		MusicBeatState.switchState(() -> new FreeplayState());
	}

	override public function destroy():Void {
		if (startTimer != null) startTimer.cancel();
		stopSongAudio();
		super.destroy();
	}
}
