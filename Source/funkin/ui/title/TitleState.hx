package funkin.ui.title;

import funkin.ui.mainmenu.MainMenuState;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import funkin.util.HapticUtil;
import funkin.util.ScreenDimmer;
import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.system.scaleModes.FillScaleMode;
import funkin.Conductor;
import funkin.ui.Alphabet;
import funkin.ui.title.AttractState;
import openfl.utils.Assets;

/** Title screen adapted to the assets and APIs available in CreamEngine. */
class TitleState extends FlxState {
	public static var instance:TitleState;
	public static var initialized:Bool = false;
	public static var startInAttract:Bool = false;
	public static var startSlideUp:Bool = false;
	public static var onStart:Void->Void;
	public static var savedWindowX:Int = -1;
	public static var savedWindowY:Int = -1;
	static var globalKeysHooked:Bool = false;
	static var lastToggleTime:Float = 0;

	public static function restoreWindowPosition():Void {
		#if (cpp && windows)
		var window = openfl.Lib.application.window;
		if (window == null) return;

		if (savedWindowX >= 0 && savedWindowY >= 0) {
			window.move(savedWindowX, savedWindowY);
		} else {
			var display = window.display;
			if (display != null) {
				var cx:Int = Std.int(display.bounds.x + (display.bounds.width - window.width) / 2);
				var cy:Int = Std.int(display.bounds.y + (display.bounds.height - window.height) / 2);
				window.move(cx, cy);
			}
		}
		#end
	}

	public static function toggleFullscreen():Void {
		var currentTime = haxe.Timer.stamp();
		if (currentTime - lastToggleTime < 0.35) return;
		lastToggleTime = currentTime;

		var window = openfl.Lib.application.window;
		if (window == null) return;

		var newFullscreen = !window.fullscreen;
		window.fullscreen = newFullscreen;
		FlxG.fullscreen = newFullscreen;

		if (!newFullscreen) {
			ScreenDimmer.finish();
			restoreWindowPosition();
		} else {
			var display = window.display;
			if (display != null) {
				ScreenDimmer.keepSecondaryOnly(Std.int(display.bounds.x), Std.int(display.bounds.y), Std.int(display.bounds.width), Std.int(display.bounds.height));
			} else {
				ScreenDimmer.keepSecondaryOnly(-99999, -99999, 0, 0);
			}
		}
	}

	public static function initGlobalKeys():Void {
		if (globalKeysHooked) return;
		globalKeysHooked = true;
		FlxG.signals.preUpdate.add(function() {
			if (FlxG.keys != null) {
				if (FlxG.keys.justPressed.F11 || (FlxG.keys.pressed.ALT && FlxG.keys.justPressed.ENTER) || (FlxG.keys.justPressed.ALT && FlxG.keys.pressed.ENTER)) {
					toggleFullscreen();
				}
			}
		});
	}

	var logo:FlxSprite;
	var girlfriend:FlxSprite;
	var prompt:FlxSprite;
	var newgroundsLogo:FlxSprite;
	var introCover:FlxSprite;
	var creditTexts:Array<Alphabet> = [];
	var introLines:Array<String> = [];
	var wackyText:Array<String> = ["Friday", "Night Funkin"];
	var lastIntroBeat:Int = 0;
	var danceLeft:Bool = false;
	var skippedIntro:Bool = false;
	var introStarted:Bool = false;
	var transitioning:Bool = false;
	var promptTime:Float = 0;
	var attractTimer:FlxTimer;

	override public function create():Void {
		instance = this;
		super.create();
		initGlobalKeys();

		#if (cpp && windows)
		var win = openfl.Lib.application.window;
		if (win != null && !win.fullscreen && savedWindowX < 0) {
			savedWindowX = win.x;
			savedWindowY = win.y;
		}
		#end

		if (startSlideUp) {
			startSlideUp = false;
			#if (cpp && windows)
			var window = openfl.Lib.application.window;
			if (window != null) {
				var display = window.display;
				var targetY:Int = (display != null) ? Std.int(display.bounds.y + display.bounds.height + 60) : 1200;
				var finalY:Int = (savedWindowY >= 0) ? savedWindowY : ((display != null) ? Std.int(display.bounds.y + (display.bounds.height - window.height) / 2) : 100);
				var finalX:Int = (savedWindowX >= 0) ? savedWindowX : ((display != null) ? Std.int(display.bounds.x + (display.bounds.width - window.width) / 2) : 100);

				window.move(finalX, targetY);
				ScreenDimmer.start();
				ScreenDimmer.setAlpha(1.0);

				FlxTween.num(1.0, 0.0, 1.4, { ease: FlxEase.quadOut }, function(progress:Float) {
					window.move(finalX, Std.int(finalY + (targetY - finalY) * progress));
					ScreenDimmer.setAlpha(progress);
				}).onComplete = function(_) {
					ScreenDimmer.finish();
					restoreWindowPosition();
				};
			}
			#end
		}

		if (startInAttract) {
			startInAttract = false;
			FlxG.switchState(() -> new AttractState());
			return;
		}
		FlxG.scaleMode = new FillScaleMode();

		var background = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		background.scrollFactor.set();
		add(background);

		Conductor.instance.onBeatHit = onBeatHit;
		introLines = loadIntroLines();
		if (introLines.length > 0) {
			var randomLine = FlxG.random.getObject(introLines);
			wackyText = randomLine.split("--");
			if (wackyText.length < 2) wackyText = [randomLine, "Friday Night Funkin"];
		}

		if (initialized) {
			startIntro();
		} else {
			new FlxTimer().start(1, function(_:FlxTimer) startIntro());
		}
	}

