package;

import flixel.FlxSprite;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.utils.Assets as OpenFlAssets;

using StringTools;

class HealthIcon extends FlxSprite
{
	public var sprTracker:FlxSprite;
	private var isOldIcon:Bool = false;
	private var isPlayer:Bool = false;
	private var char:String = '';
	public var iconFrames(default, null):Int = 2;

	public function new(char:String = 'bf', isPlayer:Bool = false)
	{
		super();
		isOldIcon = (char == 'bf-old');
		this.isPlayer = isPlayer;
		changeIcon(char);
		scrollFactor.set();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (sprTracker != null)
			setPosition(sprTracker.x + sprTracker.width + 12, sprTracker.y - 30);
	}

	public function swapOldIcon() {
		if(isOldIcon = !isOldIcon) changeIcon('bf-old');
		else changeIcon('bf');
	}

	private var iconOffsets:Array<Float> = [0, 0];
	private var visualOriginXByFrame:Array<Float> = [75, 75];
	private var visualOriginYByFrame:Array<Float> = [75, 75];
	public function changeIcon(char:String) {
		if(this.char != char) {
			var name:String = 'icons/' + char;
			if(!Paths.fileExists('images/' + name + '.png', IMAGE)) name = 'icons/icon-' + char; //Older versions of psych engine's support
			if(!Paths.fileExists('images/' + name + '.png', IMAGE)) name = 'icons/icon-face'; //Prevents crash from missing icon
			var file:Dynamic = Paths.image(name);

			loadGraphic(file); //Load stupidly first for getting the file size
			var rawW:Int = Std.int(width);
			var rawH:Int = Std.int(height);
			// Icons are usually square frames laid out horizontally.
			// Support both 2-frame (normal/losing) and 3-frame (normal/losing/winning) icon sheets.
			iconFrames = 2;
			if (rawH > 0) {
				if (rawW % 3 == 0 && Std.int(rawW / 3) == rawH) iconFrames = 3;
				else if (rawW % 2 == 0 && Std.int(rawW / 2) == rawH) iconFrames = 2;
			}
			var frameW:Int = (iconFrames > 0) ? Std.int(rawW / iconFrames) : rawW;
			if (frameW <= 0) frameW = rawH;
			if (frameW <= 0) frameW = 150;
			loadGraphic(file, true, frameW, rawH); //Then load it fr

			visualOriginXByFrame = [];
			visualOriginYByFrame = [];
			for (i in 0...iconFrames) {
				visualOriginXByFrame.push(frameWidth * 0.5);
				visualOriginYByFrame.push(frameHeight * 0.5);
			}

			// Compute a visual-center origin (based on non-transparent pixels) for each frame, so scaling/bumping
			// pivots from the icon image center even if the art isn't centered inside the 150x150 frame.
			for (i in 0...iconFrames) {
				visualOriginXByFrame[i] = frameWidth * 0.5;
				visualOriginYByFrame[i] = frameHeight * 0.5;
			}
			var sheet:BitmapData = (graphic != null) ? graphic.bitmap : null;
			if(sheet != null && frameWidth > 0 && frameHeight > 0) {
				try {
					for(i in 0...iconFrames) {
						var tmp = new BitmapData(frameWidth, frameHeight, true, 0x00000000);
						tmp.copyPixels(sheet, new Rectangle(i * frameWidth, 0, frameWidth, frameHeight), new Point(0, 0));
						var r = tmp.getColorBoundsRect(0xFF000000, 0x00000000, false);
						tmp.dispose();
						if(r != null && r.width > 0 && r.height > 0) {
							visualOriginXByFrame[i] = r.x + r.width * 0.5;
							visualOriginYByFrame[i] = r.y + r.height * 0.5;
						}
					}
				} catch(e:Dynamic) {
					// Fall back to frame center
					for (i in 0...iconFrames) {
						visualOriginXByFrame[i] = frameWidth * 0.5;
						visualOriginYByFrame[i] = frameHeight * 0.5;
					}
				}
			}
			// Per-frame offsets (Psych-style). Most icons are 150x150 per frame, so this will be 0.
			iconOffsets = [];
			var frameOffset:Float = (frameWidth - 150) / 2;
			for (i in 0...iconFrames) iconOffsets.push(frameOffset);
			updateHitbox();

			var frames:Array<Int> = [];
			for (i in 0...iconFrames) frames.push(i);
			animation.add(char, frames, 0, false, isPlayer);
			animation.play(char);
			this.char = char;

			antialiasing = ClientPrefs.globalAntialiasing;
			if(char.endsWith('-pixel')) {
				antialiasing = false;
			}
		}
	}

	override function updateHitbox()
	{
		super.updateHitbox();
		var frameIndex:Int = 0;
		if(animation != null && animation.curAnim != null) {
			frameIndex = animation.curAnim.curFrame;
			if(frameIndex < 0) frameIndex = 0;
			var maxFrame:Int = iconFrames - 1;
			if(maxFrame < 0) maxFrame = 0;
			if(frameIndex > maxFrame) frameIndex = maxFrame;
		}
		var originX:Float = (frameIndex < visualOriginXByFrame.length) ? visualOriginXByFrame[frameIndex] : (frameWidth * 0.5);
		var originY:Float = (frameIndex < visualOriginYByFrame.length) ? visualOriginYByFrame[frameIndex] : (frameHeight * 0.5);
		// Player icons are flipped via the animation (see animation.add(..., isPlayer)),
		// so mirror using isPlayer instead of sprite.flipX.
		if(isPlayer) originX = frameWidth - originX;
		origin.set(originX, originY);
		// Keep the icon centered even when scaled (prevents "bumping" from a corner)
		// NOTE: offset is in screen-space pixels (it is not scaled in Flixel draw),
		// so keep this unscaled and let positioning account for origin*scale.
		var off:Float = 0;
		if (iconOffsets != null && frameIndex >= 0 && frameIndex < iconOffsets.length) off = iconOffsets[frameIndex];
		offset.x = off;
		offset.y = off;
	}

	public function setFrameSafe(frame:Int):Void
	{
		if (animation == null || animation.curAnim == null) return;
		var maxFrame:Int = iconFrames - 1;
		if (maxFrame < 0) maxFrame = 0;
		if (frame < 0) frame = 0;
		if (frame > maxFrame) frame = maxFrame;
		animation.curAnim.curFrame = frame;
		updateHitbox();
	}

	public function getCharacter():String {
		return char;
	}
}

