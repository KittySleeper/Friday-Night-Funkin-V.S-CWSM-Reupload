package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.input.keyboard.FlxKey;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.transition.FlxTransitionSprite.GraphicTransTileDiamond;
import flixel.addons.transition.FlxTransitionableState;
import flixel.addons.transition.TransitionData;
import haxe.Json;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
#if MODS_ALLOWED
import sys.FileSystem;
import sys.io.File;
#end
import options.GraphicsSettingsSubState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFrame;
import flixel.group.FlxGroup;
import flixel.input.gamepad.FlxGamepad;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.system.FlxSound;
import flixel.system.ui.FlxSoundTray;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import openfl.Assets;
import flixel.graphics.FlxGraphic;
import openfl.display.BlendMode;
import openfl.geom.Rectangle;

using StringTools;
typedef TitleData =
{
	titlex:Float,
	titley:Float,
	startx:Float,
	starty:Float,
	gfx:Float,
	gfy:Float,
	backgroundSprite:String
}
class TitleState extends MusicBeatState
{
	public static var startingThemeSound:FlxSound;
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	public static var initialized:Bool = false;

	var blackScreen:FlxSprite;
	var credGroup:FlxGroup;
	var credTextShit:Alphabet;
	var textGroup:FlxGroup;
	var ngSpr:FlxSprite;
	
	var bg:FlxSprite; // main background
	var titleTopGradient:FlxSprite;
	var titleWhiteGlow:FlxSprite;
	var titleWhiteGlowShine:FlxSprite;
	var titleTractorBeamUnderlay:FlxSprite;
	var titleTractorBeam:FlxSprite;
	var titleTractorBeamBoost:FlxSprite;
	var titleTractorParticles:FlxGroup;
	var titleTractorSpawn:Float = 0;
	var titleWhiteGlowTime:Float = 0;
	static inline var TITLE_TRACTOR_ENABLED:Bool = true;
	static inline var TITLE_TRACTOR_SPAWN_INTERVAL:Float = 0.03; // seconds per particle
	static inline var TITLE_TRACTOR_MAX_PARTICLES:Int = 240;
	static inline var TITLE_TRACTOR_BEAM_ALPHA:Float = 1.0;
	static inline var TITLE_TRACTOR_BEAM_UNDERLAY_ALPHA:Float = 0.35;
	static inline var TITLE_TRACTOR_BEAM_BOOST_ENABLED:Bool = true;
	static inline var TITLE_TRACTOR_BEAM_BOOST_ALPHA:Float = 0.55;
	static inline var TITLE_WHITEGLOW_ALPHA_BASE:Float = 0.16;
	static inline var TITLE_WHITEGLOW_ALPHA_AMP:Float = 0.10;
	static inline var TITLE_WHITEGLOW_PULSE_SPEED:Float = 2.4; // radians/sec
	static inline var TITLE_WHITEGLOWSHINE_ALPHA_BASE:Float = 0.26;
	static inline var TITLE_WHITEGLOWSHINE_ALPHA_AMP:Float = 0.12;
	static inline var TITLE_WHITEGLOWSHINE_PULSE_SPEED:Float = 1.8; // slower than base glow
	


	var curWacky:Array<String> = [];

	var wackyImage:FlxSprite;


	var mustUpdate:Bool = false;
	static inline var TITLE_CUSTOM_SPLASH_ENABLED:Bool = true;
	static inline var TITLE_CUSTOM_SPLASH_FNF_FADEIN:Float = 0.35;
	static inline var TITLE_CUSTOM_SPLASH_VS_DELAY_AFTER_FNF:Float = 0.10;
	static inline var TITLE_CUSTOM_SPLASH_VS_FADEIN:Float = 0.22;
	static inline var TITLE_CUSTOM_SPLASH_CWSM_DELAY_AFTER_VS:Float = 3.0;
	static inline var TITLE_CUSTOM_SPLASH_CWSM_SNAP_TIME:Float = 0.10;
	static inline var TITLE_CUSTOM_SPLASH_CREATOR_FADEIN:Float = 0.25;
	static inline var TITLE_CUSTOM_SPLASH_HOLD_AFTER_CWSM:Float = 4.0;
	static inline var TITLE_CUSTOM_SPLASH_FADEOUT:Float = 0.55;
	static inline var TITLE_CUSTOM_SPLASH_SECOND_FADEIN:Float = 0.25;
	static inline var TITLE_CUSTOM_SPLASH_SECOND_HOLD:Float = 3.25;
	static inline var TITLE_CUSTOM_SPLASH_SECOND_FADEOUT:Float = 0.55;
	static inline var TITLE_CUSTOM_SPLASH_POST_SECOND_HOLD:Float = 4.0;
	static inline var TITLE_CUSTOM_SPLASH_SECOND_Y_OFFSET:Float = 70;
	static inline var TITLE_CUSTOM_SPLASH_CWSM_COLOR:Int = 0xFFB000FF;
	static inline var TITLE_CUSTOM_SPLASH_CREATOR_COLOR:Int = 0xFF8C5A2E;

	var titleJSON:TitleData;

	public static var updateVersion:String = '';

	override public function create():Void
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		#if LUA_ALLOWED
		Paths.pushGlobalMods();
		#end
		// Just to load a mod on start up if ya got one. For mods that change the menu music and bg
		WeekData.loadTheFirstEnabledMod();

		FlxG.game.focusLostFramerate = 60;
			// Use Flixel's built-in volume hotkeys + sound tray.
		FlxG.keys.preventDefaultKeys = [TAB];

		PlayerSettings.init();

		curWacky = FlxG.random.getObject(getIntroTextShit());

		// DEBUG BULLSHIT

		swagShader = new ColorSwap();
		super.create();

		FlxG.save.bind('funkin', CoolUtil.getSavePath());

		ClientPrefs.loadPrefs();

		Highscore.load();

		// IGNORE THIS!!!
		titleJSON = Json.parse(Paths.getTextFromFile('images/gfDanceTitle.json'));


		if(!initialized)
		{
			if(FlxG.save.data != null && FlxG.save.data.fullscreen)
			{
				FlxG.fullscreen = FlxG.save.data.fullscreen;
				//trace('LOADED FULLSCREEN SETTING!!');
			}
			persistentUpdate = true;
			persistentDraw = true;
		}

		if (FlxG.save.data.weekCompleted != null)
		{
			StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;
		}