	function startIntro():Void {
		if (introStarted) return;
		introStarted = true;

		if (Conductor.instance.music == null) {
			var music = Conductor.instance.play("assets/ui/main-menu/freaky-menu", "freaky-menu");
			if (music != null) music.fadeIn(4, 0, 1);
		}

		persistentUpdate = true;

		logo = new FlxSprite(-150, -100);
		logo.frames = FlxAtlasFrames.fromSparrow(
			"assets/ui/title/logo-bumpin.png",
			"assets/ui/title/logo-bumpin.xml"
		);
		logo.animation.addByPrefix("bump", "logo bumpin", 24, false);
		logo.animation.play("bump");
		logo.updateHitbox();
		add(logo);

		girlfriend = new FlxSprite(FlxG.width * 0.4, FlxG.height * 0.07);
		girlfriend.frames = FlxAtlasFrames.fromSparrow(
			"assets/ui/title/gf-dance-title.png",
			"assets/ui/title/gf-dance-title.xml"
		);
		girlfriend.animation.addByIndices("danceLeft", "gfDance", [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], "", 24, false);
		girlfriend.animation.addByIndices("danceRight", "gfDance", [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], "", 24, false);
		girlfriend.animation.play("danceLeft");
		add(girlfriend);

		var promptScale = 0.48;
		prompt = new FlxSprite((FlxG.width - 1480 * promptScale) * 0.5, FlxG.height * 0.82);
		prompt.frames = loadPromptFrames();
		prompt.animation.add("idle", [0, 1, 2, 3], 8, true);
		prompt.animation.play("idle");
		prompt.scale.set(promptScale, promptScale);
		add(prompt);

		introCover = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		introCover.scrollFactor.set();
		add(introCover);

		newgroundsLogo = new FlxSprite(0, FlxG.height * 0.52);
		newgroundsLogo.loadGraphic("assets/ui/title/newgrounds-logo.png");
		newgroundsLogo.setGraphicSize(Std.int(newgroundsLogo.width * 0.8));
		newgroundsLogo.updateHitbox();
		newgroundsLogo.screenCenter(X);
		newgroundsLogo.visible = false;
		add(newgroundsLogo);

		lastIntroBeat = Conductor.instance.curBeat;
		if (initialized) skipIntro();
		else initialized = true;

		#if (cpp && windows)
		attractTimer = new FlxTimer().start(37.5, function(_:FlxTimer) moveToAttract());
		#end
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);
		promptTime += elapsed;
		if (prompt != null && skippedIntro) {
			prompt.alpha = 0.55 + 0.45 * Math.sin(promptTime * 3.2);
		}

		if (FlxG.keys.justPressed.ESCAPE) {
			ScreenDimmer.finish();
			openfl.Lib.application.window.close();
			return;
		}

		var gp = FlxG.gamepads.lastActive;
		var acceptPressed = (FlxG.keys.justPressed.ENTER && !FlxG.keys.pressed.ALT)
			|| FlxG.keys.justPressed.SPACE
			|| (gp != null && (gp.justPressed.A || gp.justPressed.START));

