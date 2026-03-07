#if sys
package;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionSprite.GraphicTransTileDiamond;
import flixel.addons.transition.FlxTransitionableState;
import flixel.addons.transition.TransitionData;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.util.FlxTimer;
import flixel.text.FlxText;
import flixel.system.FlxSound;
import lime.app.Application;
#if windows
import Discord.DiscordClient;
#end
import openfl.display.BitmapData;
import openfl.utils.Assets;
import haxe.Exception;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
#if cpp
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class Cache extends MusicBeatState
{
	public static var bitmapData:Map<String,FlxGraphic>;
	public static var bitmapData2:Map<String,FlxGraphic>;

	var images = [];
	var music = [];

	var shitz:FlxText;
	var loadingSkull:FlxSprite;
	var loadingBarBG:FlxSprite;
	var loadingBarFill:FlxSprite;
	var totalToCache:Int = 1;
	var cachedCount:Int = 0;
	var cacheDone:Bool = false;
	var switched:Bool = false;

	override function create()
	{
		FlxG.mouse.visible = false;

		FlxG.worldBounds.set(0,0);

		bitmapData = new Map<String,FlxGraphic>();
		bitmapData2 = new Map<String,FlxGraphic>();

		// Minecraft dirt tiled background (generated so it always fills the screen)
		var dirtGraphic:FlxGraphic = Paths.image('mainmenu/menu_elements/minecraft_dirt', 'preload');
		if (dirtGraphic != null && dirtGraphic.bitmap != null)
		{
			var dirt:BitmapData = dirtGraphic.bitmap;
			// The provided dirt texture is large (e.g. 512x512). Scale it DOWN to a block-sized tile.
			var desiredTileSize:Int = Std.int(Math.floor(Math.min(FlxG.width, FlxG.height) / 8));
			if (desiredTileSize < 64) desiredTileSize = 64;
			if (desiredTileSize > 128) desiredTileSize = 128;
			var scale:Float = desiredTileSize / dirt.width;
			var scaledTileSize:Int = desiredTileSize;
			var scaledTile:BitmapData = new BitmapData(scaledTileSize, scaledTileSize, false, 0xFF000000);
			scaledTile.draw(dirt, new openfl.geom.Matrix(scale, 0, 0, scale, 0, 0), null, null, null, false);

			// Precompute 90° rotations to break repetition.
			var tiles:Array<BitmapData> = [];
			tiles.push(scaledTile);
			for (i in 1...4)
			{
				var t:BitmapData = new BitmapData(scaledTileSize, scaledTileSize, false, 0xFF000000);
				var rm:openfl.geom.Matrix = new openfl.geom.Matrix();
				rm.translate(-scaledTileSize * 0.5, -scaledTileSize * 0.5);
				rm.rotate(i * (Math.PI / 2));
				rm.translate(scaledTileSize * 0.5, scaledTileSize * 0.5);
				t.draw(scaledTile, rm, null, null, null, false);
				tiles.push(t);
			}
			var bgData:BitmapData = new BitmapData(FlxG.width, FlxG.height, false, 0xFF000000);
			var stepX:Int = scaledTileSize;
			var stepY:Int = scaledTileSize;
			var rect:openfl.geom.Rectangle = new openfl.geom.Rectangle(0, 0, stepX, stepY);
			var pt:openfl.geom.Point = new openfl.geom.Point();
			var y:Int = 0;
			while (y < bgData.height)
			{
				var x:Int = 0;
				while (x < bgData.width)
				{
					pt.x = x;
					pt.y = y;
					var pick:Int = FlxG.random.int(0, 3);
					bgData.copyPixels(tiles[pick], rect, pt);
					x += stepX;
				}
				y += stepY;
			}

			// Darken it so it isn't overly bright.
			bgData.colorTransform(bgData.rect, new openfl.geom.ColorTransform(0.65, 0.65, 0.65, 1));
			var bgGraph:FlxGraphic = FlxGraphic.fromBitmapData(bgData);
			bgGraph.persist = true;
			bgGraph.destroyOnNoUse = false;
			var menuBG:FlxSprite = new FlxSprite(0, 0);
			menuBG.loadGraphic(bgGraph);
			menuBG.antialiasing = false;
			add(menuBG);
		}
		else
		{
			var menuBG:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
			add(menuBG);
		}

		loadingSkull = new FlxSprite();
		loadingSkull.frames = Paths.getSparrowAtlas('loading_skull', 'preload');
		loadingSkull.animation.addByPrefix('idle', 'idle', 24, true);
		loadingSkull.animation.play('idle');
		loadingSkull.antialiasing = false;
		loadingSkull.scale.set(3, 3);
		loadingSkull.updateHitbox();
		loadingSkull.screenCenter(X);
		loadingSkull.y = Math.round(FlxG.height * 0.22);
		add(loadingSkull);

		// Loading bar
		var barTargetW:Int = Std.int(FlxG.width * 0.6);
		var barY:Int = Math.round(FlxG.height * 0.75);
		var bgGraph:FlxGraphic = Paths.image('xpbar/empty', 'preload');
		var fillGraph:FlxGraphic = Paths.image('xpbar/full', 'preload');
		var barScale:Float = 1;
		if (bgGraph != null && bgGraph.width > 0)
		{
			barScale = barTargetW / bgGraph.width;
			if (barScale < 1) barScale = 1;
		}

		loadingBarBG = new FlxSprite();
		if (bgGraph != null) loadingBarBG.loadGraphic(bgGraph);
		loadingBarBG.antialiasing = false;
		loadingBarBG.scale.set(barScale, barScale);
		loadingBarBG.updateHitbox();
		loadingBarBG.screenCenter(X);
		loadingBarBG.y = barY;
		add(loadingBarBG);

		loadingBarFill = new FlxSprite(loadingBarBG.x, loadingBarBG.y);
		if (fillGraph != null) loadingBarFill.loadGraphic(fillGraph);
		loadingBarFill.antialiasing = false;
		loadingBarFill.scale.set(barScale, barScale);
		loadingBarFill.updateHitbox();
		loadingBarFill.clipRect = new FlxRect(0, 0, 0, loadingBarFill.frameHeight);
		add(loadingBarFill);

		shitz = new FlxText(0, loadingBarBG.y + loadingBarBG.height + 14, FlxG.width, "Loading...", 12);
		shitz.scrollFactor.set();
		shitz.setFormat(Paths.font("vcr.ttf"), 26, 0xFFAEEE7A, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(shitz);

		#if cpp
		for (i in FileSystem.readDirectory(FileSystem.absolutePath("assets/shared/images/characters")))
		{
			if (!i.endsWith(".png"))
				continue;
			images.push(i);
		}

		for (i in FileSystem.readDirectory(FileSystem.absolutePath("assets/songs")))
		{
			music.push(i);
		}
		#end

		totalToCache = images.length;
		if (totalToCache <= 0) totalToCache = 1;

		sys.thread.Thread.create(() -> {
			cache();
		});

		super.create();
	}

	override function update(elapsed) 
	{
		var percent:Float = cachedCount / totalToCache;
		if (percent < 0) percent = 0;
		if (percent > 1) percent = 1;
		if (loadingBarFill != null)
		{
			var w:Float = loadingBarFill.frameWidth * percent;
			if (w < 0) w = 0;
			if (w > loadingBarFill.frameWidth) w = loadingBarFill.frameWidth;
			loadingBarFill.clipRect = new FlxRect(0, 0, w, loadingBarFill.frameHeight);
		}
		if (shitz != null)
		{
			shitz.text = 'Loading... ' + Std.int(percent * 100) + '%';
		}
		if (cacheDone && !switched)
		{
			switched = true;
			FlxG.switchState(new GratitudeState());
		}
		super.update(elapsed);
	}

	function cache()
	{
		#if !linux

		for (i in images)
		{
			var replaced = i.replace(".png","");
			var data:BitmapData = BitmapData.fromFile("assets/shared/images/characters/" + i);
			var graph = FlxGraphic.fromBitmapData(data);
			graph.persist = true;
			graph.destroyOnNoUse = false;
			bitmapData.set(replaced,graph);
			cachedCount++;
			trace(i);
		}



		for (i in music)
		{
			trace(i);
		}


		#end
		cacheDone = true;
	}

}
#end
