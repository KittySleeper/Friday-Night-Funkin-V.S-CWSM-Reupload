package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxMath;
import flixel.util.FlxColor;

class MenuItem extends FlxSprite
{
	public var targetY:Float = 0;
	public var flashingInt:Int = 0;
	// New: configurable layout parameters so different menus can choose spacing/base position
	public var baseY:Float = 480; // default FNF baseline
	public var spacing:Float = 120; // default FNF spacing between items

	public function new(x:Float, y:Float, weekName:String = '')
	{
		super(x, y);
		// Try to load the week-specific graphic, fallback to tutorial if not found
		var weekGraphic = Paths.image('storymenu/' + weekName);
		if (weekGraphic == null || weekGraphic.bitmap == null)
		{
			// Fallback to tutorial week graphic
			weekGraphic = Paths.image('storymenu/tutorial');
		}
		loadGraphic(weekGraphic);
		//trace('Test added: ' + WeekData.getWeekNumber(weekNum) + ' (' + weekNum + ')');
		antialiasing = ClientPrefs.globalAntialiasing;
	}

	private var isFlashing:Bool = false;

	public function startFlashing():Void
	{
		isFlashing = true;
	}

	// if it runs at 60fps, fake framerate will be 6
	// if it runs at 144 fps, fake framerate will be like 14, and will update the graphic every 0.016666 * 3 seconds still???
	// so it runs basically every so many seconds, not dependant on framerate??
	// I'm still learning how math works thanks whoever is reading this lol
	var fakeFramerate:Int = Math.round((1 / FlxG.elapsed) / 10);

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		y = FlxMath.lerp(y, (targetY * spacing) + baseY, CoolUtil.boundTo(elapsed * 10.2, 0, 1));

		if (isFlashing)
			flashingInt += 1;

		if (flashingInt % fakeFramerate >= Math.floor(fakeFramerate / 2))
			color = 0xFF33ffff;
		else
			color = FlxColor.WHITE;
	}
}

