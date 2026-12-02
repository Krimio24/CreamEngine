package funkin.ui.story;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.FlxCamera;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.effects.FlxFlicker;
import flixel.input.gamepad.FlxGamepad;
import openfl.display.Shape;
import openfl.display.BitmapData;
import funkin.play.PlayState;
import funkin.ui.mainmenu.MainMenuState;
import funkin.backend.Highscore;
import funkin.util.HapticUtil;
import funkin.Conductor;

typedef WeekDef = {
	var id:String;
	var title:String;
	var image:String;
	var tracks:Array<String>;
	var trackDisplay:String;
	var chars:Array<String>;
}

/**
 * Story Menu State recreated faithfully from Figma "TV - 2" design (Page 1).
 * Features:
 * - Left angled cut panel with weeks list (Week 4, Week 5, Week 6, Week 7, Weekend 1)
 * - Animated selector arrow `>`
 * - Top title and score / instruction pill
 * - Character sticker display (Senpai, GF, BF) with beat bouncing
 * - Bottom tracklist pill and interactive difficulty selector `< HARD >`
 */
class StoryMenuState extends FlxState {
	static var rememberedWeekIndex:Int = 2; // Default to Week 6 as in Figma
	static var rememberedDifficultyIndex:Int = 2; // Default to HARD as in Figma

	var bg:FlxSprite;
	var darkOverlay:FlxSprite;
	var leftPanel:FlxSprite;
	var topTitle:FlxText;

	var scorePill:FlxSprite;
	var scoreText:FlxText;

	var weeksGroup:FlxTypedGroup<FlxSprite>;
	var weekSprites:Array<FlxSprite> = [];
	var arrow:FlxSprite;
	var arrowTween:FlxTween;

	var stickerLeft:FlxSprite;
	var stickerCenter:FlxSprite;
	var stickerRight:FlxSprite;

	var trackPill:FlxSprite;
	var trackText:FlxText;

	var diffArrowLeft:FlxText;
	var diffArrowRight:FlxText;
	var diffText:FlxText;
	var diffContainer:FlxSprite;

	var selectedWeek:Int = 2;
	var selectedDifficulty:Int = 2;
	var selectedCharacter:String = "bf";
	var canInteract:Bool = true;

	final difficulties:Array<String> = ["EASY", "NORMAL", "HARD", "ERECT"];

	final weeks:Array<WeekDef> = [
		{
			id: "week4",
			title: "MOMMY MUST MURDER",
			image: "assets/ui/story-menu/week4.png",
			tracks: ["satin-panties", "high", "milf"],
			trackDisplay: "Satin Panties, High, MILF",
			chars: ["sticker-senpai", "sticker-gf", "sticker-bf"]
		},
		{
			id: "week5",
			title: "RED SNOW",
			image: "assets/ui/story-menu/week5.png",
			tracks: ["cocoa", "eggnog", "winter-horrorland"],
			trackDisplay: "Cocoa, Eggnog, Winter Horrorland",
			chars: ["sticker-senpai", "sticker-gf", "sticker-bf"]
		},
		{
			id: "week6",
			title: "HATING SIMULATOR FT. MOAWLING",
			image: "assets/ui/story-menu/week6.png",
			tracks: ["senpai", "roses", "thorns"],
			trackDisplay: "Senpai, Roses, Thorns",
			chars: ["sticker-senpai", "sticker-gf", "sticker-bf"]
		},
		{
			id: "week7",
			title: "TANKMAN",
			image: "assets/ui/story-menu/week7.png",
			tracks: ["ugh", "guns", "stress"],
			trackDisplay: "Ugh, Guns, Stress",
			chars: ["sticker-senpai", "sticker-gf", "sticker-bf"]
		},
		{
			id: "weekend1",
			title: "DUE PROCESS",
			image: "assets/ui/story-menu/weekend1.png",
			tracks: ["darnell", "lit-up", "2hot", "blazin"],
			trackDisplay: "Darnell, Lit Up, 2hot, Blazin",
			chars: ["sticker-senpai", "sticker-gf", "sticker-bf"]
		}
	];

