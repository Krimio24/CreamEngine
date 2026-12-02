package funkin.play;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatState;
import funkin.backend.MusicBeatSubstate;
import funkin.ui.Alphabet;
import funkin.ui.freeplay.FreeplayState;
import funkin.ui.story.StoryMenuState;
import funkin.util.HapticUtil;

class GameOverSubState extends MusicBeatSubstate {
	var isEnding:Bool = false;

	public function new() {
		super();
	}

	override public function create():Void {
		super.create();

		PlayState.stopSongAudio();
		HapticUtil.vibrateFor(0, 1.0, 1.0, 250);

		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);
		FlxTween.tween(bg, { alpha: 0.85 }, 0.5);

		var title = new Alphabet(FlxG.width * 0.5, 220, "GAME OVER", true);
		title.setAlignmentFromString("center");
		title.color = 0xFFFF4455;
		add(title);

		var hint = new FlxText(0, 380, FlxG.width, "Press ENTER / A to Retry\nPress ESC / B to Exit", 28);
		hint.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 28, FlxColor.WHITE, CENTER);
		add(hint);

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		FlxG.camera.flash(0x66FF0000, 0.4);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);
		if (isEnding) return;

		if (MusicBeatState.uiAccept()) {
			isEnding = true;
			FlxG.sound.play("assets/ui/main-menu/confirm-menu.ogg");
			FlxG.camera.fade(FlxColor.BLACK, 0.4, false, function() {
				FlxG.resetState();
			});
		} else if (MusicBeatState.uiBack()) {
			isEnding = true;
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			if (PlayState.isStoryMode) FlxG.switchState(() -> new StoryMenuState());
			else FlxG.switchState(() -> new FreeplayState());
		}
	}
}