		if (acceptPressed && introStarted) {
			if (!skippedIntro) {
				skipIntro();
			} else if (!transitioning) {
				transitioning = true;
				#if (cpp && windows)
				if (attractTimer != null) attractTimer.cancel();
				#end
				if (prompt != null) prompt.animation.play("idle", true);
				FlxG.sound.play("assets/ui/main-menu/confirm-menu.ogg");
				FlxG.camera.flash(FlxColor.WHITE, 0.5);
				new FlxTimer().start(0.5, function(_:FlxTimer) {
					if (onStart != null) onStart();
					else FlxG.switchState(() -> new MainMenuState());
				});
			}
		}
	}

	public static function moveToAttract():Void {
		trace("TitleState.moveToAttract() called statically from mod/script!");
		if (instance != null && instance.exists && flixel.FlxG.camera != null) {
			instance.moveToAttractInstance();
		} else if (FlxG.game != null && FlxG.state != null && Std.isOfType(FlxG.state, TitleState) && FlxG.camera != null) {
			cast(FlxG.state, TitleState).moveToAttractInstance();
		} else {
			startInAttract = true;
		}
	}

	public function moveToAttractInstance():Void {
		if (transitioning) return;
		transitioning = true;
		#if (cpp && windows)
		if (attractTimer != null) attractTimer.cancel();
		#end
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(1.6, 0);

		#if (cpp && windows)
		var window = openfl.Lib.application.window;
		if (window != null && !window.fullscreen) {
			if (savedWindowX < 0) savedWindowX = window.x;
			if (savedWindowY < 0) savedWindowY = window.y;
			var startX = window.x;
			var startY = window.y;
			var display = window.display;
			var targetY:Int = (display != null) ? Std.int(display.bounds.y + display.bounds.height + 60) : (startY + 1200);

			ScreenDimmer.start();
			FlxTween.num(0.0, 1.0, 1.6, { ease: FlxEase.quadIn }, function(progress:Float) {
				window.move(startX, Std.int(startY + (targetY - startY) * progress));
				ScreenDimmer.setAlpha(progress);
			}).onComplete = function(_) {
				restoreWindowPosition();
				window.fullscreen = true;
				FlxG.fullscreen = true;
				var disp = window.display;
				if (disp != null) {
					ScreenDimmer.keepSecondaryOnly(Std.int(disp.bounds.x), Std.int(disp.bounds.y), Std.int(disp.bounds.width), Std.int(disp.bounds.height));
				} else {
					ScreenDimmer.keepSecondaryOnly(-99999, -99999, 0, 0);
				}
				FlxG.switchState(() -> new AttractState());
			};
			return;
		}
		#end

		var window = openfl.Lib.application.window;
		if (window != null) {
			window.fullscreen = true;
		}
		FlxG.fullscreen = true;
		FlxG.switchState(() -> new AttractState());
	}

	function onBeatHit(beat:Int):Void {
		if (!introStarted) return;

		if (!skippedIntro) {
			for (currentBeat in (lastIntroBeat + 1)...(beat + 1)) {
				switch (currentBeat) {
					case 1: showCredits(["The", "Funkin Crew Inc"]);
					case 3: addCredit("presents");
					case 4: clearCredits();
					case 5: showCredits(["In association", "with"]);
					case 7:
						addCredit("newgrounds");
						if (newgroundsLogo != null) newgroundsLogo.visible = true;
					case 8:
						clearCredits();
						if (newgroundsLogo != null) newgroundsLogo.visible = false;
					case 9: showCredits([wackyText[0]]);
					case 11: addCredit(wackyText[1]);
					case 12: clearCredits();
					case 13: addCredit("Friday");
					case 14: addCredit("Night");
					case 15: addCredit("Funkin");
					case 16: skipIntro();
				}
			}
			lastIntroBeat = beat;
		}

		if (skippedIntro) {
			if (logo != null) logo.animation.play("bump", true);
			danceLeft = !danceLeft;
			if (girlfriend != null) girlfriend.animation.play(danceLeft ? "danceRight" : "danceLeft");
		}
	}

	function showCredits(lines:Array<String>):Void {
		clearCredits();
		for (line in lines) addCredit(line);
		HapticUtil.vibrateFor(0, 0.2, 0.2, 100);
	}

	function addCredit(value:String):Void {
		var text = new Alphabet(FlxG.width * 0.5, 190 + creditTexts.length * 70, value, true);
		text.setScale(0.85);
		text.setAlignmentFromString("center");
		creditTexts.push(text);
		add(text);
		HapticUtil.vibrateFor(0, 0.1, 0.1, 100);
	}

	function loadPromptFrames():FlxAtlasFrames {
		var atlasPath = "assets/ui/title/title-screen-text";
		var atlas:Dynamic = haxe.Json.parse(Assets.getText(atlasPath + "/spritemap1.json"));
		var frames = new FlxAtlasFrames(FlxG.bitmap.add(atlasPath + "/spritemap1.png"));
		var sprites:Array<Dynamic> = cast atlas.ATLAS.SPRITES;
		for (entry in sprites) {
			var sprite = entry.SPRITE;
			frames.addAtlasFrame(
				FlxRect.get(sprite.x, sprite.y, sprite.w, sprite.h),
				FlxPoint.get(sprite.w, sprite.h),
				FlxPoint.get(),
				Std.string(sprite.name)
			);
		}
		return frames;
	}

	function clearCredits():Void {
		for (text in creditTexts) {
			remove(text, true);
			text.destroy();
		}
		creditTexts = [];
	}

	function skipIntro():Void {
		if (skippedIntro) return;
		skippedIntro = true;
		clearCredits();
		if (newgroundsLogo != null) {
			remove(newgroundsLogo, true);
			newgroundsLogo.destroy();
			newgroundsLogo = null;
		}
		if (introCover != null) {
			remove(introCover, true);
			introCover.destroy();
			introCover = null;
		}
		FlxG.camera.flash(FlxColor.WHITE, 1);
	}

	function loadIntroLines():Array<String> {
		var path = "assets/ui/title/intro-text.txt";
		if (!Assets.exists(path)) return [];
		return Assets.getText(path).split("\n").map(function(line) return StringTools.trim(line)).filter(function(line) return line != "");
	}

	override public function destroy():Void {
		if (attractTimer != null) attractTimer.cancel();
		Conductor.instance.onBeatHit = null;
		super.destroy();
	}
}
