package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.util.FlxColor;

class MinecraftHud extends FlxGroup {
    public function new() {
        super();
        trace('MinecraftHud constructed (minimal)');
        for (i in 0...10) {
            var heart = new FlxSprite(32 + i * 32, 32);
            heart.makeGraphic(24, 24, FlxColor.RED);
            heart.cameras = [FlxG.cameras.list[1]]; // camHUD
            add(heart);
        }
    }
}
