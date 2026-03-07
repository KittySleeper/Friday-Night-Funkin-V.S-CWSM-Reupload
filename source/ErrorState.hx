package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.text.FlxText.FlxTextBorderStyle;
import openfl.Assets;
import openfl.utils.Assets as OpenFlAssets;
import openfl.utils.AssetType;

class ErrorState extends MusicBeatState
{
	public static var lastError:String = null;

	var message:String;
	var returnTo:Dynamic;

	public function new(message:String, ?returnTo:Dynamic)
	{
		super();
		this.message = message;
		this.returnTo = (returnTo != null ? returnTo : MusicBeatState.MAINMENU_STATE);
		lastError = message;
	}

	override function create()
	{
		super.create();

		// Play error sound (prefer preload/sounds/ERROR).
		try {
			var preloadId:String = 'preload:assets/preload/sounds/ERROR.' + Paths.SOUND_EXT;
			if (OpenFlAssets.exists(preloadId, AssetType.SOUND)) {
				FlxG.sound.play(Assets.getSound(preloadId));
			} else {
				// Fallback to standard sounds path.
				FlxG.sound.play(Paths.sound('ERROR'));
			}
		} catch (_:Dynamic) {}

		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.scrollFactor.set();
		add(bg);

		var title = new FlxText(24, 20, FlxG.width - 48, 'ERROR', 40);
		title.setFormat(Paths.font('vcr.ttf'), 40, FlxColor.RED, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.borderSize = 2;
		title.scrollFactor.set();
		add(title);

		var bodyText = (message != null && message.length > 0) ? message : 'Unknown error.';
		if (bodyText.length > 4000) bodyText = bodyText.substr(0, 4000) + '\n\n(Truncated)';

		var body = new FlxText(24, 80, FlxG.width - 48, bodyText, 18);
		body.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		body.borderSize = 1;
		body.scrollFactor.set();
		add(body);

		var hint = new FlxText(24, FlxG.height - 44, FlxG.width - 48,
			'Press ENTER or ESC to go back.', 18);
		hint.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.GRAY, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hint.borderSize = 1;
		hint.scrollFactor.set();
		add(hint);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (controls.ACCEPT || controls.BACK)
		{
			MusicBeatState.switchState(returnTo);
		}
	}
}
