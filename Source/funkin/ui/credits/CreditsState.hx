package funkin.ui.credits;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import funkin.backend.ClientPrefs;
import funkin.backend.MusicBeatState;
import funkin.ui.Alphabet;
import funkin.ui.mainmenu.MainMenuState;
import funkin.util.HapticUtil;

class CreditsState extends MusicBeatState {
	var curSelected:Int = 1;
	var grpOptions:FlxTypedGroup<Alphabet>;
	var bg:FlxSprite;
	var descBox:FlxSprite;
	var descText:FlxText;
	var colorTween:FlxTween;
	var intendedColor:Int = 0xFF444444;

	final creditsStuff:Array<Array<String>> = [
		["CreamEngine Team"],
		["Krimio24",       "Creator & Lead Programmer of CreamEngine",            "https://github.com",                     "7B57E8"],
		[""],
		["Psych Engine Architecture Reference"],
		["Shadow Mario",   "Main Programmer and Head of Psych Engine",            "https://ko-fi.com/shadowmario",          "444444"],
		["Riveren",        "Main Artist / Animator of Psych Engine",              "https://x.com/riverennn",                "14967B"],
		["crowplexus",     "HScript Iris, Input System v3, and PRs",              "https://twitter.com/IamMorwen",          "CFCFCF"],
		["EliteMasterEric","Runtime Shaders & Engine Architecture",               "https://x.com/EliteMasterEric",          "FFBD40"],
		[""],
		["Friday Night Funkin'"],
		["ninjamuffin99",  "Programmer of Friday Night Funkin'",                  "https://x.com/ninja_muffin99",           "CF2D2D"],
		["PhantomArcade",  "Animator of Friday Night Funkin'",                    "https://x.com/PhantomArcade3K",          "FADC45"],
		["evilsk8r",       "Artist of Friday Night Funkin'",                      "https://x.com/evilsk8r",                 "5ABD4B"],
		["kawaisprite",    "Composer of Friday Night Funkin'",                    "https://x.com/kawaisprite",              "378FC7"]
	];

	override public function create():Void {
		super.create();

		bg = new FlxSprite().loadGraphic("assets/ui/main-menu/menu-desat.png");
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.screenCenter();
		add(bg);

		grpOptions = new FlxTypedGroup<Alphabet>();
		add(grpOptions);

		for (i in 0...creditsStuff.length) {
			var credit = creditsStuff[i];
			var isHeader = unselectableCheck(i);
			var optionText = new Alphabet(FlxG.width * 0.5, 300, credit[0], !isHeader);
			optionText.isMenuItem = true;
			optionText.targetY = i;
			optionText.changeX = false;
			optionText.setAlignmentFromString("center");
			optionText.snapToPosition();
			grpOptions.add(optionText);
		}

		descBox = new FlxSprite(0, FlxG.height - 135).makeGraphic(1050, 110, 0xFF000000);
		descBox.alpha = 0.65;
		descBox.screenCenter(X);
		add(descBox);

		descText = new FlxText(descBox.x + 20, descBox.y + 18, 1010, "", 26);
		descText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 26, FlxColor.WHITE, CENTER);
		add(descText);

		bg.color = getCurrentBGColor();
		intendedColor = bg.color;
		changeSelection(0, true);
	}

	function unselectableCheck(num:Int):Bool {
		return creditsStuff[num].length <= 1;
	}

	function getCurrentBGColor():Int {
		var hex = creditsStuff[curSelected].length > 3 ? creditsStuff[curSelected][3] : "444444";
		return Std.parseInt("0xFF" + hex);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		if (MusicBeatState.uiUp()) changeSelection(-1);
		if (MusicBeatState.uiDown()) changeSelection(1);

		if (MusicBeatState.uiBack()) {
			if (colorTween != null) colorTween.cancel();
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			MusicBeatState.switchState(() -> new MainMenuState());
		} else if (MusicBeatState.uiAccept()) {
			var entry = creditsStuff[curSelected];
			if (entry.length > 2 && entry[2] != "") {
				FlxG.openURL(entry[2]);
			}
		}
	}

	function changeSelection(change:Int = 0, silent:Bool = false):Void {
		if (!silent) {
			FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.5);
			HapticUtil.vibrateFor(0, 0.3, 0.3, 15);
		}

		do {
			curSelected = (curSelected + change + creditsStuff.length) % creditsStuff.length;
			if (change == 0) change = 1;
		} while (unselectableCheck(curSelected));

		var newColor = getCurrentBGColor();
		if (newColor != intendedColor) {
			if (colorTween != null) colorTween.cancel();
			intendedColor = newColor;
			colorTween = FlxTween.color(bg, 0.8, bg.color, intendedColor);
		}

		for (i in 0...grpOptions.members.length) {
			var item = grpOptions.members[i];
			item.targetY = i - curSelected;
			if (!unselectableCheck(i)) {
				item.alpha = (item.targetY == 0) ? 1.0 : 0.55;
			}
		}

		descText.text = creditsStuff[curSelected].length > 1 ? creditsStuff[curSelected][1] : "";
	}
}
