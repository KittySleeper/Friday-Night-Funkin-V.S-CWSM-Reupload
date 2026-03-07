package;

import Conductor.BPMChangeEvent;
import flixel.FlxG;
import flixel.addons.ui.FlxUIState;
import flixel.math.FlxRect;
import flixel.util.FlxTimer;
import flixel.addons.transition.FlxTransitionableState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
import flixel.FlxSubState;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.group.FlxGroup;

class CustomFadeTransition extends MusicBeatSubstate {
public static var finishCallback:Void->Void;
public static var nextCamera:FlxCamera;
var isTransIn:Bool = false;
var squares:FlxTypedGroup<FlxSprite>;
var squareData:Array<{x:Float, y:Float, delay:Float}> = [];
static var storedSquareData:Array<{x:Float, y:Float, delay:Float}> = [];
var squareSize:Int = 64;
var totalSquares:Int = 0;

public function new(duration:Float, isTransIn:Bool) {
super();

this.isTransIn = isTransIn;

var zoom:Float = CoolUtil.boundTo(FlxG.camera.zoom, 0.05, 1);
var width:Int = Std.int(FlxG.width / zoom);
var height:Int = Std.int(FlxG.height / zoom);

squares = new FlxTypedGroup<FlxSprite>();
add(squares);

// Calculate how many squares we need to fill the screen
var cols:Int = Math.ceil(width / squareSize) + 1;
var rows:Int = Math.ceil(height / squareSize) + 1;
totalSquares = cols * rows;

if(!isTransIn) {
// Transition out: Generate random positions and delays
storedSquareData = [];
for(y in 0...rows) {
for(x in 0...cols) {
var square = new FlxSprite(x * squareSize, y * squareSize);
square.makeGraphic(squareSize, squareSize, FlxColor.BLACK);
square.scrollFactor.set();
square.scale.set(0, 0);
square.updateHitbox();
if(nextCamera != null) {
square.cameras = [nextCamera];
}
squares.add(square);

// Random delay for staggered pop-in effect
var delay:Float = FlxG.random.float(0, duration * 0.7);
squareData.push({x: square.x, y: square.y, delay: delay});
storedSquareData.push({x: square.x, y: square.y, delay: delay});

// Pop in animation
FlxTween.tween(square.scale, {x: 1, y: 1}, 0.3, {
ease: FlxEase.backOut,
startDelay: delay
});
}
}

// Trigger state switch after all squares are on screen
new FlxTimer().start(duration, function(_) {
if(finishCallback != null) {
finishCallback();
}
});
} else {
// Transition in: Use stored data to pop squares out in reverse
for(data in storedSquareData) {
var square = new FlxSprite(data.x, data.y);
square.makeGraphic(squareSize, squareSize, FlxColor.BLACK);
square.scrollFactor.set();
square.scale.set(1, 1);
square.updateHitbox();
if(nextCamera != null) {
square.cameras = [nextCamera];
}
squares.add(square);

// Pop out animation (reverse timing)
var popOutDelay:Float = (duration * 0.7) - data.delay;
FlxTween.tween(square.scale, {x: 0, y: 0}, 0.3, {
ease: FlxEase.backIn,
startDelay: popOutDelay,
onComplete: function(_) {
square.kill();
}
});
}

// Close transition after all squares are gone
new FlxTimer().start(duration, function(_) {
close();
});
}

nextCamera = null;
}

override function update(elapsed:Float) {
super.update(elapsed);
}

override function destroy() {
super.destroy();
}
}