		FlxG.mouse.visible = false;
		#if FREEPLAY
		MusicBeatState.switchState(new FreeplayState());
		#elseif CHARTING
		MusicBeatState.switchState(new ChartingState());
		#else
		if(FlxG.save.data.flashing == null && !FlashingState.leftState) {
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new FlashingState());
		} else {
			if (initialized)
				startIntro();
			else
			{
				new FlxTimer().start(1, function(tmr:FlxTimer)
				{
					startIntro();
				});
			}
		}
		#end
	}

	var logoBl:FlxSprite;
	var gfDance:FlxSprite;
	var danceLeft:Bool = false;
	var engineNameText:FlxText;
	var pressText:FlxText;
	var enterText:FlxText;
	var enterUnderline:FlxSprite;
	static inline var TITLE_LOGO_SCALE:Float = 0.8;
	static inline var TITLE_ENGINE_TEXT_SIZE:Int = 30;
	static inline var TITLE_PROMPT_TEXT_SIZE:Int = 52;
	static inline var TITLE_ENTER_COLOR:Int = 0xFFB000FF;
	static inline var TITLE_PROMPT_GAP:Int = 8;
	static inline var TITLE_ENTER_UNDERLINE_FROM_BOTTOM:Int = 12;
	static inline var TITLE_MENU_FADEIN_TIME:Float = 0.65;
	static inline var TITLE_WITHERSTORM_TRANSITION_ENABLED:Bool = true;
	static inline var TITLE_WITHERSTORM_CHOMP_ATLAS:String = 'WS_chomp_transistion';
	static inline var TITLE_WITHERSTORM_CHOMP_LIBRARY:String = 'preload';
	static inline var TITLE_WITHERSTORM_CHOMP_FPS:Int = 24;
	static inline var TITLE_WITHERSTORM_BLACK_FADE_TIME:Float = 0.35;
	static inline var TITLE_WITHERSTORM_BLACK_HOLD:Float = 0.85;
	static inline var TITLE_WITHERSTORM_SHAKE_INTENSITY:Float = 0.02;
	static inline var TITLE_WITHERSTORM_IMPACT_LAST_FRAMES:Int = 7; // trigger on the last N frames
	static inline var TITLE_WITHERSTORM_BACKDROP_FRAME:Int = 17; // 18th frame (0-based)
	static inline var TITLE_WITHERSTORM_RUMBLE_FRAME:Int = 1; // frame 2 (0-based)
	static inline var TITLE_WITHERSTORM_R_VARIANTS:Int = 5; // r1-r5
	static inline var TITLE_WITHERSTORM_BITE_LIBRARY:String = 'preload';
	static inline var TITLE_WITHERSTORM_BITE_FOLDER:String = 'witherstorm_bite';
	static inline var TITLE_WITHERSTORM_BITE_VARIANTS:Int = 3;
	var titleWitherstormChomp:FlxSprite;
	var titleWitherstormBlack:FlxSprite;
	var titleWitherstormTractorBeamOverlay:FlxSprite;
	var titleWitherstormBackdrop:FlxSprite;
	var titleWitherstormHoldText:FlxText;
	var titleWitherstormBackdropFadeStarted:Bool = false;
	var titleWitherstormImpactDone:Bool = false;
	var titleWitherstormRumbleDone:Bool = false;
	var titleWitherstormFadeStarted:Bool = false;
	var titleWitherstormDoSwitch:Void->Void;
	var swagShader:ColorSwap = null;

	function startIntro()
	{
		if (!initialized)
		{
			if (startingThemeSound == null || !startingThemeSound.playing)
			{
				var introVol:Float = 0.35 * ClientPrefs.musicVolume;
				startingThemeSound = FlxG.sound.play(Paths.music('startingTheme'), introVol, true);
				// Ensure the intro music isn't affected by SFX volume (keep only master + music volume).
				if (startingThemeSound != null) startingThemeSound.group = null;
			}
			if(FlxG.sound.music == null) {
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
			}
		}

		// Removed BPM logic
		persistentUpdate = true;

	bg = new FlxSprite();

	if (titleJSON.backgroundSprite != null && titleJSON.backgroundSprite.length > 0 && titleJSON.backgroundSprite != "none"){
		bg.loadGraphic(Paths.image(titleJSON.backgroundSprite));
		// Scale background to fit screen if it's larger than 1080p
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
	}else{
		bg.makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
	}

	// bg.antialiasing = ClientPrefs.globalAntialiasing;
	// bg.setGraphicSize(Std.int(bg.width * 0.6));
	// bg.updateHitbox();
	add(bg);

		if (TITLE_TRACTOR_ENABLED) {
			titleWhiteGlowTime = 0;

			// Top gradient overlay (dark -> transparent)
			var gradH:Int = Std.int(FlxG.height * 0.33);
			if (gradH < 80) gradH = 80;
			var bd = new BitmapData(FlxG.width, gradH, true, 0x00000000);
			var baseRGB:Int = 0x14001F; // dark purple-ish
			for (y in 0...gradH) {
				var t:Float = (gradH <= 1) ? 1 : (y / (gradH - 1));
				var a:Int = Std.int(200 * (1 - t));
				var col:Int = (a << 24) | baseRGB;
				bd.fillRect(new Rectangle(0, y, FlxG.width, 1), col);
			}
			titleTopGradient = new FlxSprite(0, 0);
			titleTopGradient.loadGraphic(FlxGraphic.fromBitmapData(bd));
			titleTopGradient.scrollFactor.set(0, 0);
			titleTopGradient.antialiasing = false;

			// White glow (behind the tractor underlay), from assets/preload/images/whiteGlow.png
			titleWhiteGlow = new FlxSprite(0, 0);
			titleWhiteGlow.loadGraphic(Paths.image('whiteGlow', 'preload'));
			titleWhiteGlow.scrollFactor.set(0, 0);
			titleWhiteGlow.antialiasing = false;
			titleWhiteGlow.blend = BlendMode.ADD;
			// Scale to almost cover the screen.
			var gx:Float = FlxG.width / titleWhiteGlow.width;
			var gy:Float = FlxG.height / titleWhiteGlow.height;
			var gs:Float = Math.max(gx, gy) * 0.98;
			titleWhiteGlow.scale.set(gs, gs);
			titleWhiteGlow.updateHitbox();
			titleWhiteGlow.screenCenter();
			titleWhiteGlow.alpha = TITLE_WHITEGLOW_ALPHA_BASE;
			add(titleWhiteGlow);

			// Shine layer above the glow (still behind the underlay), from assets/preload/images/whiteGlowshine.png
			titleWhiteGlowShine = new FlxSprite(0, 0);
			titleWhiteGlowShine.loadGraphic(Paths.image('whiteGlowshine', 'preload'));
			titleWhiteGlowShine.scrollFactor.set(0, 0);
			titleWhiteGlowShine.antialiasing = false;
			titleWhiteGlowShine.blend = BlendMode.ADD;
			var gsx2:Float = FlxG.width / titleWhiteGlowShine.width;
			var gsy2:Float = FlxG.height / titleWhiteGlowShine.height;
			var gs2:Float = Math.max(gsx2, gsy2) * 1.02; // a touch larger than the base glow
			titleWhiteGlowShine.scale.set(gs2, gs2);
			titleWhiteGlowShine.updateHitbox();
			titleWhiteGlowShine.screenCenter();
			titleWhiteGlowShine.alpha = TITLE_WHITEGLOWSHINE_ALPHA_BASE;
			add(titleWhiteGlowShine);

			// Tractor beam background (full-screen)
			// Underlay helps the beam read even if the PNG has transparency / low contrast.
			titleTractorBeamUnderlay = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xFF2A0040);
			titleTractorBeamUnderlay.scrollFactor.set(0, 0);
			titleTractorBeamUnderlay.alpha = TITLE_TRACTOR_BEAM_UNDERLAY_ALPHA;
			add(titleTractorBeamUnderlay);

			titleTractorParticles = new FlxGroup();
			add(titleTractorParticles);

			// Draw the gradient above the beam + particles
			add(titleTopGradient);
		}
    
		logoBl = new FlxSprite(titleJSON.titlex, titleJSON.titley + FlxG.height); //
		logoBl.frames = Paths.getSparrowAtlas('logoBumpin');

		logoBl.antialiasing = ClientPrefs.globalAntialiasing;
		   logoBl.animation.addByPrefix('bump', 'logo bumpin', 24, false);
		   logoBl.animation.play('bump');
		   logoBl.animation.finishCallback = function(name:String) {
			if (name == 'bump') logoBl.animation.play('bump');
		};
		// No looping, will be handled in beatHit
		logoBl.scale.set(TITLE_LOGO_SCALE, TITLE_LOGO_SCALE);
		logoBl.updateHitbox();
		// Center the logo (no slide-in motion)
		logoBl.x = Math.round((FlxG.width - logoBl.width) * 0.5);
		logoBl.y = Math.round((FlxG.height - logoBl.height) * 0.5);
		// logoBl.color = FlxColor.BLACK;

		swagShader = new ColorSwap();
		gfDance = new FlxSprite(titleJSON.gfx, titleJSON.gfy);

		   gfDance.frames = Paths.getSparrowAtlas('gfDanceTitle');
		   gfDance.animation.addByIndices('danceLeft', 'gfDance', [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], "", 24, false);
		   gfDance.animation.addByIndices('danceRight', 'gfDance', [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], "", 24, false);
		gfDance.antialiasing = ClientPrefs.globalAntialiasing;

		add(gfDance);
		gfDance.shader = swagShader.shader;
		add(logoBl);
		logoBl.shader = swagShader.shader;

		// Replace the "Press Enter" sprite with clean engine text.
		engineNameText = new FlxText(0, titleJSON.starty - 30, 0, 'Vs CWSM ' + MainMenuState.joltEngineVersion, TITLE_ENGINE_TEXT_SIZE);
		engineNameText.setFormat(Paths.font('vcr.ttf'), TITLE_ENGINE_TEXT_SIZE, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		engineNameText.scrollFactor.set(0, 0);
		engineNameText.screenCenter(X);
		add(engineNameText);

		pressText = new FlxText(0, titleJSON.starty, 0, 'Press', TITLE_PROMPT_TEXT_SIZE);
		pressText.setFormat(Paths.font('vcr.ttf'), TITLE_PROMPT_TEXT_SIZE, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		pressText.scrollFactor.set(0, 0);
		add(pressText);

		enterText = new FlxText(0, titleJSON.starty, 0, 'ENTER', TITLE_PROMPT_TEXT_SIZE);
		enterText.setFormat(Paths.font('vcr.ttf'), TITLE_PROMPT_TEXT_SIZE, TITLE_ENTER_COLOR, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		enterText.scrollFactor.set(0, 0);
		add(enterText);

		// Center the two-word prompt as a unit.
		var totalW:Float = pressText.width + TITLE_PROMPT_GAP + enterText.width;
		var startX:Float = Math.round((FlxG.width - totalW) * 0.5);
		pressText.x = startX;
		enterText.x = Math.round(startX + pressText.width + TITLE_PROMPT_GAP);
		pressText.y = Math.round(pressText.y);
		enterText.y = pressText.y;

		enterUnderline = new FlxSprite(enterText.x, Math.round(enterText.y + enterText.height - TITLE_ENTER_UNDERLINE_FROM_BOTTOM)).makeGraphic(Std.int(enterText.width), 2, FlxColor.WHITE);
		enterUnderline.scrollFactor.set(0, 0);
		enterUnderline.color = TITLE_ENTER_COLOR;
		add(enterUnderline);

		var logo:FlxSprite = new FlxSprite().loadGraphic(Paths.image('logo'));
		logo.screenCenter();
		logo.antialiasing = ClientPrefs.globalAntialiasing;
		// add(logo);

		// FlxTween.tween(logoBl, {y: logoBl.y + 50}, 0.6, {ease: FlxEase.quadInOut, type: PINGPONG});
		// FlxTween.tween(logo, {y: logoBl.y + 50}, 0.6, {ease: FlxEase.quadInOut, type: PINGPONG, startDelay: 0.1});

		credGroup = new FlxGroup();
		add(credGroup);
		textGroup = new FlxGroup();

		blackScreen = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		credGroup.add(blackScreen);

		credTextShit = new Alphabet(0, 0, "", true);
		credTextShit.screenCenter();

		// credTextShit.alignment = CENTER;

		credTextShit.visible = false;

		ngSpr = new FlxSprite(0, FlxG.height * 0.52).loadGraphic(Paths.image('newgrounds_logo'));
		add(ngSpr);
		ngSpr.visible = false;
		ngSpr.setGraphicSize(Std.int(ngSpr.width * 0.8));
		ngSpr.updateHitbox();
		ngSpr.screenCenter(X);
		ngSpr.antialiasing = ClientPrefs.globalAntialiasing;

		FlxTween.tween(credTextShit, {y: credTextShit.y + 20}, 2.9, {ease: FlxEase.quadInOut, type: PINGPONG});

		// Replace the intro credits sequence with a short custom splash (requested).
		initialized = true;
		playCustomTitleSplashThenSkip();

		// credGroup.add(credTextShit);
	}

	function playCustomTitleSplashThenSkip():Void
	{
		if (skippedIntro) return;
		if (!TITLE_CUSTOM_SPLASH_ENABLED) {
			skipIntro();
			return;
		}
		if (credGroup == null) {
			skipIntro();
			return;
		}

		inline function playSplashSound(key:String, vol:Float = 0.85):Void {
			if (Paths.fileExists('sounds/' + key + '.' + Paths.SOUND_EXT, SOUND, false, 'preload')) {
				FlxG.sound.play(Paths.sound(key, 'preload'), vol);
			}
		}

		var gap:Float = 18;
		var y:Float = Math.round(FlxG.height * 0.42);

		var fnfTxt:FlxText = new FlxText(0, 0, 0, 'FNF', 64);
		fnfTxt.setFormat(Paths.font('vcr.ttf'), 64, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		fnfTxt.scrollFactor.set(0, 0);
		fnfTxt.alpha = 0;
		fnfTxt.origin.set(fnfTxt.width * 0.5, fnfTxt.height * 0.5);
		credGroup.add(fnfTxt);

		var vsTxt:FlxText = new FlxText(0, 0, 0, 'vs', 48);
		vsTxt.setFormat(Paths.font('vcr.ttf'), 48, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		vsTxt.scrollFactor.set(0, 0);
		vsTxt.alpha = 0;
		vsTxt.origin.set(vsTxt.width * 0.5, vsTxt.height * 0.5);
		credGroup.add(vsTxt);

		var cwsmTxt:FlxText = new FlxText(0, 0, 0, 'CWSM', 48);
		cwsmTxt.setFormat(Paths.font('vcr.ttf'), 48, TITLE_CUSTOM_SPLASH_CWSM_COLOR, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		cwsmTxt.scrollFactor.set(0, 0);
		cwsmTxt.alpha = 0;
		cwsmTxt.scale.set(1, 1);
		cwsmTxt.origin.set(cwsmTxt.width * 0.5, cwsmTxt.height * 0.5);
		credGroup.add(cwsmTxt);

		// Center the combined line
		var totalW:Float = fnfTxt.width + gap + vsTxt.width + gap + cwsmTxt.width;
		var startX:Float = Math.round((FlxG.width - totalW) * 0.5);
		var fnfCenterX:Float = startX + (fnfTxt.width * 0.5);
		var vsCenterX:Float = startX + fnfTxt.width + gap + (vsTxt.width * 0.5);
		var cwsmCenterX:Float = startX + fnfTxt.width + gap + vsTxt.width + gap + (cwsmTxt.width * 0.5);
		var centerY:Float = y;
		fnfTxt.x = Math.round(fnfCenterX - fnfTxt.origin.x);
		fnfTxt.y = Math.round(centerY - fnfTxt.origin.y);
		vsTxt.x = Math.round(vsCenterX - vsTxt.origin.x);
		vsTxt.y = Math.round(centerY - vsTxt.origin.y + 4);
		cwsmTxt.x = Math.round(cwsmCenterX - cwsmTxt.origin.x);
		cwsmTxt.y = Math.round(centerY - cwsmTxt.origin.y + 4);

		// Creator text
		var createdByTxt:FlxText = new FlxText(0, 18, FlxG.width, 'Created by:', 22);
		createdByTxt.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		createdByTxt.scrollFactor.set(0, 0);
		createdByTxt.alpha = 0;
		credGroup.add(createdByTxt);

		var autumnTxt:FlxText = new FlxText(0, 0, FlxG.width, 'Autumn', 34);
		autumnTxt.setFormat(Paths.font('vcr.ttf'), 34, TITLE_CUSTOM_SPLASH_CREATOR_COLOR, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		autumnTxt.scrollFactor.set(0, 0);
		autumnTxt.alpha = 0;
		autumnTxt.y = Math.round(52);
		credGroup.add(autumnTxt);

		var userTxt:FlxText = new FlxText(0, 0, FlxG.width, '(autumniscoldlol)', 11);
		userTxt.setFormat(Paths.font('vcr.ttf'), 11, TITLE_CUSTOM_SPLASH_CREATOR_COLOR, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		userTxt.scrollFactor.set(0, 0);
		userTxt.alpha = 0;
		userTxt.y = Math.round(autumnTxt.y + autumnTxt.height - 10);
		credGroup.add(userTxt);

		// Second credits sequence: Crackers Wither Storm Mod creator + logo
		var crackersHeaderTxt:FlxText = new FlxText(0, 0, FlxG.width, 'creator of Crackers wither storm mod:', 22);
		crackersHeaderTxt.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		crackersHeaderTxt.scrollFactor.set(0, 0);
		crackersHeaderTxt.alpha = 0;
		credGroup.add(crackersHeaderTxt);

		var crackersNameTxt:FlxText = new FlxText(0, 0, FlxG.width, 'nonamecrackers2', 34);
		crackersNameTxt.setFormat(Paths.font('vcr.ttf'), 34, TITLE_CUSTOM_SPLASH_CWSM_COLOR, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		crackersNameTxt.scrollFactor.set(0, 0);
		crackersNameTxt.alpha = 0;
		credGroup.add(crackersNameTxt);

		var cwsmLogoSpr:FlxSprite = null;
		var cwsmLogoKey:String = null;
		var cwsmLogoGraphic:FlxGraphic = null;
		for (k in ['CWSM logo', 'cwsm logo']) {
			var g = Paths.image(k, 'preload');
			if (g != null) {
				cwsmLogoKey = k;
				cwsmLogoGraphic = g;
				break;
			}
		}
		if (cwsmLogoKey != null) {
			cwsmLogoSpr = new FlxSprite();
			cwsmLogoSpr.loadGraphic(cwsmLogoGraphic);
			cwsmLogoSpr.scrollFactor.set(0, 0);
			cwsmLogoSpr.alpha = 0;
			cwsmLogoSpr.antialiasing = ClientPrefs.globalAntialiasing;
			// Keep it reasonable on screen
			var maxW:Float = FlxG.width * 0.55;
			if (cwsmLogoSpr.width > maxW) {
				var s:Float = maxW / cwsmLogoSpr.width;
				cwsmLogoSpr.scale.set(s, s);
				cwsmLogoSpr.updateHitbox();
			}
			credGroup.add(cwsmLogoSpr);
		}

		// Layout second credits in the center (header -> name -> logo)
		var secondGap1:Int = 10;
		var secondGap2:Int = 16;
		var logoH:Float = (cwsmLogoSpr != null) ? cwsmLogoSpr.height : 0;
		var totalH:Float = crackersHeaderTxt.height + secondGap1 + crackersNameTxt.height;
		if (cwsmLogoSpr != null) totalH += secondGap2 + logoH;
		var startY2:Float = Math.round((FlxG.height - totalH) * 0.5 + TITLE_CUSTOM_SPLASH_SECOND_Y_OFFSET);
		crackersHeaderTxt.y = startY2;
		crackersNameTxt.y = Math.round(crackersHeaderTxt.y + crackersHeaderTxt.height + secondGap1);
		if (cwsmLogoSpr != null) {
			cwsmLogoSpr.x = Math.round((FlxG.width - cwsmLogoSpr.width) * 0.5);
			cwsmLogoSpr.y = Math.round(crackersNameTxt.y + crackersNameTxt.height + secondGap2);
		}

		// FNF fades in first + sound
		if (Paths.fileExists('sounds/bf yay.' + Paths.SOUND_EXT, SOUND, false, 'preload')) {
			playSplashSound('bf yay', 0.90);
		} else if (Paths.fileExists('sounds/hey.' + Paths.SOUND_EXT, SOUND, false, 'preload')) {
			playSplashSound('hey', 0.90);
		} else {
			// Fallback if neither sound is present
			playSplashSound('player noises/pop', 0.90);
		}
		FlxTween.tween(fnfTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_FNF_FADEIN, {ease: FlxEase.quadOut});

		// 'vs' fades in after FNF
		new FlxTimer().start(TITLE_CUSTOM_SPLASH_FNF_FADEIN + TITLE_CUSTOM_SPLASH_VS_DELAY_AFTER_FNF, function(_)
		{
			if (skippedIntro) return;
			FlxTween.tween(vsTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_VS_FADEIN, {ease: FlxEase.quadOut});

			// CWSM pops in instantly 3 seconds later + r1 sound
			new FlxTimer().start(TITLE_CUSTOM_SPLASH_CWSM_DELAY_AFTER_VS, function(__)
			{
				if (skippedIntro) return;
				cwsmTxt.alpha = 1;
				cwsmTxt.scale.set(1.65, 1.65);
				FlxTween.tween(cwsmTxt.scale, {x: 1, y: 1}, TITLE_CUSTOM_SPLASH_CWSM_SNAP_TIME, {ease: FlxEase.quadOut});
				// Prefer a root r1 if it exists, otherwise use witherstorm_bite/r1
				if (Paths.fileExists('sounds/r1.' + Paths.SOUND_EXT, SOUND, false, 'preload')) {
					playSplashSound('r1', 0.85);
				} else {
					playSplashSound('witherstorm_bite/r1', 0.85);
				}

				FlxTween.tween(createdByTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_CREATOR_FADEIN, {ease: FlxEase.quadOut});
				FlxTween.tween(autumnTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_CREATOR_FADEIN, {ease: FlxEase.quadOut});
				FlxTween.tween(userTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_CREATOR_FADEIN, {ease: FlxEase.quadOut});

				// Hold longer, then fade everything out and continue
				new FlxTimer().start(TITLE_CUSTOM_SPLASH_HOLD_AFTER_CWSM, function(___)
				{
					if (skippedIntro) return;
					for (t in [fnfTxt, vsTxt, cwsmTxt, createdByTxt, autumnTxt, userTxt]) {
						FlxTween.tween(t, {alpha: 0}, TITLE_CUSTOM_SPLASH_FADEOUT, {ease: FlxEase.quadIn});
					}
					new FlxTimer().start(TITLE_CUSTOM_SPLASH_FADEOUT, function(____)
					{
						if (skippedIntro) return;

						// Show second credits sequence
						FlxTween.tween(crackersHeaderTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_SECOND_FADEIN, {ease: FlxEase.quadOut});
						FlxTween.tween(crackersNameTxt, {alpha: 1}, TITLE_CUSTOM_SPLASH_SECOND_FADEIN, {ease: FlxEase.quadOut});
						if (cwsmLogoSpr != null) {
							FlxTween.tween(cwsmLogoSpr, {alpha: 1}, TITLE_CUSTOM_SPLASH_SECOND_FADEIN, {ease: FlxEase.quadOut});
						}

						new FlxTimer().start(TITLE_CUSTOM_SPLASH_SECOND_FADEIN, function(_____)
						{
							if (skippedIntro) return;
							new FlxTimer().start(TITLE_CUSTOM_SPLASH_SECOND_HOLD, function(______)
							{
								if (skippedIntro) return;
								FlxTween.tween(crackersHeaderTxt, {alpha: 0}, TITLE_CUSTOM_SPLASH_SECOND_FADEOUT, {ease: FlxEase.quadIn});
								FlxTween.tween(crackersNameTxt, {alpha: 0}, TITLE_CUSTOM_SPLASH_SECOND_FADEOUT, {ease: FlxEase.quadIn});
								if (cwsmLogoSpr != null) {
									FlxTween.tween(cwsmLogoSpr, {alpha: 0}, TITLE_CUSTOM_SPLASH_SECOND_FADEOUT, {ease: FlxEase.quadIn});
								}
								new FlxTimer().start(TITLE_CUSTOM_SPLASH_SECOND_FADEOUT, function(_______)
								{
									if (skippedIntro) return;
									new FlxTimer().start(TITLE_CUSTOM_SPLASH_POST_SECOND_HOLD, function(________)
									{
										if (!skippedIntro) skipIntro();
									});
								});
							});
						});
					});
				});
			});
		});
	}

	function getIntroTextShit():Array<Array<String>>
	{
		#if (desktop && MODS_ALLOWED)
		var path = "mods/" + Paths.currentModDirectory + "/data/introText.txt";
		//trace(path, FileSystem.exists(path));
		if (Paths.currentModDirectory == null || Paths.currentModDirectory == '' || !FileSystem.exists(path)) {
			path = "mods/data/introText.txt";
		}
		//trace(path, FileSystem.exists(path));
		if (!FileSystem.exists(path)) {
			path = "assets/data/introText.txt";
		}
		//trace(path, FileSystem.exists(path));
		var fullText:String = File.getContent(path);
		#else
		var fullText:String = Assets.getText(Paths.txt('introText'));
		#end

		var firstArray:Array<String> = fullText.split('\n');
		var swagGoodArray:Array<Array<String>> = [];

		for (i in firstArray)
		{
			swagGoodArray.push(i.split('--'));
		}

		return swagGoodArray;
	}

	var transitioning:Bool = false;

	override function update(elapsed:Float)
	{
		   // Removed BPM/Conductor logic
		// FlxG.watch.addQuick('amp', FlxG.sound.music.amplitude);
		


		var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;

		#if mobile
		for (touch in FlxG.touches.list)
		{
			if (touch.justPressed)
			{
				pressedEnter = true;
			}
		}
		#end

		var gamepad:FlxGamepad = FlxG.gamepads.lastActive;

		if (gamepad != null)
		{
			if (gamepad.justPressed.START)
				pressedEnter = true;
		}
		
		// Title prompt
		if (initialized && !transitioning && skippedIntro)
		{
			if(pressedEnter)
			{
				if (pressText != null) pressText.color = FlxColor.WHITE;
				if (enterText != null) enterText.color = FlxColor.WHITE;
				if (enterUnderline != null) enterUnderline.color = FlxColor.WHITE;
				if (engineNameText != null) engineNameText.color = FlxColor.WHITE;

				startWitherstormMainMenuTransition();
				// FlxG.sound.play(Paths.music('titleShoot'), 0.7);
			}
		}

		if (initialized && pressedEnter && !skippedIntro)
		{
			skipIntro();
		}

		if(swagShader != null)
		{
			if(controls.UI_LEFT) swagShader.hue -= elapsed * 0.1;
			if(controls.UI_RIGHT) swagShader.hue += elapsed * 0.1;
		}

		updateTitleTractor(elapsed);
		updateWitherstormTransition(elapsed);

		super.update(elapsed);
	}

	function updateWitherstormTransition(elapsed:Float):Void
	{
		if (!transitioning) return;
		if (titleWitherstormChomp == null) return;
		if (titleWitherstormChomp.animation == null) return;
		var anim = titleWitherstormChomp.animation.curAnim;
		if (anim == null) return;

		// Backdrop fades in at the specified animation frame.
		if (titleWitherstormBackdrop != null) {
			if (anim.curFrame < TITLE_WITHERSTORM_BACKDROP_FRAME) {
				titleWitherstormBackdrop.alpha = 0;
			} else if (!titleWitherstormBackdropFadeStarted) {
				titleWitherstormBackdropFadeStarted = true;
				FlxTween.cancelTweensOf(titleWitherstormBackdrop);
				titleWitherstormBackdrop.alpha = 0;
				FlxTween.tween(titleWitherstormBackdrop, {alpha: 1}, 0.12, {ease: FlxEase.quadOut});
			}
		}

		// Frame 2: play a random "r" sound (r1-r5)
		if (!titleWitherstormRumbleDone && anim.curFrame >= TITLE_WITHERSTORM_RUMBLE_FRAME)
		{
			titleWitherstormRumbleDone = true;
			playRandomWitherstormRSound();
		}

		var totalFrames:Int = anim.numFrames;
		if (totalFrames <= 0 && anim.frames != null) totalFrames = anim.frames.length;
		if (totalFrames > 0)
		{
			var remaining:Int = (totalFrames - 1) - anim.curFrame;
			if (!titleWitherstormImpactDone && remaining < TITLE_WITHERSTORM_IMPACT_LAST_FRAMES)
			{
				triggerWitherstormImpactAndFade();
			}
		}
		else
		{
			// Fallback if we can't know total frames
			if (!titleWitherstormImpactDone && anim.curFrame >= 0)
			{
				triggerWitherstormImpactAndFade();
			}
		}
	}

	function startWitherstormMainMenuTransition():Void
	{
		if (transitioning) return;
		transitioning = true;
		titleWitherstormBackdropFadeStarted = false;

		// No Enter flash (requested).
		// Confirm sound stays on Enter; the bite+shake happen AFTER the chomp animation ends.
		Paths.menuSfx('scrollMenu', 0.7);

		var hasChompAtlas:Bool = TITLE_WITHERSTORM_TRANSITION_ENABLED
			&& Paths.fileExists('images/' + TITLE_WITHERSTORM_CHOMP_ATLAS + '.png', IMAGE, false, TITLE_WITHERSTORM_CHOMP_LIBRARY)
			&& Paths.fileExists('images/' + TITLE_WITHERSTORM_CHOMP_ATLAS + '.xml', TEXT, false, TITLE_WITHERSTORM_CHOMP_LIBRARY);

		// Fallback (no Witherstorm asset yet): original flash -> delay -> switch.
		if (!hasChompAtlas)
		{
			new FlxTimer().start(1, function(tmr:FlxTimer)
			{
				if (mustUpdate) {
					MusicBeatState.switchState(new OutdatedState());
				} else {
					MusicBeatState.switchState(MusicBeatState.MAINMENU_STATE);
				}
				closedState = true;
			});
			return;
		}

		// Black backdrop (hidden until frame 18), drawn behind the chomp.
		titleWitherstormBackdrop = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		titleWitherstormBackdrop.scrollFactor.set(0, 0);
		titleWitherstormBackdrop.alpha = 0;
		add(titleWitherstormBackdrop);

		// Witherstorm animation (drawn in front of the backdrop, behind the black fade)
		titleWitherstormChomp = new FlxSprite(0, 0);
		titleWitherstormChomp.frames = Paths.getSparrowAtlas(TITLE_WITHERSTORM_CHOMP_ATLAS, TITLE_WITHERSTORM_CHOMP_LIBRARY);
		titleWitherstormChomp.antialiasing = ClientPrefs.globalAntialiasing;
		titleWitherstormChomp.scrollFactor.set(0, 0);

		// Fit-to-screen without stretching.
		var sx:Float = FlxG.width / titleWitherstormChomp.width;
		var sy:Float = FlxG.height / titleWitherstormChomp.height;
		var s:Float = Math.max(sx, sy);
		titleWitherstormChomp.scale.set(s, s);
		titleWitherstormChomp.updateHitbox();
		titleWitherstormChomp.screenCenter();
		add(titleWitherstormChomp);

		// Tractor beam overlay (only shown during the last N frames)
		titleWitherstormTractorBeamOverlay = new FlxSprite(0, 0);
		titleWitherstormTractorBeamOverlay.loadGraphic(Paths.image('tractorBeam', 'preload'));
		titleWitherstormTractorBeamOverlay.antialiasing = false;
		titleWitherstormTractorBeamOverlay.scrollFactor.set(0, 0);
		titleWitherstormTractorBeamOverlay.alpha = 0;
		// Fit-to-screen without stretching.
		var tbSx:Float = FlxG.width / titleWitherstormTractorBeamOverlay.width;
		var tbSy:Float = FlxG.height / titleWitherstormTractorBeamOverlay.height;
		var tbS:Float = Math.max(tbSx, tbSy);
		titleWitherstormTractorBeamOverlay.scale.set(tbS, tbS);
		titleWitherstormTractorBeamOverlay.updateHitbox();
		titleWitherstormTractorBeamOverlay.screenCenter();
		add(titleWitherstormTractorBeamOverlay);

		// Fade-to-black overlay (drawn AFTER the chomp so it covers it).
		titleWitherstormBlack = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		titleWitherstormBlack.scrollFactor.set(0, 0);
		titleWitherstormBlack.alpha = 0;
		add(titleWitherstormBlack);

		var prefix:String = null;
		var prefixes:Array<String> = ['idle', 'IDLE', 'Idle', 'chomp', 'CHOMP', 'Chomp', 'witherstorm chomp', 'Witherstorm Chomp', 'WITHERSTORM CHOMP'];
		var found:Array<FlxFrame> = [];
		@:privateAccess {
			for (p in prefixes) {
				found.resize(0);
				titleWitherstormChomp.animation.findByPrefix(found, p);
				if (found.length > 0) {
					prefix = p;
					break;
				}
			}
		}

		var doSwitch:Void->Void = function()
		{
			// Switch states while the black overlay is still visible (prevents any 1-frame flash).
			if (mustUpdate) {
				MusicBeatState.switchState(new OutdatedState());
			} else {
				MusicBeatState.switchState(MusicBeatState.MAINMENU_STATE);
			}
			closedState = true;
		};
		titleWitherstormDoSwitch = doSwitch;

		if (prefix != null) {
			titleWitherstormChomp.animation.addByPrefix('chomp', prefix, TITLE_WITHERSTORM_CHOMP_FPS, false);
			titleWitherstormChomp.animation.play('chomp', true);
				titleWitherstormChomp.animation.finishCallback = function(animName:String)
			{
				if (animName != 'chomp') return;
				// Safety: if the animation finished before the impact frame, still trigger.
				triggerWitherstormImpactAndFade();
			};
		}
		else {
			// Atlas exists but no recognizable animation prefix; do the impact/fade immediately.
			triggerWitherstormImpactAndFade();
		}
	}

	function triggerWitherstormImpactAndFade():Void
	{
		// Show the tractor beam overlay only at the end of the animation.
		if (titleWitherstormTractorBeamOverlay != null && titleWitherstormTractorBeamOverlay.alpha <= 0) {
			titleWitherstormTractorBeamOverlay.alpha = 0.30;
		}

		if (!titleWitherstormImpactDone) {
			titleWitherstormImpactDone = true;
			playWitherstormBiteImpact();
		}
		if (!titleWitherstormFadeStarted && titleWitherstormBlack != null)
		{
			titleWitherstormFadeStarted = true;
			// Optional intermission text while the screen goes black.
			if (titleWitherstormHoldText == null) {
				titleWitherstormHoldText = new FlxText(0, 0, FlxG.width, 'Loading...', 24);
				titleWitherstormHoldText.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				titleWitherstormHoldText.scrollFactor.set(0, 0);
				titleWitherstormHoldText.alpha = 0;
				titleWitherstormHoldText.y = Std.int(Math.round(FlxG.height * 0.62));
				add(titleWitherstormHoldText);
			}
			FlxTween.tween(titleWitherstormHoldText, {alpha: 1}, 0.18, {ease: FlxEase.quadOut});

			if (titleWitherstormTractorBeamOverlay != null) {
				FlxTween.tween(titleWitherstormTractorBeamOverlay, {alpha: 0}, TITLE_WITHERSTORM_BLACK_FADE_TIME);
			}
			FlxTween.tween(titleWitherstormBlack, {alpha: 1}, TITLE_WITHERSTORM_BLACK_FADE_TIME, {onComplete: function(_) {
				new FlxTimer().start(TITLE_WITHERSTORM_BLACK_HOLD, function(tmr:FlxTimer) {
					if (titleWitherstormDoSwitch != null) titleWitherstormDoSwitch();
				});
			}});
		}
	}

	function playWitherstormBiteImpact():Void
	{
		// Shake fades out automatically over its duration (match the blackout fade time)
		FlxG.camera.shake(TITLE_WITHERSTORM_SHAKE_INTENSITY, TITLE_WITHERSTORM_BLACK_FADE_TIME);

		// Flash the tractor beam overlay right as the bite hits.
		if (titleWitherstormTractorBeamOverlay != null)
		{
			FlxTween.cancelTweensOf(titleWitherstormTractorBeamOverlay);
			titleWitherstormTractorBeamOverlay.alpha = 0.45;
			FlxTween.tween(titleWitherstormTractorBeamOverlay, {alpha: 0.30}, 0.10, {ease: FlxEase.quadOut});
		}

		var existing:Array<String> = [];
		for (i in 1...TITLE_WITHERSTORM_BITE_VARIANTS + 1)
		{
			var key:String = TITLE_WITHERSTORM_BITE_FOLDER + '/' + i;
			if (Paths.fileExists('sounds/' + key + '.' + Paths.SOUND_EXT, SOUND, false, TITLE_WITHERSTORM_BITE_LIBRARY)) {
				existing.push(key);
			}
		}
		if (existing.length > 0) {
			var pick:String = existing[FlxG.random.int(0, existing.length - 1)];
			FlxG.sound.play(Paths.sound(pick, TITLE_WITHERSTORM_BITE_LIBRARY), 0.85);
		}
	}

	function playRandomWitherstormRSound():Void
	{
		var existing:Array<String> = [];
		for (i in 1...TITLE_WITHERSTORM_R_VARIANTS + 1)
		{
			var key:String = TITLE_WITHERSTORM_BITE_FOLDER + '/r' + i;
			if (Paths.fileExists('sounds/' + key + '.' + Paths.SOUND_EXT, SOUND, false, TITLE_WITHERSTORM_BITE_LIBRARY)) {
				existing.push(key);
			}
		}
		if (existing.length <= 0) return;
		var pick:String = existing[FlxG.random.int(0, existing.length - 1)];
		FlxG.sound.play(Paths.sound(pick, TITLE_WITHERSTORM_BITE_LIBRARY), 0.85);
	}

	function updateTitleTractor(elapsed:Float):Void
	{
		if (!TITLE_TRACTOR_ENABLED || titleTractorParticles == null) return;

		// Pulse the white glow (subtle, not blinding)
		if (titleWhiteGlow != null) {
			titleWhiteGlowTime += elapsed;
			var a:Float = TITLE_WHITEGLOW_ALPHA_BASE + TITLE_WHITEGLOW_ALPHA_AMP * (0.5 + 0.5 * Math.sin(titleWhiteGlowTime * TITLE_WHITEGLOW_PULSE_SPEED));
			titleWhiteGlow.alpha = FlxMath.bound(a, 0, 1);
		}
		if (titleWhiteGlowShine != null) {
			var a2:Float = TITLE_WHITEGLOWSHINE_ALPHA_BASE + TITLE_WHITEGLOWSHINE_ALPHA_AMP * (0.5 + 0.5 * Math.sin(titleWhiteGlowTime * TITLE_WHITEGLOWSHINE_PULSE_SPEED));
			titleWhiteGlowShine.alpha = FlxMath.bound(a2, 0, 1);
		}

		// Spawn particles upward through the beam.
		titleTractorSpawn += elapsed;
		while (titleTractorSpawn >= TITLE_TRACTOR_SPAWN_INTERVAL) {
			titleTractorSpawn -= TITLE_TRACTOR_SPAWN_INTERVAL;
			spawnTitleTractorParticle();
		}

		// Update + cleanup
		for (member in titleTractorParticles.members)
		{
			var p:FlxSprite = cast member;
			if (p == null) continue;
			p.alpha -= elapsed * 0.12;
			if (p.alpha <= 0 || p.y + p.height < -30)
			{
				titleTractorParticles.remove(p, true);
				p.destroy();
			}
		}

		while (titleTractorParticles.length > TITLE_TRACTOR_MAX_PARTICLES)
		{
			var p:FlxSprite = cast titleTractorParticles.members[0];
			titleTractorParticles.remove(p, true);
			if (p != null) p.destroy();
		}
	}

	function spawnTitleTractorParticle():Void
	{
		if (titleTractorParticles == null) return;

		var size:Int = FlxG.random.int(2, 8);
		var baseR:Int = FlxG.random.int(80, 140);
		var baseG:Int = FlxG.random.int(0, 60);
		var baseB:Int = FlxG.random.int(200, 255);
		var col:Int = FlxColor.fromRGB(baseR, baseG, baseB);

		var p = new FlxSprite();
		p.makeGraphic(size, size, col);
		p.antialiasing = false;
		p.scrollFactor.set(0, 0);
		p.blend = BlendMode.ADD;
		p.alpha = FlxG.random.float(0.18, 0.55);
		p.angle = FlxG.random.float(0, 360);
		p.angularVelocity = FlxG.random.float(-160, 160);

		p.x = FlxG.random.float(0, Math.max(1, FlxG.width - size));
		p.y = FlxG.height + FlxG.random.float(0, 30);
		p.velocity.y = -FlxG.random.float(220, 520);
		p.velocity.x = FlxG.random.float(-30, 30);

		titleTractorParticles.add(p);
	}

	function createCoolText(textArray:Array<String>, ?offset:Float = 0)
	{
		for (i in 0...textArray.length)
		{
			var money:Alphabet = new Alphabet(0, 0, textArray[i], true);
			money.screenCenter(X);
			money.y += (i * 60) + 200 + offset;
			if(credGroup != null && textGroup != null) {
				credGroup.add(money);
				textGroup.add(money);
			}
		}
	}

	function addMoreText(text:String, ?offset:Float = 0)
	{
		if(textGroup != null && credGroup != null) {
			var coolText:Alphabet = new Alphabet(0, 0, text, true);
			coolText.screenCenter(X);
			coolText.y += (textGroup.length * 60) + 200 + offset;
			credGroup.add(coolText);
			textGroup.add(coolText);
		}
	}

	function deleteCoolText()
	{
		while (textGroup.members.length > 0)
		{
			credGroup.remove(textGroup.members[0], true);
			textGroup.remove(textGroup.members[0], true);
		}
	}

	private var sickBeats:Int = 0; //Basically curBeat but won't be skipped if you hold the tab or resize the screen
	public static var closedState:Bool = false;
	override function beatHit()
	{
		super.beatHit();

		   if(logoBl != null) {
				logoBl.animation.play('bump', true);
		   }

		if(gfDance != null) {
			danceLeft = !danceLeft;
			if (danceLeft)
				gfDance.animation.play('danceRight');
			else
				gfDance.animation.play('danceLeft');
		}

		if(!closedState) {
			sickBeats++;
			switch (sickBeats)
			{
				case 1:
					if (startingThemeSound != null)
					{
						startingThemeSound.stop();
						startingThemeSound.destroy();
						startingThemeSound = null;
					}
					FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
						var targetVol:Float = ClientPrefs.musicVolume;
					if (targetVol < 0) targetVol = 0;
					if (targetVol > 1) targetVol = 1;
					FlxG.sound.music.fadeIn(4, 0, targetVol);
				case 2:
					#if PSYCH_WATERMARKS
					createCoolText(['Psych Engine by'], 15);
					#else
					createCoolText(['ninjamuffin99', 'phantomArcade', 'kawaisprite', 'evilsk8er']);
					#end
				case 4:
					#if PSYCH_WATERMARKS
					addMoreText('Shadow Mario', 15);
					addMoreText('RiverOaken', 15);
					#else
					addMoreText('present');
					#end
				case 5:
					deleteCoolText();
				case 6:
					createCoolText(['Not associated', 'with'], -40);
				case 8:
					addMoreText('newgrounds', -40);
					ngSpr.visible = true;
				case 9:
					deleteCoolText();
					ngSpr.visible = false;
				case 10:
					createCoolText([curWacky[0]]);
				case 12:
					addMoreText(curWacky[1]);
				case 13:
					deleteCoolText();
				case 14:
					addMoreText('Friday');
				case 15:
					addMoreText('Night');
				case 16:
					addMoreText('Funkin');
				case 17:
					skipIntro();
			}
		}
	}

	var skippedIntro:Bool = false;
	var increaseVolume:Bool = false;
	function skipIntro():Void
	{
		if (!skippedIntro)
		{
			// Fade the title UI in after the splash fades out.
			// (These objects were already added behind the black intro screen.)
			var fadeTargets:Array<Dynamic> = [logoBl, gfDance, engineNameText, pressText, enterText, enterUnderline];
			for (o in fadeTargets) {
				if (o != null) {
					try {
						Reflect.setProperty(o, 'alpha', 0);
					} catch (e:Dynamic) {}
				}
			}

			// Title screen easter egg removed: always use the normal skip intro flow.
			remove(ngSpr);
			remove(credGroup);
			// No screen flash on skip.
			// Remove slide/wobble; just ensure it is centered.
			if (logoBl != null) {
				logoBl.x = Math.round((FlxG.width - logoBl.width) * 0.5);
				logoBl.y = Math.round((FlxG.height - logoBl.height) * 0.5);
				logoBl.angle = 0;
			}
			for (o in fadeTargets) {
				if (o != null) {
					try {
						FlxTween.tween(o, {alpha: 1}, TITLE_MENU_FADEIN_TIME, {ease: FlxEase.quadOut});
					} catch (e:Dynamic) {}
				}
			}
			skippedIntro = true;
		}
	}

	override function destroy():Void
	{
		// Safety: make sure the looping intro music can't keep playing across states.
		if (startingThemeSound != null)
		{
			startingThemeSound.stop();
			startingThemeSound.destroy();
			startingThemeSound = null;
		}
		super.destroy();
	}
}