	override public function create():Void {
		super.create();

		FlxG.cameras.reset(new FlxCamera());

		if (FlxG.sound.music == null || !FlxG.sound.music.playing) {
			var music = Conductor.instance.play("assets/ui/main-menu/freaky-menu", "freaky-menu");
			if (music != null) music.fadeIn(2, 0, 1);
		}

		Conductor.instance.onBeatHit = onBeatHit;

		// 1. Sticker collage background
		bg = new FlxSprite(0, 0);
		bg.loadGraphic("assets/ui/story-menu/tv2-bg.png");
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.antialiasing = true;
		add(bg);

		// Dark overlay over the background pattern (rgba 0,0,0,0.58)
		darkOverlay = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		darkOverlay.alpha = 0.55;
		add(darkOverlay);

		// 2. Angled left black panel from Figma shapes.svg
		var panelShape = new Shape();
		panelShape.graphics.beginFill(0xFF000000);
		var panelWidth:Float = FlxG.width * 0.43;
		panelShape.graphics.moveTo(0, 0);
		panelShape.graphics.lineTo(panelWidth, 0);
		panelShape.graphics.lineTo(panelWidth - 100, FlxG.height);
		panelShape.graphics.lineTo(0, FlxG.height);
		panelShape.graphics.endFill();

		var panelBmp = new BitmapData(Std.int(panelWidth + 10), FlxG.height, true, 0x00000000);
		panelBmp.draw(panelShape);
		leftPanel = new FlxSprite(0, 0, panelBmp);
		add(leftPanel);

		// 3. Top left title
		topTitle = new FlxText(18, 12, 500, "HATING SIMULATOR FT. MOAWLING", 18);
		topTitle.font = "assets/ui/fonts/Inconsolata Bold.ttf";
		topTitle.color = FlxColor.WHITE;
		add(topTitle);

		// 4. Top right score / instruction pill
		var pillW:Int = 570;
		var pillH:Int = 44;
		var scorePillShape = new Shape();
		scorePillShape.graphics.beginFill(0xFF000000);
		scorePillShape.graphics.drawRoundRect(0, 0, pillW, pillH, 16, 16);
		scorePillShape.graphics.endFill();
		var scorePillBmp = new BitmapData(pillW, pillH, true, 0x00000000);
		scorePillBmp.draw(scorePillShape);

		scorePill = new FlxSprite(FlxG.width - pillW - 25, 12, scorePillBmp);
		add(scorePill);

		scoreText = new FlxText(scorePill.x, scorePill.y + 11, pillW, "Score: 50000  |  Press [TAB] to change character", 16);
		scoreText.alignment = "center";
		scoreText.font = "assets/ui/fonts/Inconsolata Bold.ttf";
		scoreText.color = FlxColor.WHITE;
		add(scoreText);

		// 5. Left weeks group
		weeksGroup = new FlxTypedGroup<FlxSprite>();
		add(weeksGroup);

		var weekYPositions:Array<Float> = [70, 150, 230, 315, 395];

		for (i in 0...weeks.length) {
			var w = weeks[i];
			var spr = new FlxSprite();
			spr.loadGraphic(w.image);
			spr.antialiasing = true;

			if (w.id == "weekend1") {
				spr.setGraphicSize(Std.int(spr.width * 0.65));
			} else {
				spr.setGraphicSize(Std.int(spr.width * 0.72));
			}
			spr.updateHitbox();
			spr.x = 65;
			spr.y = weekYPositions[i];
			spr.ID = i;

			weeksGroup.add(spr);
			weekSprites.push(spr);
		}

		// Selector Arrow `>`
		arrow = new FlxSprite(20, weekYPositions[selectedWeek] - 10);
		arrow.loadGraphic("assets/ui/main-menu/figma/arrow.png");
		arrow.setGraphicSize(Std.int(arrow.width * 0.7));
		arrow.updateHitbox();
		arrow.antialiasing = true;
		add(arrow);

		// 6. Character Stickers in the center
		stickerLeft = new FlxSprite(520, 240);
		stickerLeft.loadGraphic("assets/ui/story-menu/sticker-senpai.png");
		stickerLeft.antialiasing = true;
		add(stickerLeft);

		stickerCenter = new FlxSprite(700, 255);
		stickerCenter.loadGraphic("assets/ui/story-menu/sticker-gf.png");
		stickerCenter.antialiasing = true;
		add(stickerCenter);

		stickerRight = new FlxSprite(920, 260);
		stickerRight.loadGraphic("assets/ui/story-menu/sticker-bf.png");
		stickerRight.antialiasing = true;
		add(stickerRight);

		// 7. Bottom tracklist pill
		var trackPillW:Int = 340;
		var trackPillH:Int = 50;
		var trackPillShape = new Shape();
		trackPillShape.graphics.beginFill(0xFF000000);
		trackPillShape.graphics.drawRoundRect(0, 0, trackPillW, trackPillH, 16, 16);
		trackPillShape.graphics.endFill();
		var trackPillBmp = new BitmapData(trackPillW, trackPillH, true, 0x00000000);
		trackPillBmp.draw(trackPillShape);

		trackPill = new FlxSprite(450, FlxG.height - 68, trackPillBmp);
		add(trackPill);

		trackText = new FlxText(trackPill.x + 10, trackPill.y + 14, trackPillW - 20, "Senpai, Roses, Thorns", 18);
		trackText.alignment = "center";
		trackText.font = "assets/ui/fonts/Inconsolata Bold.ttf";
		trackText.color = FlxColor.WHITE;
		add(trackText);

		// 8. Bottom right difficulty selector
		diffArrowLeft = new FlxText(FlxG.width - 250, FlxG.height - 70, 30, "<", 36);
		diffArrowLeft.font = "assets/ui/fonts/FunkinOptions.otf";
		diffArrowLeft.color = FlxColor.WHITE;
		add(diffArrowLeft);

		diffText = new FlxText(FlxG.width - 215, FlxG.height - 70, 140, "HARD", 36);
		diffText.alignment = "center";
		diffText.font = "assets/ui/fonts/FunkinOptions.otf";
		diffText.color = FlxColor.WHITE;
		add(diffText);

		diffArrowRight = new FlxText(FlxG.width - 70, FlxG.height - 70, 30, ">", 36);
		diffArrowRight.font = "assets/ui/fonts/FunkinOptions.otf";
		diffArrowRight.color = FlxColor.WHITE;
		add(diffArrowRight);

		selectWeek(rememberedWeekIndex, true);
		changeDifficulty(0, true);
	}

