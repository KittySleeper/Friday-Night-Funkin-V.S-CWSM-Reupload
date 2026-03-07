package;

import flixel.system.FlxBasePreloader;
import openfl.Lib;
import openfl.Assets;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.geom.Point;
import openfl.geom.ColorTransform;
import openfl.text.Font;
import openfl.text.TextField;
import openfl.text.TextFormat;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

@:bitmap("assets/preload/images/loading_skull.png") class LoadingSkullAtlas extends BitmapData {}
@:bitmap("assets/preload/images/mainmenu/menu_elements/minecraft_dirt.png") class DirtTileImage extends BitmapData {}
@:bitmap("assets/preload/images/xpbar/empty.png") class XpBarEmptyImage extends BitmapData {}
@:bitmap("assets/preload/images/xpbar/full.png") class XpBarFullImage extends BitmapData {}
@:font("assets/fonts/vrc.ttf") class PreloaderVrcFont extends Font {}

private typedef SkullFrame = {
    var name:String;
    var idx:Int;
    var x:Int;
    var y:Int;
    var width:Int;
    var height:Int;
    var frameX:Int;
    var frameY:Int;
    var frameWidth:Int;
    var frameHeight:Int;
}

class Preloader extends FlxBasePreloader
{
    public function new(MinDisplayTime:Float = 0.35, ?AllowedURLs:Array<String>)
    {
        super(MinDisplayTime, AllowedURLs);
    }

    var bgBitmap:Bitmap;
    var percentText:TextField;

    var skullHolder:Sprite;
    var skullBitmap:Bitmap;
    var skullFrames:Array<SkullFrame> = [];
    var skullFrameIndex:Int = 0;
    var skullLastTime:Int = 0;
    var skullCanvasWidth:Int = 0;
    var skullCanvasHeight:Int = 0;
    static inline var SKULL_FPS:Int = 12;

    var barBG:Bitmap;
    var barFill:Bitmap;
    var barFillRect:Rectangle;
    var barW:Float = 0;
    var barH:Float = 0;

