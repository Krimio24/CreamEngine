package funkin.ui.mods;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSave;
import funkin.backend.ClientPrefs;
import funkin.backend.MusicBeatState;
import funkin.ui.Alphabet;
import funkin.ui.mainmenu.MainMenuState;
import funkin.util.HapticUtil;
import haxe.Json;
import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef ModEntry = {
	var folder:String;
	var name:String;
	var description:String;
	var enabled:Bool;
}

class ModsMenuState extends MusicBeatState {
	var mods:Array<ModEntry> = [];
	var curSelected:Int = 0;

	var bg:FlxSprite;
	var grpMods:FlxTypedGroup<Alphabet>;
	var descBox:FlxSprite;
	var descText:FlxText;
	var statusText:FlxText;
	var noModsText:FlxText;

	override public function create():Void {
		super.create();

		bg = new FlxSprite().loadGraphic("assets/ui/main-menu/menu-desat.png");
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.color = 0xFF3A3A5A;
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);

		loadMods();

		grpMods = new FlxTypedGroup<Alphabet>();
		add(grpMods);

		for (i in 0...mods.length) {
			var label = (mods[i].enabled ? "[ON] " : "[OFF] ") + mods[i].name;
			var item = new Alphabet(90, 280, label, true);
			item.isMenuItem = true;
			item.targetY = i;
			item.snapToPosition();
			grpMods.add(item);
		}

		if (mods.length == 0) {
			noModsText = new FlxText(0, FlxG.height * 0.4, FlxG.width,
				"NO MODS INSTALLED\n\nPlace mod folders in:\nC:/funkin-cream/mods/\n\nPress BACK / ESC to return", 28);
			noModsText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 28, FlxColor.WHITE, CENTER);
			add(noModsText);
		}

		descBox = new FlxSprite(0, FlxG.height - 135).makeGraphic(1060, 110, 0xFF000000);
		descBox.alpha = 0.65;
		descBox.screenCenter(X);
		add(descBox);

		descText = new FlxText(descBox.x + 20, descBox.y + 15, 1020, "", 22);
		descText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 22, FlxColor.WHITE, CENTER);
		add(descText);

		statusText = new FlxText(0, 14, FlxG.width - 24, "ENTER/SPACE: Toggle Mod  |  R: Reload List  |  ESC: Back", 18);
		statusText.setFormat("assets/ui/fonts/Inconsolata Bold.ttf", 18, FlxColor.WHITE, RIGHT);
		add(statusText);

		if (mods.length > 0) changeSelection(0, true);
	}

	function loadMods():Void {
		mods = [];
		var disabledSet = loadDisabledMods();

		#if sys
		var roots = ["C:/funkin-cream/mods", "mods"];
		var seen = new Map<String, Bool>();
		for (root in roots) {
			if (!FileSystem.exists(root) || !FileSystem.isDirectory(root)) continue;
			for (entry in FileSystem.readDirectory(root)) {
				if (seen.exists(entry)) continue;
				var full = Path.join([root, entry]);
				if (!FileSystem.isDirectory(full)) continue;
				seen.set(entry, true);

				var modName = entry;
				var modDesc = "Custom CreamEngine Mod";
				for (metaFile in ["pack.json", "mod.json", "_polymod_meta.json"]) {
					var metaPath = Path.join([full, metaFile]);
					if (FileSystem.exists(metaPath)) {
						try {
							var parsed:Dynamic = Json.parse(File.getContent(metaPath));
							if (Reflect.hasField(parsed, "name")) modName = Std.string(Reflect.field(parsed, "name"));
							else if (Reflect.hasField(parsed, "title")) modName = Std.string(Reflect.field(parsed, "title"));
							if (Reflect.hasField(parsed, "description")) modDesc = Std.string(Reflect.field(parsed, "description"));
						} catch (_:Dynamic) {}
						break;
					}
				}

				mods.push({
					folder: entry,
					name: modName,
					description: modDesc,
					enabled: !disabledSet.exists(entry)
				});
			}
		}
		#end
	}

	function loadDisabledMods():Map<String, Bool> {
		var map = new Map<String, Bool>();
		var save = new FlxSave();
		save.bind("creamengine_mods", "krimio24");
		if (save.data.disabledMods != null) {
			var arr:Array<String> = cast save.data.disabledMods;
			for (f in arr) map.set(f, true);
		}
		save.close();
		return map;
	}

	function saveDisabledMods():Void {
		var disabled:Array<String> = [];
		for (m in mods) {
			if (!m.enabled) disabled.push(m.folder);
		}
		var save = new FlxSave();
		save.bind("creamengine_mods", "krimio24");
		save.data.disabledMods = disabled;
		save.flush();
		save.close();
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		if (MusicBeatState.uiBack()) {
			FlxG.sound.play("assets/ui/main-menu/cancel-menu.ogg");
			MusicBeatState.switchState(() -> new MainMenuState());
			return;
		}

		if (FlxG.keys.justPressed.R) {
			MusicBeatState.resetState();
			return;
		}

		if (mods.length == 0) return;

		if (MusicBeatState.uiUp()) changeSelection(-1);
		if (MusicBeatState.uiDown()) changeSelection(1);

		if (MusicBeatState.uiAccept()) {
			var m = mods[curSelected];
			m.enabled = !m.enabled;
			saveDisabledMods();
			grpMods.members[curSelected].text = (m.enabled ? "[ON] " : "[OFF] ") + m.name;
			FlxG.sound.play("assets/ui/main-menu/confirm-menu.ogg", 0.6);
			HapticUtil.vibrateFor(0, 0.4, 0.4, 25);
			updateDesc();
		}
	}

	function changeSelection(change:Int, silent:Bool = false):Void {
		curSelected = (curSelected + change + mods.length) % mods.length;
		if (!silent) FlxG.sound.play("assets/ui/main-menu/scroll-menu.ogg", 0.5);
		for (i in 0...grpMods.members.length) {
			var item = grpMods.members[i];
			item.targetY = i - curSelected;
			item.alpha = (item.targetY == 0) ? 1.0 : 0.55;
		}
		updateDesc();
	}

	function updateDesc():Void {
		var m = mods[curSelected];
		descText.text = '${m.name} (${m.enabled ? "ENABLED" : "DISABLED"})\n${m.description}';
	}
}
