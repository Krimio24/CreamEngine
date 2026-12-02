package;

import funkin.play.PlayState;
import funkin.ui.mainmenu.MainMenuState;
import flixel.FlxG;
import flixel.FlxGame;
import openfl.display.Sprite;
import funkin.ui.FunkinSoundTray;
import funkin.ui.title.TitleState;
import funkin.backend.ClientPrefs;
import funkin.backend.Highscore;
import funkin.backend.EngineOverlay;

class Main extends Sprite {
	var game:FlxGame;
	public static var fpsOverlay:EngineOverlay;

	public function new() {
		super();

		game = new FlxGame(1280, 720, TitleState, 90, 90, true, false);

		@:privateAccess
		game._customSoundTray = FunkinSoundTray;

		addChild(game);

		fpsOverlay = new EngineOverlay(10, 6);
		addChild(fpsOverlay);

		ClientPrefs.loadPrefs();
		Highscore.load();
	}

	static function main():Void {
		openfl.Lib.current.addChild(new Main());
	}
}