    override function create():Void
    {
        // Let Flixel set up its internals first.
        super.create();

        _width = Lib.current.stage.stageWidth;
        _height = Lib.current.stage.stageHeight;
        if (_width <= 0) _width = 1280;
        if (_height <= 0) _height = 720;

        // Minecraft dirt tiled background
        var dirt:BitmapData = new DirtTileImage(0, 0);
        // The provided dirt texture is large (e.g. 512x512). Scale it DOWN to a block-sized tile.
        var desiredTileSize:Int = Std.int(Math.floor(Math.min(_width, _height) / 8));
        if (desiredTileSize < 64) desiredTileSize = 64;
        if (desiredTileSize > 128) desiredTileSize = 128;
        var scale:Float = desiredTileSize / dirt.width;
        var m:Matrix = new Matrix();
        m.scale(scale, scale);
        // Force square tile size to keep 90° rotations simple.
        var scaledTileSize:Int = desiredTileSize;
        var scaledTile:BitmapData = new BitmapData(scaledTileSize, scaledTileSize, false, 0x000000);
        scaledTile.draw(dirt, m, null, null, null, false);

        // Precompute 90° rotations so the pattern breaks up.
        var tiles:Array<BitmapData> = [];
        tiles.push(scaledTile);
        for (i in 1...4)
        {
            var t:BitmapData = new BitmapData(scaledTileSize, scaledTileSize, false, 0x000000);
            var rm:Matrix = new Matrix();
            rm.translate(-scaledTileSize * 0.5, -scaledTileSize * 0.5);
            rm.rotate(i * (Math.PI / 2));
            rm.translate(scaledTileSize * 0.5, scaledTileSize * 0.5);
            t.draw(scaledTile, rm, null, null, null, false);
            tiles.push(t);
        }
        var bgData:BitmapData = new BitmapData(Std.int(_width), Std.int(_height), false, 0x000000);
        var pt:Point = new Point();
        var stepX:Int = scaledTileSize;
        var stepY:Int = scaledTileSize;
        var rect:Rectangle = new Rectangle(0, 0, stepX, stepY);
        var y:Int = 0;
        while (y < bgData.height)
        {
            var x:Int = 0;
            while (x < bgData.width)
            {
                pt.x = x;
                pt.y = y;
                var pick:Int = Std.random(4);
                bgData.copyPixels(tiles[pick], rect, pt);
                x += stepX;
            }
            y += stepY;
        }

        // Darken it so it isn't overly bright.
        bgData.colorTransform(bgData.rect, new ColorTransform(0.65, 0.65, 0.65, 1));
        bgBitmap = new Bitmap(bgData);
        // Place it above Flixel's own solid background (usually the first child).
        addChildAt(bgBitmap, (numChildren >= 1) ? 1 : 0);

        // Skull animation (center)
        skullHolder = new Sprite();
        skullBitmap = new Bitmap(new LoadingSkullAtlas(0, 0));
        skullHolder.addChild(skullBitmap);
        parseSkullFrames();
        applySkullFrame(0);
        addChild(skullHolder);

        // Progress bar (bottom) using xpbar textures
        var barX:Float = Math.floor(_width * 0.5);
        var barY:Float = Math.floor(_height * 0.80);
        barW = Math.floor(_width * 0.60);
        barH = 18;
        var bgBmp:BitmapData = new XpBarEmptyImage(0, 0);
        var fillBmp:BitmapData = new XpBarFullImage(0, 0);
        var barScale:Float = barW / bgBmp.width;
        // keep it readable
        if (barScale < 1) barScale = 1;
        barBG = new Bitmap(bgBmp);
        barBG.smoothing = false;
        barBG.scaleX = barBG.scaleY = barScale;
        barBG.x = Math.floor(barX - (barBG.width * 0.5));
        barBG.y = Math.floor(barY);
        addChild(barBG);

        barFill = new Bitmap(fillBmp);
        barFill.smoothing = false;
        barFill.scaleX = barFill.scaleY = barScale;
        barFill.x = barBG.x;
        barFill.y = barBG.y;
        barFillRect = new Rectangle(0, 0, 0, fillBmp.height);
        barFill.scrollRect = barFillRect;
        addChild(barFill);
        drawBar(0);

        percentText = new TextField();
        percentText.selectable = false;
        percentText.mouseEnabled = false;
        percentText.embedFonts = false;
        percentText.width = _width;
        percentText.height = 42;
        percentText.x = 0;
        percentText.y = Math.floor(barBG.y + barBG.height + 8);
        var preloaderFontName:String = "_sans";
        try
        {
            Font.registerFont(PreloaderVrcFont);
            preloaderFontName = new PreloaderVrcFont().fontName;
            percentText.embedFonts = true;
        }
        catch (_)
        {
            percentText.embedFonts = false;
        }
        var tf:TextFormat = new TextFormat(preloaderFontName, 26, 0xAEEE7A, true);
        tf.align = "center";
        percentText.defaultTextFormat = tf;
        percentText.text = "Loading... 0%";
        percentText.setTextFormat(tf);
        addChild(percentText);
    }

    override function update(Percent:Float):Void
    {
        var p:Float = Percent;
        if (p < 0) p = 0;
        if (p > 1) p = 1;
        drawBar(p);
        if (percentText != null) percentText.text = "Loading... " + Std.int(p * 100) + "%";

        // Animate skull independent of Percent
        var now:Int = Lib.getTimer();
        var frameMs:Int = Std.int(1000 / SKULL_FPS);
        if (now - skullLastTime >= frameMs)
        {
            skullLastTime = now;
            if (skullFrames != null && skullFrames.length > 0)
            {
                skullFrameIndex++;
                if (skullFrameIndex >= skullFrames.length) skullFrameIndex = 0;
                applySkullFrame(skullFrameIndex);
            }
        }

        super.update(Percent);
    }

    function drawBar(p:Float):Void
    {
        if (barFill == null || barFill.bitmapData == null) return;
        if (barFillRect == null) barFillRect = new Rectangle(0, 0, 0, barFill.bitmapData.height);
        var w:Float = barFill.bitmapData.width * p;
        if (w < 0) w = 0;
        if (w > barFill.bitmapData.width) w = barFill.bitmapData.width;
        barFillRect.width = w;
        barFill.scrollRect = barFillRect;
    }

