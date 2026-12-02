package funkin.ui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFrame;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import openfl.utils.Assets;

using StringTools;

enum Alignment {
	LEFT;
	CENTERED;
	RIGHT;
}

/**
 * Animated Sparrow font renderer using `assets/ui/fonts/bold.png` + `bold.xml`
 * (with `default.png` + `default.xml` fallback for digits/extra glyphs).
 * Designed to match Psych Engine's Alphabet API for menus & TitleState.
 */
class Alphabet extends FlxSpriteGroup {
	static var boldFrames:FlxAtlasFrames;
	static var defaultFrames:FlxAtlasFrames;
	static var framesAttempted:Bool = false;

	public var text(default, set):String = "";
	public var bold:Bool = true;
	public var letters:Array<FlxSprite> = [];

	public var isMenuItem:Bool = false;
	public var targetY:Int = 0;
	public var changeX:Bool = true;
	public var changeY:Bool = true;
	public var alignment:Alignment = LEFT;
	public var scaleX:Float = 1.0;
	public var scaleY:Float = 1.0;
	public var distancePerItem:FlxPoint = new FlxPoint(20, 120);
	public var startPosition:FlxPoint = new FlxPoint(0, 0);
	public var textWidth(default, null):Float = 0;

	public function new(x:Float, y:Float, text:String = "", bold:Bool = true) {
		super(x, y);
		this.startPosition.set(x, y);
		this.bold = bold;
		this.text = text;
	}

	static function ensureFrames():Void {
		if (boldFrames != null && (boldFrames.parent == null || boldFrames.parent.isDestroyed)) {
			boldFrames = null;
			framesAttempted = false;
		}
		if (defaultFrames != null && (defaultFrames.parent == null || defaultFrames.parent.isDestroyed)) {
			defaultFrames = null;
			framesAttempted = false;
		}
		if (framesAttempted) return;
		framesAttempted = true;

		if (boldFrames == null && Assets.exists("assets/ui/fonts/bold.png") && Assets.exists("assets/ui/fonts/bold.xml")) {
			try {
				boldFrames = FlxAtlasFrames.fromSparrow("assets/ui/fonts/bold.png", "assets/ui/fonts/bold.xml");
				if (boldFrames != null && boldFrames.parent != null) {
					boldFrames.parent.persist = true;
					boldFrames.parent.destroyOnNoUse = false;
				}
			} catch (e:Dynamic) {
				trace('Alphabet: failed to load bold font: $e');
			}
		}

		if (defaultFrames == null && Assets.exists("assets/ui/fonts/default.png") && Assets.exists("assets/ui/fonts/default.xml")) {
			try {
				defaultFrames = FlxAtlasFrames.fromSparrow("assets/ui/fonts/default.png", "assets/ui/fonts/default.xml");
				if (defaultFrames != null && defaultFrames.parent != null) {
					defaultFrames.parent.persist = true;
					defaultFrames.parent.destroyOnNoUse = false;
				}
			} catch (e:Dynamic) {
				trace('Alphabet: failed to load default font: $e');
			}
		}
	}

	function set_text(newText:String):String {
		if (newText == null) newText = "";
		if (this.text == newText && letters.length > 0) return newText;
		this.text = newText;
		rebuild();
		return newText;
	}

	public function setScale(newX:Float, ?newY:Float):Void {
		scaleX = newX;
		scaleY = (newY != null) ? newY : newX;
		rebuild();
	}

	public function setAlignmentFromString(align:String):Void {
		switch (align.toLowerCase().trim()) {
			case "right": alignment = RIGHT;
			case "center", "centered": alignment = CENTERED;
			default: alignment = LEFT;
		}
		updateAlignment();
	}

