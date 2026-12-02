package funkin.backend;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.input.gamepad.FlxGamepad;
import flixel.util.FlxColor;
import funkin.Conductor;

class MusicBeatState extends FlxState {
	public var curBeat(get, never):Int;
	public var curStep(get, never):Int;
	public var curSection(get, never):Int;

	var _lastBeat:Int = -1;
	var _lastStep:Int = -1;

	function get_curBeat():Int return Conductor.instance.curBeat;
	function get_curStep():Int return Conductor.instance.curStep;
	function get_curSection():Int return Conductor.instance.curMeasure;

	override public function create():Void {
		super.create();
		ClientPrefs.loadPrefs();
		Highscore.load();
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);

		var b = Conductor.instance.curBeat;
		var s = Conductor.instance.curStep;
		if (s != _lastStep) {
			_lastStep = s;
			stepHit(s);
		}
		if (b != _lastBeat) {
			_lastBeat = b;
			beatHit(b);
		}
	}

	public function stepHit(step:Int):Void {}
	public function beatHit(beat:Int):Void {}

	public static function switchState(nextState:Void->FlxState):Void {
		FlxG.camera.fade(FlxColor.BLACK, 0.25, false, function() {
			FlxG.switchState(nextState);
		});
	}

	public static function resetState():Void {
		FlxG.resetState();
	}

	// Unified keyboard + Xbox/gamepad navigation helpers
	public static function uiUp():Bool {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		return FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W
			|| (gp != null && (gp.justPressed.DPAD_UP || gp.justPressed.LEFT_STICK_DIGITAL_UP));
	}

	public static function uiDown():Bool {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		return FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S
			|| (gp != null && (gp.justPressed.DPAD_DOWN || gp.justPressed.LEFT_STICK_DIGITAL_DOWN));
	}

	public static function uiLeft():Bool {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		return FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A
			|| (gp != null && (gp.justPressed.DPAD_LEFT || gp.justPressed.LEFT_STICK_DIGITAL_LEFT));
	}

	public static function uiRight():Bool {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		return FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D
			|| (gp != null && (gp.justPressed.DPAD_RIGHT || gp.justPressed.LEFT_STICK_DIGITAL_RIGHT));
	}

	public static function uiAccept():Bool {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		return (FlxG.keys.justPressed.ENTER && !FlxG.keys.pressed.ALT) || FlxG.keys.justPressed.SPACE
			|| (gp != null && gp.justPressed.A);
	}

	public static function uiBack():Bool {
		var gp:FlxGamepad = FlxG.gamepads.lastActive;
		return FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE
			|| (gp != null && gp.justPressed.B);
	}
}