    function parseSkullFrames():Void
    {
        try
        {
            var xmlStr:String = getLoadingSkullXmlText();
            if (xmlStr == null || xmlStr.length <= 0) return;
            var xml = Xml.parse(xmlStr).firstElement();
            for (node in xml.elements())
            {
                if (node.nodeName != 'SubTexture') continue;
                var name = node.get('name');
                if (name == null || name.indexOf('idle') != 0) continue;
                var idxStr:String = name.substr(4);
                var parsedIdx:Null<Int> = Std.parseInt(idxStr);
                var idx:Int = (parsedIdx != null) ? parsedIdx : 0;
                skullFrames.push({
                    name: name,
                    idx: idx,
                    x: Std.parseInt(node.get('x')),
                    y: Std.parseInt(node.get('y')),
                    width: Std.parseInt(node.get('width')),
                    height: Std.parseInt(node.get('height')),
                    frameX: Std.parseInt(node.get('frameX')),
                    frameY: Std.parseInt(node.get('frameY')),
                    frameWidth: Std.parseInt(node.get('frameWidth')),
                    frameHeight: Std.parseInt(node.get('frameHeight'))
                });
            }
            // Sort by name so idle0000..idle0008 stays in order
            skullFrames.sort(function(a, b) return a.idx - b.idx);

            skullCanvasWidth = 0;
            skullCanvasHeight = 0;
            for (frame in skullFrames)
            {
                if (frame.frameWidth > skullCanvasWidth) skullCanvasWidth = frame.frameWidth;
                if (frame.frameHeight > skullCanvasHeight) skullCanvasHeight = frame.frameHeight;
            }

            if (skullCanvasWidth <= 0 && skullBitmap != null && skullBitmap.bitmapData != null)
                skullCanvasWidth = skullBitmap.bitmapData.width;
            if (skullCanvasHeight <= 0 && skullBitmap != null && skullBitmap.bitmapData != null)
                skullCanvasHeight = skullBitmap.bitmapData.height;
        }
        catch (_)
        {
            // If parsing fails, keep empty and we'll just show the full atlas.
        }
    }

    function getLoadingSkullXmlText():String
    {
        var candidates:Array<String> = [
            'assets/images/loading_skull.xml',
            'assets/preload/images/loading_skull.xml'
        ];

        for (id in candidates)
        {
            try {
                var txt:String = Assets.getText(id);
                if (txt != null && txt.length > 0) return txt;
            } catch (_)
            {
            }
        }

        #if sys
        for (path in candidates)
        {
            if (FileSystem.exists(path))
            {
                try {
                    var txt:String = File.getContent(path);
                    if (txt != null && txt.length > 0) return txt;
                } catch (_)
                {
                }
            }
        }
        #end

        return null;
    }

    function applySkullFrame(index:Int):Void
    {
        if (skullFrames == null || skullFrames.length <= 0)
        {
            skullBitmap.scrollRect = null;
            skullBitmap.x = 0;
            skullBitmap.y = 0;
            skullHolder.x = (_width - skullBitmap.width) * 0.5;
            skullHolder.y = (_height - skullBitmap.height) * 0.5;
            return;
        }

        var f:SkullFrame = skullFrames[index];
        if (skullCanvasWidth <= 0) skullCanvasWidth = f.frameWidth;
        if (skullCanvasHeight <= 0) skullCanvasHeight = f.frameHeight;

        skullBitmap.scrollRect = new Rectangle(f.x, f.y, f.width, f.height);
        // Keep the skull anchored to a fixed canvas so it doesn't drift between frames.
        skullBitmap.x = Math.floor((skullCanvasWidth - f.width) * 0.5);
        skullBitmap.y = Math.floor((skullCanvasHeight - f.height) * 0.5);

        var scale:Float = Math.min(_width / 1280, _height / 720) * 3;
        skullHolder.scaleX = skullHolder.scaleY = scale;
        skullHolder.x = Math.floor((_width - (skullCanvasWidth * scale)) * 0.5);
        skullHolder.y = Math.floor((_height - (skullCanvasHeight * scale)) * 0.5) - Math.floor(_height * 0.05);
    }
}