package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

class GratitudeState extends MusicBeatState
{
    var container:FlxSpriteGroup;
    var prompt:FlxText;
    var elapsedTime:Float = 0;
    var exiting:Bool = false;
    var canProceed:Bool = false;

    override function create()
    {
        super.create();

        FlxG.mouse.visible = false;
        FlxG.camera.bgColor = FlxColor.BLACK;

        container = new FlxSpriteGroup();
        add(container);

        // Background panel (subtle vignette feel via alpha)
    var panel:FlxSprite = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, FlxColor.fromRGB(0, 0, 0, 0));
        container.add(panel);

        // Debug placeholder square/panel (no image)
        var img:FlxSprite = new FlxSprite();
        img.makeGraphic(Std.int(FlxG.width * 0.7), Std.int(FlxG.height * 0.35), 0xFF1E1E1E);
        img.screenCenter(X);
        img.y = Math.max(20, FlxG.height * 0.18);
        container.add(img);

        // Message text
        var msg:String = "Huge thanks to the FNF Vs CWSM team and everyone who joined. You're amazing — thanks for being part of it!";
        var text:FlxText = new FlxText(0, img.y + img.height + 20, FlxG.width - 120, msg, 24);
        text.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        text.x = 60;
        container.add(text);

        // Prompt text
        prompt = new FlxText(0, FlxG.height - 80, FlxG.width, 'Press ENTER to continue', 18);
        prompt.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.YELLOW, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        add(prompt);

        // Start invisible and fade in
        container.alpha = 0;
        prompt.alpha = 0;
        FlxTween.tween(container, {alpha: 1}, 1.0, {ease: FlxEase.quadOut});
        FlxTween.tween(prompt, {alpha: 1}, 1.0, {ease: FlxEase.quadOut, startDelay: 0.3, onComplete: function(_){ canProceed = true; }});
    }

    override function update(elapsed:Float)
    {
        super.update(elapsed);

        elapsedTime += elapsed;

        // Subtle pulse on the prompt
        if (prompt != null)
        {
            var s:Float = 1 + 0.03 * Math.sin(elapsedTime * 4.5);
            prompt.scale.set(s, s);
        }

        if (!exiting && canProceed && FlxG.keys.justPressed.ENTER)
        {
            proceed();
        }
    }

    function proceed():Void
    {
        exiting = true;
        FlxG.camera.fade(FlxColor.BLACK, 1.0, false, function() {
            FlxG.switchState(new TitleState());
        });
    }
}
