package funkin.backend;

import flixel.util.FlxSave;

class Highscore {
	public static var songScores:Map<String, Int> = new Map();
	public static var songRating:Map<String, Float> = new Map();
	public static var weekScores:Map<String, Int> = new Map();
	static var loaded:Bool = false;

	public static function load():Void {
		if (loaded) return;
		loaded = true;

		var save:FlxSave = new FlxSave();
		save.bind("creamengine_scores", "krimio24");

		if (save.data.songScores != null) {
			var scores:Map<String, Int> = cast save.data.songScores;
			for (k => v in scores) songScores.set(k, v);
		}
		if (save.data.songRating != null) {
			var ratings:Map<String, Float> = cast save.data.songRating;
			for (k => v in ratings) songRating.set(k, v);
		}
		if (save.data.weekScores != null) {
			var wScores:Map<String, Int> = cast save.data.weekScores;
			for (k => v in wScores) weekScores.set(k, v);
		}
		save.close();
	}

	static function flushSave():Void {
		var save:FlxSave = new FlxSave();
		save.bind("creamengine_scores", "krimio24");
		save.data.songScores = songScores;
		save.data.songRating = songRating;
		save.data.weekScores = weekScores;
		save.flush();
		save.close();
	}

	public static function formatSong(song:String, diff:String):String {
		return '${song.toLowerCase()}-${diff.toLowerCase()}';
	}

	public static function saveScore(song:String, score:Int = 0, ?diff:String = "normal", ?rating:Float = -1):Void {
		load();
		var daSong = formatSong(song, diff);
		var prevScore = songScores.exists(daSong) ? songScores.get(daSong) : 0;
		if (score > prevScore) {
			songScores.set(daSong, score);
			if (rating >= 0) songRating.set(daSong, rating);
			flushSave();
		} else if (rating > (songRating.exists(daSong) ? songRating.get(daSong) : -1)) {
			songRating.set(daSong, rating);
			flushSave();
		}
	}

	public static function saveWeekScore(week:String, score:Int = 0, ?diff:String = "normal"):Void {
		load();
		var daWeek = formatSong(week, diff);
		var prev = weekScores.exists(daWeek) ? weekScores.get(daWeek) : 0;
		if (score > prev) {
			weekScores.set(daWeek, score);
			flushSave();
		}
	}

	public static function getScore(song:String, diff:String = "normal"):Int {
		load();
		var daSong = formatSong(song, diff);
		return songScores.exists(daSong) ? songScores.get(daSong) : 0;
	}

	public static function getRating(song:String, diff:String = "normal"):Float {
		load();
		var daSong = formatSong(song, diff);
		return songRating.exists(daSong) ? songRating.get(daSong) : 0.0;
	}

	public static function getWeekScore(week:String, diff:String = "normal"):Int {
		load();
		var daWeek = formatSong(week, diff);
		return weekScores.exists(daWeek) ? weekScores.get(daWeek) : 0;
	}

	public static function resetSong(song:String, diff:String = "normal"):Void {
		load();
		var daSong = formatSong(song, diff);
		songScores.set(daSong, 0);
		songRating.set(daSong, 0.0);
		flushSave();
	}

	public static function resetWeek(week:String, diff:String = "normal"):Void {
		load();
		var daWeek = formatSong(week, diff);
		weekScores.set(daWeek, 0);
		flushSave();
	}

	public static function resetAll():Void {
		songScores.clear();
		songRating.clear();
		weekScores.clear();
		flushSave();
	}
}
