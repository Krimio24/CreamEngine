package funkin.backend;

import openfl.display.Sprite;
import openfl.events.Event;
import openfl.system.System;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import haxe.Timer;
import flixel.FlxG;

class EngineOverlay extends Sprite {
	public static var instance:EngineOverlay;
	public static var showExtended:Bool = false;

	var textField:TextField;
	var times:Array<Float> = [];
	var currentFPS:Int = 0;

	public function new(x:Float = 10, y:Float = 6) {
		super();
		instance = this;
		this.x = x;
		this.y = y;

		textField = new TextField();
		textField.selectable = false;
		textField.mouseEnabled = false;
		textField.autoSize = TextFieldAutoSize.LEFT;
		textField.multiline = true;
		textField.defaultTextFormat = new TextFormat("_sans", 13, 0xFFFFFF, true);
		textField.text = "FPS: 0";
		addChild(textField);

		addEventListener(Event.ENTER_FRAME, onEnterFrame);
	}

	public static function setVisible(val:Bool):Void {
		if (instance != null) instance.visible = val;
	}

	function onEnterFrame(_:Event):Void {
		var now = Timer.stamp() * 1000.0;
		times.push(now);
		while (times.length > 0 && times[0] < now - 1000.0) {
			times.shift();
		}
		currentFPS = times.length;

		if (FlxG.keys != null && FlxG.keys.justPressed.F3) {
			showExtended = !showExtended;
		}

		var memMB:Float = Math.round((System.totalMemory / (1024.0 * 1024.0)) * 10.0) / 10.0;
		var stateCls = FlxG.state != null ? Type.getClass(FlxG.state) : null;
		var stateName = stateCls != null ? Type.getClassName(stateCls).split(".").pop() : "Boot";

		var out = 'FPS: $currentFPS  |  MEM: ${memMB} MB';
		if (showExtended) {
			out += '\nCreamEngine v1.0  |  State: $stateName  |  BPM: ${Conductor.instance.bpm}  |  Beat: ${Conductor.instance.curBeat}';
		}
		textField.text = out;
	}
}
