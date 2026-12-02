package funkin.ui.freeplay;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import funkin.Conductor;
import funkin.backend.ClientPrefs;
import funkin.backend.Highscore;
import funkin.backend.MusicBeatState;
import funkin.play.PlayState;
import funkin.play.song.Song;
import funkin.ui.Alphabet;
import funkin.ui.mainmenu.MainMenuState;
import funkin.util.HapticUtil;
import openfl.utils.Assets;
#if sys
import sys.FileSystem;
#end

typedef FreeplaySongMeta = {
	var songName:String;
	var week:Int;
	var songCharacter:String;
	var color:Int;
}

class FreeplayState extends MusicBeatState {
	static var curSelected:Int = 0;
	static var curDifficulty:Int = 1; // 0 = easy, 1 = normal, 2 = hard

	final difficulties:Array<String> = ["easy", "normal", "hard"];
	var songs:Array<FreeplaySongMeta> = [];

	var bg:FlxSprite;
	var intendedColor:Int = 0xFF9271FD;
	var colorTween:FlxTween;

	var grpSongs:FlxTypedGroup<Alphabet>;
	var scoreText:FlxText;
	var diffText:FlxText;
	var scoreBG:FlxSprite;

	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	var bottomBG:FlxSprite;
	var bottomText:FlxText;

	override public function create():Void {
		super.create();

		PlayState.isStoryMode = false;

		bg = new FlxSprite().loadGraphic("assets/ui/main-menu/menu-desat.png");
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.screenCenter();
		add(bg);

		buildSongList();

		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);

		for (i in 0...songs.length) {
			var songText = new Alphabet(90, 320, formatDisplayName(songs[i].songName), true);
			songText.isMenuItem = true;
			songText.targetY = i - curSelected;
			songText.snapToPosition();
			grpSongs.add(songText);
		}