	function onBeatHit(beat:Int):Void {
		// Rhythm bump for stickers on beat
		if (stickerLeft != null && stickerLeft.exists) {
			stickerLeft.scale.set(1.06, 1.06);
			FlxTween.tween(stickerLeft.scale, { x: 1.0, y: 1.0 }, 0.22, { ease: FlxEase.quadOut });
		}
		if (stickerCenter != null && stickerCenter.exists) {
			stickerCenter.scale.set(1.06, 1.06);
			FlxTween.tween(stickerCenter.scale, { x: 1.0, y: 1.0 }, 0.22, { ease: FlxEase.quadOut });
		}
		if (stickerRight != null && stickerRight.exists) {
			stickerRight.scale.set(1.06, 1.06);
			FlxTween.tween(stickerRight.scale, { x: 1.0, y: 1.0 }, 0.22, { ease: FlxEase.quadOut });
		}
	}

	function selectWeek(index:Int, immediate:Bool = false):Void {
		selectedWeek = (index + weeks.length) % weeks.length;
		rememberedWeekIndex = selectedWeek;

		if (!immediate) {
			FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg");
			HapticUtil.vibrateFor(0, 0.4, 0.4, 20);
		}

		var currentDef = weeks[selectedWeek];

		// Update title text
		topTitle.text = currentDef.title;
		trackText.text = currentDef.trackDisplay;

		// Move arrow smoothly
		var targetY = weekSprites[selectedWeek].y + (weekSprites[selectedWeek].height - arrow.height) / 2;
		if (immediate) {
			arrow.y = targetY;
		} else {
			if (arrowTween != null) arrowTween.cancel();
			arrowTween = FlxTween.tween(arrow, { y: targetY }, 0.2, { ease: FlxEase.quadOut });
		}

		// Highlight selected week
		for (i in 0...weekSprites.length) {
			var spr = weekSprites[i];
			if (i == selectedWeek) {
				spr.alpha = 1.0;
				spr.x = 65;
			} else {
				spr.alpha = 0.55;
				spr.x = 55;
			}
		}

		// Sticker bounce
		if (!immediate) {
			onBeatHit(0);
		}
	}

