package funkin.ui.options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.backend.ClientPrefs;
import funkin.backend.Highscore;
import funkin.backend.MusicBeatState;
import funkin.backend.MusicBeatSubstate;
import funkin.play.PlayState;
import funkin.ui.Alphabet;
import funkin.ui.mainmenu.MainMenuState;
import funkin.util.HapticUtil;

typedef OptionDef = {
	var name:String;
	var desc:String;
	var field:String;
	var type:String; // "bool", "int", "float"
	@:optional var min:Float;
	@:optional var max:Float;
	@:optional var step:Float;
	@:optional var suffix:String;
}

class OptionsState extends MusicBeatState {
	public static var onPlayState:Bool = false;
	static var curSelected:Int = 0;

	final categories:Array<String> = [
		"Visuals & UI",
		"Gameplay",
		"Controls",
		"Reset Save Data"
	];

	var bg:FlxSprite;
	var grpOptions:FlxTypedGroup<Alphabet>;
	var selectorLeft:Alphabet;
	var selectorRight:Alphabet;
	var hintText:FlxText;

	override public function create():Void {
		super.create();

		bg = new FlxSprite().loadGraphic("assets/ui/main-menu/menu-desat.png");
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.color = 0xFFEA71FD;
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);

		grpOptions = new FlxTypedGroup<Alphabet>();
		add(grpOptions);

		for (i in 0...categories.length) {
			var opt = new Alphabet(0, 0, categories[i], true);
			opt.screenCenter();
			opt.y += (100 * (i - (categories.length / 2))) + 50;
			grpOptions.add(opt);
		}

		selectorLeft = new Alphabet(0, 0, ">", true);
		add(selectorLeft);
		selectorRight = new Alphabet(0, 0, "<", true);
		add(selectorRight);

		hintText = new FlxText(0, FlxG.height - 34, FlxG.width, "ENTER: Open Category  |  ESC / BACK: Save & Exit", 18);
		hintText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 18, FlxColor.WHITE, CENTER);
		add(hintText);

		changeSelection(0, true);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		if (MusicBeatState.uiUp()) changeSelection(-1);
		if (MusicBeatState.uiDown()) changeSelection(1);

		if (MusicBeatState.uiBack()) {
			ClientPrefs.saveSettings();
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			if (onPlayState) {
				onPlayState = false;
				MusicBeatState.switchState(() -> new PlayState());
			} else {
				MusicBeatState.switchState(() -> new MainMenuState());
			}
		} else if (MusicBeatState.uiAccept()) {
			FlxG.sound.play("assets/ui/main-menu/confirm-menu.ogg", 0.6);
			openCategory(categories[curSelected]);
		}
	}

	function openCategory(cat:String):Void {
		switch (cat) {
			case "Visuals & UI":
				openSubState(new OptionListSubState("Visuals & UI", [
					{ name: "Note Splashes",   desc: "Show splash particles when hitting SICK notes.",        field: "noteSplashes", type: "bool" },
					{ name: "Hide HUD",        desc: "Hides score, health bar, and UI elements in-game.",     field: "hideHud",      type: "bool" },
					{ name: "Flashing Lights", desc: "Disable if sensitive to flashing screen effects.",      field: "flashing",     type: "bool" },
					{ name: "Camera Zooms",    desc: "Zoom the camera slightly on every 4th beat.",           field: "camZooms",     type: "bool" },
					{ name: "Score Text Zoom", desc: "Zoom the score text whenever you hit a note.",          field: "scoreZoom",    type: "bool" },
					{ name: "FPS Counter",     desc: "Toggle the top-left FPS and memory counter.",           field: "showFPS",      type: "bool" },
					{ name: "Antialiasing",    desc: "Smooths sprite edges (disable for extra performance).", field: "antialiasing", type: "bool" },
					{ name: "Framerate",       desc: "Target game framerate cap.",                            field: "framerate",    type: "int", min: 30, max: 240, step: 10, suffix: " FPS" }
				]));
			case "Gameplay":
				openSubState(new OptionListSubState("Gameplay", [
					{ name: "Downscroll",      desc: "Notes scroll downwards instead of upwards.",            field: "downScroll",     type: "bool" },
					{ name: "Middlescroll",    desc: "Centers your strumline and hides opponent strums.",     field: "middleScroll",   type: "bool" },
					{ name: "Opponent Notes",  desc: "Show opponent strumline notes.",                        field: "opponentStrums", type: "bool" },
					{ name: "Ghost Tapping",   desc: "Don't penalize pressing keys when no note is nearby.",  field: "ghostTapping",   type: "bool" },
					{ name: "Disable Reset",   desc: "Prevents pressing R from instantly killing you.",       field: "noReset",        type: "bool" },
					{ name: "Auto Pause",      desc: "Pause the game automatically when window loses focus.", field: "autoPause",      type: "bool" },
					{ name: "Scroll Speed",    desc: "Multiplier for chart note scroll speed.",               field: "scrollSpeed",    type: "float", min: 0.5, max: 3.5, step: 0.1, suffix: "x" },
					{ name: "Safe Frames",     desc: "Changes how many frames you have to hit a note.",       field: "safeFrames",     type: "float", min: 2, max: 15, step: 1, suffix: "" }
				]));
			case "Controls":
				openSubState(new ControlsInfoSubState());
			case "Reset Save Data":
				ClientPrefs.resetPrefs();
				Highscore.resetAll();
				FlxG.camera.flash(FlxColor.WHITE, 0.35);
				hintText.text = "All preferences & highscores have been reset!";
		}
	}

	function changeSelection(change:Int, silent:Bool = false):Void {
		curSelected = (curSelected + change + categories.length) % categories.length;
		if (!silent) {
			FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.5);
			HapticUtil.vibrateFor(0, 0.25, 0.25, 15);
		}
		for (i in 0...grpOptions.members.length) {
			var item = grpOptions.members[i];
			item.alpha = (i == curSelected) ? 1.0 : 0.6;
			if (i == curSelected) {
				selectorLeft.x = item.x - 63;
				selectorLeft.y = item.y;
				selectorRight.x = item.x + item.textWidth + 15;
				selectorRight.y = item.y;
			}
		}
	}
}