	function rebuild():Void {
		for (l in letters) {
			remove(l, true);
			l.destroy();
		}
		letters = [];
		ensureFrames();

		var xPos:Float = 0;
		var yPos:Float = 0;
		var maxLineW:Float = 0;

		var lines = text.split("\n");
		for (lineIdx in 0...lines.length) {
			var line = lines[lineIdx];
			xPos = 0;

			for (i in 0...line.length) {
				var ch = line.charAt(i);
				if (ch == " ") {
					xPos += 28 * scaleX;
					continue;
				}

				var prefix = prefixFor(ch, bold);
				if (prefix == null) {
					xPos += 22 * scaleX;
					continue;
				}

				var atlas:FlxAtlasFrames = bold ? boldFrames : defaultFrames;
				var frame:FlxFrame = safeGetFrame(atlas, prefix + "0000");

				// Fallback to defaultFrames for digits or missing bold symbols, or vice versa
				if (frame == null) {
					var altAtlas = (atlas == boldFrames) ? defaultFrames : boldFrames;
					var altPrefix = prefixFor(ch, altAtlas == boldFrames);
					if (altPrefix != null) {
						frame = safeGetFrame(altAtlas, altPrefix + "0000");
						if (frame != null) {
							atlas = altAtlas;
							prefix = altPrefix;
						}
					}
				}

				if (frame == null || frame.frame == null) {
					xPos += 20 * scaleX;
					continue;
				}

				var glyphH = frame.sourceSize != null ? frame.sourceSize.y : frame.frame.height;
				var glyph = new FlxSprite(xPos, yPos + (68 - glyphH) * scaleY);
				glyph.frames = atlas;
				glyph.animation.addByPrefix("idle", prefix, 24, true);
				var idleAnim = glyph.animation.getByName("idle");
				if (idleAnim != null && idleAnim.numFrames > 1) {
					glyph.animation.play("idle", true, false, FlxG.random.int(0, idleAnim.numFrames - 1));
				} else {
					glyph.animation.play("idle", true);
				}
				glyph.origin.set(0, 0);
				glyph.scale.set(scaleX, scaleY);
				glyph.updateHitbox();
				glyph.antialiasing = true;
				add(glyph);
				letters.push(glyph);

				xPos += (frame.frame.width + 2) * scaleX;
			}

			if (xPos > maxLineW) maxLineW = xPos;
			yPos += 75 * scaleY;
		}

		textWidth = maxLineW;
		updateAlignment();
	}

	function updateAlignment():Void {
		if (alignment == LEFT) return;
		var offset = (alignment == CENTERED) ? -textWidth * 0.5 : -textWidth;
		for (l in letters) {
			l.x += offset;
		}
	}

	public function snapToPosition():Void {
		if (isMenuItem) {
			if (changeX) x = (targetY * distancePerItem.x) + startPosition.x;
			if (changeY) y = (targetY * 1.3 * distancePerItem.y) + startPosition.y;
		}
	}

	override public function update(elapsed:Float):Void {
		if (isMenuItem) {
			var lerpVal:Float = FlxMath.bound(elapsed * 9.6, 0, 1);
			if (changeX) {
				x = FlxMath.lerp(x, (targetY * distancePerItem.x) + startPosition.x, lerpVal);
			}
			if (changeY) {
				y = FlxMath.lerp(y, (targetY * 1.3 * distancePerItem.y) + startPosition.y, lerpVal);
			}
		}
		super.update(elapsed);
	}

	static function safeGetFrame(atlas:FlxAtlasFrames, name:String):FlxFrame {
		if (atlas == null) return null;
		try {
			return atlas.getByName(name);
		} catch (_:Dynamic) {
			return null;
		}
	}

	static function prefixFor(char:String, isBold:Bool):Null<String> {
		var upper = char.toUpperCase();
		if (isBold) {
			if (upper >= "A" && upper <= "Z") return upper;
		} else {
			if (char >= "a" && char <= "z") return char + " lowercase";
			if (char >= "A" && char <= "Z") return char + " capital";
		}
		if (char >= "0" && char <= "9") return char;

		return switch (char) {
			case ".": "-period-";
			case ",": "-comma-";
			case "!": "-exclamation point-";
			case "?": "-question mark-";
			case "-": "-dash-";
			case "'", "’": "-apostraphie-";
			case "&": "-andpersand-";
			case "/": "-forward slash-";
			case "\\": "-back slash-";
			case "<": "-less than-";
			case ">": "-greater than-";
			case "\"": "-start quote-";
			case "@", "*", "#", "%", "^", "+", "=", "|", "~", "$", "(", ")", "[", "]", ":", ";", "_": char;
			default: null;
		};
	}
}
