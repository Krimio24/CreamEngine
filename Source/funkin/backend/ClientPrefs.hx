package funkin.backend;

import flixel.FlxG;
import flixel.util.FlxSave;

typedef SaveVariables = {
	var downScroll:Bool;
	var middleScroll:Bool;
	var opponentStrums:Bool;
	var ghostTapping:Bool;
	var noteSplashes:Bool;
	var flashing:Bool;
	var antialiasing:Bool;
	var framerate:Int;
	var scoreZoom:Bool;
	var autoPause:Bool;
	var showFPS:Bool;
	var camZooms:Bool;
	var hideHud:Bool;
	var noReset:Bool;
	var safeFrames:Float;
	var ratingOffset:Int;
	var scrollSpeed:Float;
	var shaders:Bool;
	var hitsoundVolume:Float;
}

class ClientPrefs {
	public static var data:SaveVariables = defaultData();
	public static var loaded:Bool = false;

	public static function defaultData():SaveVariables {
		return {
			downScroll: false,
			middleScroll: false,
			opponentStrums: true,
			ghostTapping: true,
			noteSplashes: true,
			flashing: true,
			antialiasing: true,
			framerate: 90,
			scoreZoom: true,
			autoPause: true,
			showFPS: true,
			camZooms: true,
			hideHud: false,
			noReset: false,
			safeFrames: 10.0,
			ratingOffset: 0,
			scrollSpeed: 1.0,
			shaders: true,
			hitsoundVolume: 0.0
		};
	}

	public static function loadPrefs():Void {
		if (loaded) return;
		loaded = true;

		var save:FlxSave = new FlxSave();
		save.bind("creamengine_prefs", "krimio24");

		var defaults = defaultData();
		for (field in Reflect.fields(defaults)) {
			if (Reflect.hasField(save.data, field)) {
				Reflect.setField(data, field, Reflect.field(save.data, field));
			} else {
				Reflect.setField(data, field, Reflect.field(defaults, field));
			}
		}

		applySettings();
		save.close();
	}

	public static function saveSettings():Void {
		var save:FlxSave = new FlxSave();
		save.bind("creamengine_prefs", "krimio24");

		for (field in Reflect.fields(data)) {
			Reflect.setField(save.data, field, Reflect.field(data, field));
		}

		save.flush();
		save.close();
		applySettings();
	}

	public static function resetPrefs():Void {
		data = defaultData();
		saveSettings();
	}

	public static function applySettings():Void {
		if (data.framerate < 30) data.framerate = 30;
		if (data.framerate > 240) data.framerate = 240;

		if (FlxG.updateFramerate != data.framerate || FlxG.drawFramerate != data.framerate) {
			if (data.framerate > FlxG.drawFramerate) {
				FlxG.updateFramerate = data.framerate;
				FlxG.drawFramerate = data.framerate;
			} else {
				FlxG.drawFramerate = data.framerate;
				FlxG.updateFramerate = data.framerate;
			}
		}

		FlxG.autoPause = data.autoPause;
		EngineOverlay.setVisible(data.showFPS);
	}
}
