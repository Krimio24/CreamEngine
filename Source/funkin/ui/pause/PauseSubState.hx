package funkin.ui.pause;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatState;
import funkin.backend.MusicBeatSubstate;
import funkin.play.PlayState;
import funkin.ui.Alphabet;
import funkin.ui.freeplay.FreeplayState;
import funkin.ui.options.OptionsState;
import funkin.ui.story.StoryMenuState;

class PauseSubState extends MusicBeatSubstate {
	var grpMenuShit:FlxTypedGroup<Alphabet>;
	var menuItems:Array<String> = ["Resume", "Restart Song", "Options", "Exit to Menu"];
	var curSelected:Int = 0;

	var bg:FlxSprite;
	var levelInfo:FlxText;
	var levelDifficulty:FlxText;

	public function new() {
		super();
	}

	override public function create():Void {
		super.create();

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);
		FlxTween.tween(bg, { alpha: 0.6 }, 0.3, { ease: FlxEase.quartInOut });

		levelInfo = new FlxText(20, 15, 0, PlayState.currentSong.toUpperCase(), 32);
		levelInfo.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 32, FlxColor.WHITE, RIGHT);
		levelInfo.scrollFactor.set();
		levelInfo.x = FlxG.width - levelInfo.width - 20;
		add(levelInfo);

		levelDifficulty = new FlxText(20, 52, 0, PlayState.currentDifficulty.toUpperCase(), 26);
		levelDifficulty.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 26, 0xFFE0AAFF, RIGHT);
		levelDifficulty.scrollFactor.set();
		levelDifficulty.x = FlxG.width - levelDifficulty.width - 20;
		add(levelDifficulty);

		grpMenuShit = new FlxTypedGroup<Alphabet>();
		add(grpMenuShit);

		for (i in 0...menuItems.length) {
			var songText = new Alphabet(90, 320, menuItems[i], true);
			songText.isMenuItem = true;
			songText.targetY = i;
			songText.snapToPosition();
			grpMenuShit.add(songText);
		}

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		changeSelection(0, true);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		if (MusicBeatState.uiUp()) changeSelection(-1);
		if (MusicBeatState.uiDown()) changeSelection(1);

		if (MusicBeatState.uiBack()) {
			resumeGame();
			return;
		}

		if (MusicBeatState.uiAccept()) {
			var daSelected = menuItems[curSelected];
			switch (daSelected) {
				case "Resume":
					resumeGame();
				case "Restart Song":
					PlayState.stopSongAudio();
					FlxG.resetState();
				case "Options":
					PlayState.stopSongAudio();
					OptionsState.onPlayState = true;
					FlxG.switchState(() -> new OptionsState());
				case "Exit to Menu":
					PlayState.stopSongAudio();
					if (PlayState.isStoryMode) FlxG.switchState(() -> new StoryMenuState());
					else FlxG.switchState(() -> new FreeplayState());
			}
		}
	}

	function resumeGame():Void {
		if (PlayState.instance != null) PlayState.instance.resumeAudio();
		close();
	}

	function changeSelection(change:Int, silent:Bool = false):Void {
		curSelected = (curSelected + change + menuItems.length) % menuItems.length;
		if (!silent) FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.5);
		for (i in 0...grpMenuShit.members.length) {
			var item = grpMenuShit.members[i];
			item.targetY = i - curSelected;
			item.alpha = (item.targetY == 0) ? 1.0 : 0.6;
		}
	}
}