	function changeDifficulty(delta:Int, immediate:Bool = false):Void {
		selectedDifficulty = (selectedDifficulty + delta + difficulties.length) % difficulties.length;
		rememberedDifficultyIndex = selectedDifficulty;

		diffText.text = difficulties[selectedDifficulty];
		var wScore = Highscore.getWeekScore(weeks[selectedWeek].id, difficulties[selectedDifficulty].toLowerCase());
		scoreText.text = 'Score: $wScore  |  Char: ${selectedCharacter.toUpperCase()}  [TAB]';

		if (!immediate) {
			FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg");
			HapticUtil.vibrateFor(0, 0.3, 0.3, 20);

			diffText.scale.set(1.15, 1.15);
			FlxTween.tween(diffText.scale, { x: 1.0, y: 1.0 }, 0.18, { ease: FlxEase.backOut });
		}
	}

	function toggleCharacter():Void {
		selectedCharacter = (selectedCharacter == "bf") ? "pico" : "bf";
		FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg");
		var wScore = Highscore.getWeekScore(weeks[selectedWeek].id, difficulties[selectedDifficulty].toLowerCase());
		scoreText.text = 'Score: $wScore  |  Char: ${selectedCharacter.toUpperCase()}  [TAB]';

		stickerRight.scale.set(1.2, 1.2);
		FlxTween.tween(stickerRight.scale, { x: 1.0, y: 1.0 }, 0.2, { ease: FlxEase.backOut });
	}

	function acceptWeek():Void {
		if (!canInteract) return;
		canInteract = false;

		FlxG.sound.play("assets/ui/main-menu/confirm-menu.ogg");
		HapticUtil.vibrateFor(0, 1, 1, 50);

		var selectedDef = weeks[selectedWeek];
		PlayState.isStoryMode = true;
		PlayState.storyWeek = selectedDef.id;
		PlayState.storyPlaylist = selectedDef.tracks.copy();
		PlayState.campaignScore = 0;
		PlayState.currentSong = selectedDef.tracks[0];
		PlayState.currentDifficulty = difficulties[selectedDifficulty].toLowerCase();

		var spr = weekSprites[selectedWeek];
		FlxFlicker.flicker(spr, 1.0, 0.08, false, true);
		FlxFlicker.flicker(diffText, 1.0, 0.08, false, true);

		new FlxTimer().start(1.1, function(_) {
			FlxG.switchState(() -> new PlayState());
		});
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		if (!canInteract) return;

		var gamepad:FlxGamepad = FlxG.gamepads.lastActive;

		var up:Bool = FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W;
		var down:Bool = FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S;
		var left:Bool = FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A;
		var right:Bool = FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D;
		var accept:Bool = (FlxG.keys.justPressed.ENTER && !FlxG.keys.pressed.ALT) || FlxG.keys.justPressed.SPACE;
		var back:Bool = FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE;
		var tab:Bool = FlxG.keys.justPressed.TAB;

		if (gamepad != null) {
			up = up || gamepad.justPressed.DPAD_UP || gamepad.justPressed.LEFT_STICK_DIGITAL_UP;
			down = down || gamepad.justPressed.DPAD_DOWN || gamepad.justPressed.LEFT_STICK_DIGITAL_DOWN;
			left = left || gamepad.justPressed.DPAD_LEFT || gamepad.justPressed.LEFT_STICK_DIGITAL_LEFT;
			right = right || gamepad.justPressed.DPAD_RIGHT || gamepad.justPressed.LEFT_STICK_DIGITAL_RIGHT;
			accept = accept || gamepad.justPressed.A;
			back = back || gamepad.justPressed.B;
			tab = tab || gamepad.justPressed.X || gamepad.justPressed.Y;
		}

		if (up) {
			selectWeek(selectedWeek - 1);
		} else if (down) {
			selectWeek(selectedWeek + 1);
		}

		if (left) {
			changeDifficulty(-1);
		} else if (right) {
			changeDifficulty(1);
		}

		if (tab) {
			toggleCharacter();
		}

		if (accept) {
			acceptWeek();
		} else if (back) {
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			Conductor.instance.onBeatHit = null;
			FlxG.switchState(() -> new MainMenuState());
		}
	}

	override public function destroy():Void {
		Conductor.instance.onBeatHit = null;
		super.destroy();
	}
}