class OptionListSubState extends MusicBeatSubstate {
	var title:String;
	var options:Array<OptionDef>;
	var curSelected:Int = 0;

	var bg:FlxSprite;
	var grpTexts:FlxTypedGroup<Alphabet>;
	var valueTexts:Array<FlxText> = [];
	var descBox:FlxSprite;
	var descText:FlxText;
	var titleText:FlxText;

	public function new(title:String, options:Array<OptionDef>) {
		super();
		this.title = title;
		this.options = options;
	}

	override public function create():Void {
		super.create();

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF100820);
		bg.alpha = 0.94;
		add(bg);

		titleText = new FlxText(24, 16, FlxG.width - 48, title.toUpperCase(), 32);
		titleText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 32, 0xFFE0AAFF, LEFT);
		add(titleText);

		grpTexts = new FlxTypedGroup<Alphabet>();
		add(grpTexts);

		for (i in 0...options.length) {
			var opt = new Alphabet(90, 260, options[i].name, true);
			opt.setScale(0.75);
			opt.isMenuItem = true;
			opt.targetY = i;
			opt.snapToPosition();
			grpTexts.add(opt);

			var valTxt = new FlxText(FlxG.width - 360, 0, 320, "", 30);
			valTxt.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 30, FlxColor.YELLOW, RIGHT);
			valueTexts.push(valTxt);
			add(valTxt);
		}

		descBox = new FlxSprite(0, FlxG.height - 110).makeGraphic(1100, 88, 0xFF000000);
		descBox.alpha = 0.7;
		descBox.screenCenter(X);
		add(descBox);

		descText = new FlxText(descBox.x + 20, descBox.y + 18, 1060, "", 22);
		descText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 22, FlxColor.WHITE, CENTER);
		add(descText);

		refreshValues();
		changeSelection(0, true);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		for (i in 0...valueTexts.length) {
			valueTexts[i].y = grpTexts.members[i].y + 8;
		}

		if (MusicBeatState.uiUp()) changeSelection(-1);
		if (MusicBeatState.uiDown()) changeSelection(1);

		var opt = options[curSelected];
		if (opt.type == "bool") {
			if (MusicBeatState.uiAccept() || MusicBeatState.uiLeft() || MusicBeatState.uiRight()) {
				var cur:Bool = cast Reflect.field(ClientPrefs.data, opt.field);
				Reflect.setField(ClientPrefs.data, opt.field, !cur);
				ClientPrefs.saveSettings();
				FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.6);
				refreshValues();
			}
		} else {
			var delta:Float = 0;
			if (MusicBeatState.uiLeft()) delta = -(opt.step != null ? opt.step : 1);
			if (MusicBeatState.uiRight()) delta = (opt.step != null ? opt.step : 1);
			if (delta != 0) {
				var cur:Float = Reflect.field(ClientPrefs.data, opt.field);
				var next = cur + delta;
				if (opt.min != null && next < opt.min) next = opt.min;
				if (opt.max != null && next > opt.max) next = opt.max;
				if (opt.type == "int") {
					Reflect.setField(ClientPrefs.data, opt.field, Std.int(Math.round(next)));
				} else {
					Reflect.setField(ClientPrefs.data, opt.field, Math.round(next * 100) / 100);
				}
				ClientPrefs.saveSettings();
				FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.6);
				refreshValues();
			}
		}

		if (MusicBeatState.uiBack()) {
			ClientPrefs.saveSettings();
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			close();
		}
	}

	function refreshValues():Void {
		for (i in 0...options.length) {
			var opt = options[i];
			var v:Dynamic = Reflect.field(ClientPrefs.data, opt.field);
			if (opt.type == "bool") {
				valueTexts[i].text = (v == true) ? "[ ON ]" : "[ OFF ]";
				valueTexts[i].color = (v == true) ? 0xFF55FF88 : 0xFFFF6666;
			} else {
				var suf = opt.suffix != null ? opt.suffix : "";
				valueTexts[i].text = '< $v$suf >';
				valueTexts[i].color = FlxColor.YELLOW;
			}
		}
	}

	function changeSelection(change:Int, silent:Bool = false):Void {
		curSelected = (curSelected + change + options.length) % options.length;
		if (!silent) FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.5);
		for (i in 0...grpTexts.members.length) {
			grpTexts.members[i].targetY = i - curSelected;
			grpTexts.members[i].alpha = (i == curSelected) ? 1.0 : 0.55;
			valueTexts[i].alpha = (i == curSelected) ? 1.0 : 0.55;
		}
		descText.text = options[curSelected].desc;
	}
}

class ControlsInfoSubState extends MusicBeatSubstate {
	override public function create():Void {
		super.create();

		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF100820);
		bg.alpha = 0.94;
		add(bg);

		var header = new Alphabet(FlxG.width * 0.5, 50, "CONTROLS", true);
		header.setAlignmentFromString("center");
		add(header);

		var body = new FlxText(120, 170, FlxG.width - 240,
			"NOTE INPUTS:\n" +
			"  LEFT  : A / LEFT ARROW / D-Pad Left / X\n" +
			"  DOWN  : S / DOWN ARROW / D-Pad Down / A\n" +
			"  UP    : W / UP ARROW / D-Pad Up / Y\n" +
			"  RIGHT : D / RIGHT ARROW / D-Pad Right / B\n\n" +
			"ENGINE SHORTCUTS:\n" +
			"  F3    : Toggle Extended Engine Debug HUD\n" +
			"  F11   : Toggle Fullscreen\n" +
			"  ENTER : Pause / Accept\n" +
			"  ESC   : Back\n\n" +
			"Press ESC or B to return.",
			26);
		body.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 26, FlxColor.WHITE, LEFT);
		add(body);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);
		if (MusicBeatState.uiBack()) {
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			close();
		}
	}
}
