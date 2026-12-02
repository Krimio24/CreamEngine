package funkin.play.notes;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import funkin.backend.ClientPrefs;
import openfl.utils.Assets;
#if sys
import sys.FileSystem;
#end

class Note extends FlxSprite {
	public var strumTime:Float = 0;
	public var noteData:Int = 0;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;
	public var wasGoodHit:Bool = false;
	public var sustainLength:Float = 0;
	public var isSustainNote:Bool = false;

	public static inline var noteWidth:Float = 112;

	static var cachedNoteFrames:FlxAtlasFrames;
	static var cacheAttempted:Bool = false;

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, isSustainNote:Bool = false) {
		super();
		this.strumTime = strumTime;
		this.noteData = noteData;
		this.isSustainNote = isSustainNote;

		var atlas = getNoteFrames();
		if (atlas != null) {
			frames = atlas;

			var animPrefix:String = switch (noteData % 4) {
				case 0: "noteLeft";
				case 1: "noteDown";
				case 2: "noteUp";
				case 3: "noteRight";
				default: "noteLeft";
			};

			animation.addByPrefix("scroll", animPrefix, 24, false);
			animation.play("scroll");
			setGraphicSize(Std.int(width * 0.7));
			updateHitbox();
		} else {
			var fallbackColor:Int = switch (noteData % 4) {
				case 0: 0xFFC24B99;
				case 1: 0xFF00FFFF;
				case 2: 0xFF12FA05;
				case 3: 0xFFF9393F;
				default: 0xFFFFFFFF;
			};
			makeGraphic(90, 90, fallbackColor);
		}

		antialiasing = ClientPrefs.data.antialiasing;
	}

	static function getNoteFrames():FlxAtlasFrames {
		if (cachedNoteFrames != null && cachedNoteFrames.parent != null && !cachedNoteFrames.parent.isDestroyed) {
			return cachedNoteFrames;
		}
		if (cacheAttempted && cachedNoteFrames == null) return null;
		cacheAttempted = true;

		var notePng = "assets/gameplay/notestyles/funkin/notes.png";
		var noteXml = "assets/gameplay/notestyles/funkin/notes.xml";

		var exists = Assets.exists(notePng) && Assets.exists(noteXml);
		#if sys
		if (!exists) exists = FileSystem.exists(notePng) && FileSystem.exists(noteXml);
		#end

		if (exists) {
			cachedNoteFrames = FlxAtlasFrames.fromSparrow(notePng, noteXml);
			if (cachedNoteFrames != null && cachedNoteFrames.parent != null) {
				cachedNoteFrames.parent.persist = true;
				cachedNoteFrames.parent.destroyOnNoUse = false;
			}
		}
		return cachedNoteFrames;
	}
}