		scoreText = new FlxText(FlxG.width * 0.7, 5, 0, "", 32);
		scoreText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 32, FlxColor.WHITE, RIGHT);

		scoreBG = new FlxSprite(scoreText.x - 6, 0).makeGraphic(1, 66, 0xFF000000);
		scoreBG.alpha = 0.6;
		add(scoreBG);

		diffText = new FlxText(scoreText.x, scoreText.y + 36, 0, "", 24);
		diffText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 24, FlxColor.WHITE, RIGHT);
		add(diffText);
		add(scoreText);

		bottomBG = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		bottomBG.alpha = 0.6;
		add(bottomBG);

		bottomText = new FlxText(0, FlxG.height - 22, FlxG.width, "SPACE: Listen to Song  |  LEFT/RIGHT: Change Difficulty  |  R: Reset Score  |  ENTER: Play", 16);
		bottomText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 16, FlxColor.WHITE, CENTER);
		add(bottomText);

		if (curSelected >= songs.length) curSelected = 0;
		bg.color = songs[curSelected].color;
		intendedColor = bg.color;

		changeSelection(0, true);
		changeDiff(0);
	}

	function buildSongList():Void {
		var catalog:Array<FreeplaySongMeta> = [
			{ songName: "tutorial",          week: 0, songCharacter: "gf",      color: 0xFF9271FD },
			{ songName: "bopeebo",           week: 1, songCharacter: "dad",     color: 0xFF9271FD },
			{ songName: "fresh",             week: 1, songCharacter: "dad",     color: 0xFF9271FD },
			{ songName: "dadbattle",         week: 1, songCharacter: "dad",     color: 0xFF9271FD },
			{ songName: "spookeez",          week: 2, songCharacter: "spooky",  color: 0xFF223344 },
			{ songName: "south",             week: 2, songCharacter: "spooky",  color: 0xFF223344 },
			{ songName: "monster",           week: 2, songCharacter: "monster", color: 0xFF223344 },
			{ songName: "pico",              week: 3, songCharacter: "pico",    color: 0xFF941653 },
			{ songName: "philly-nice",       week: 3, songCharacter: "pico",    color: 0xFF941653 },
			{ songName: "blammed",           week: 3, songCharacter: "pico",    color: 0xFF941653 },
			{ songName: "satin-panties",     week: 4, songCharacter: "mom",     color: 0xFFFC96D7 },
			{ songName: "high",              week: 4, songCharacter: "mom",     color: 0xFFFC96D7 },
			{ songName: "milf",              week: 4, songCharacter: "mom",     color: 0xFFFC96D7 },
			{ songName: "cocoa",             week: 5, songCharacter: "parents", color: 0xFFA0D1FF },
			{ songName: "eggnog",            week: 5, songCharacter: "parents", color: 0xFFA0D1FF },
			{ songName: "winter-horrorland", week: 5, songCharacter: "monster", color: 0xFFA0D1FF },
			{ songName: "senpai",            week: 6, songCharacter: "senpai",  color: 0xFFFF78BF },
			{ songName: "roses",             week: 6, songCharacter: "senpai",  color: 0xFFFF78BF },
			{ songName: "thorns",            week: 6, songCharacter: "spirit",  color: 0xFFFF78BF },
			{ songName: "ugh",               week: 7, songCharacter: "tankman", color: 0xFFF6B604 },
			{ songName: "guns",              week: 7, songCharacter: "tankman", color: 0xFFF6B604 },
			{ songName: "stress",            week: 7, songCharacter: "tankman", color: 0xFFF6B604 },
			{ songName: "darnell",           week: 8, songCharacter: "darnell", color: 0xFF7B57E8 },
			{ songName: "lit-up",            week: 8, songCharacter: "darnell", color: 0xFF7B57E8 },
			{ songName: "2hot",              week: 8, songCharacter: "darnell", color: 0xFF7B57E8 },
			{ songName: "blazin",            week: 8, songCharacter: "darnell", color: 0xFF7B57E8 },
			{ songName: "spaghetti",         week: 0, songCharacter: "bf",      color: 0xFFE86F3A }
		];

		for (entry in catalog) {
			#if sys
			if (FileSystem.exists('assets/gameplay/songs/${entry.songName}')) {
				songs.push(entry);
				continue;
			}
			#end
			if (Assets.exists('assets/gameplay/songs/${entry.songName}/${entry.songName}-metadata.json')) {
				songs.push(entry);
			}
		}

		if (songs.length == 0) {
			songs.push({ songName: "tutorial", week: 0, songCharacter: "gf", color: 0xFF9271FD });
		}
	}

	function formatDisplayName(id:String):String {
		return id.split("-").join(" ");
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		lerpScore = Math.floor(FlxMath.lerp(intendedScore, lerpScore, Math.exp(-elapsed * 24)));
		lerpRating = FlxMath.lerp(intendedRating, lerpRating, Math.exp(-elapsed * 12));
		if (Math.abs(lerpScore - intendedScore) <= 10) lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01) lerpRating = intendedRating;

		var ratingPct = Math.round(lerpRating * 10000) / 100;
		scoreText.text = 'PERSONAL BEST: $lerpScore (${ratingPct}%)';
		positionHighscore();

		if (MusicBeatState.uiUp()) changeSelection(-1);
		if (MusicBeatState.uiDown()) changeSelection(1);
		if (MusicBeatState.uiLeft()) changeDiff(-1);
		if (MusicBeatState.uiRight()) changeDiff(1);

		if (FlxG.mouse.wheel != 0) {
			changeSelection(-FlxG.mouse.wheel);
		}

		if (FlxG.keys.justPressed.SPACE) {
			var songId = songs[curSelected].songName;
			var instPath = 'assets/gameplay/songs/$songId/Inst.ogg';
			#if sys
			if (FileSystem.exists(instPath) || Assets.exists(instPath)) {
				FlxG.sound.playMusic(instPath, 0.7, true);
			}
			#else
			if (Assets.exists(instPath)) {
				FlxG.sound.playMusic(instPath, 0.7, true);
			}
			#end
		}

		if (FlxG.keys.justPressed.R) {
			Highscore.resetSong(songs[curSelected].songName, difficulties[curDifficulty]);
			updateScoreTarget();
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
		}

		if (MusicBeatState.uiBack()) {
			if (colorTween != null) colorTween.cancel();
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			MusicBeatState.switchState(() -> new MainMenuState());
		} else if ((FlxG.keys.justPressed.ENTER && !FlxG.keys.pressed.ALT) || (FlxG.gamepads.lastActive != null && FlxG.gamepads.lastActive.justPressed.A)) {
			PlayState.isStoryMode = false;
			PlayState.currentSong = songs[curSelected].songName;
			PlayState.currentDifficulty = difficulties[curDifficulty];
			FlxG.sound.play("assets/ui/main-menu/confirm-menu.ogg");
			HapticUtil.vibrateFor(0, 0.7, 0.7, 35);
			MusicBeatState.switchState(() -> new PlayState());
		}
	}

	function changeSelection(change:Int = 0, silent:Bool = false):Void {
		curSelected = (curSelected + change + songs.length) % songs.length;

		if (!silent) {
			FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.5);
			HapticUtil.vibrateFor(0, 0.3, 0.3, 15);
		}

		var newColor = songs[curSelected].color;
		if (newColor != intendedColor) {
			if (colorTween != null) colorTween.cancel();
			intendedColor = newColor;
			colorTween = FlxTween.color(bg, 0.8, bg.color, intendedColor);
		}

		for (i in 0...grpSongs.members.length) {
			var item = grpSongs.members[i];
			item.targetY = i - curSelected;
			item.alpha = (item.targetY == 0) ? 1.0 : 0.6;
		}

		updateScoreTarget();
	}

	function changeDiff(change:Int = 0):Void {
		curDifficulty = (curDifficulty + change + difficulties.length) % difficulties.length;
		diffText.text = '< ${difficulties[curDifficulty].toUpperCase()} >';
		updateScoreTarget();
	}

	function updateScoreTarget():Void {
		var songId = songs[curSelected].songName;
		var diff = difficulties[curDifficulty];
		intendedScore = Highscore.getScore(songId, diff);
		intendedRating = Highscore.getRating(songId, diff);
	}

	function positionHighscore():Void {
		scoreText.x = FlxG.width - scoreText.width - 6;
		scoreBG.scale.x = FlxG.width - scoreText.x + 6;
		scoreBG.x = FlxG.width - (scoreBG.scale.x / 2);
		diffText.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		diffText.x -= diffText.width / 2;
	}
}
