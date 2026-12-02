package funkin.backend;

import flixel.FlxSubState;
import funkin.Conductor;

class MusicBeatSubstate extends FlxSubState {
	var _lastBeat:Int = -1;
	var _lastStep:Int = -1;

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
}
