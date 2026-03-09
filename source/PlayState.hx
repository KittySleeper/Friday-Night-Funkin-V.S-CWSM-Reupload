// ...existing code...
package;

import flixel.graphics.FlxGraphic;
#if desktop
import Discord.DiscordClient;
import lime.app.Application;
#end
import Section.SwagSection;
import Song.SwagSong;
import WiggleEffect.WiggleEffectType;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.effects.FlxTrail;
import flixel.addons.effects.FlxTrailArea;
import flixel.addons.effects.chainable.FlxEffectSprite;
import flixel.addons.effects.chainable.FlxWaveEffect;
import flixel.addons.transition.FlxTransitionableState;
import flixel.graphics.atlas.FlxAtlas;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.system.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.ui.FlxBar;
import flixel.util.FlxCollision;
import flixel.util.FlxAxes;
import flixel.util.FlxColor;
import flixel.util.FlxSort;
import flixel.util.FlxStringUtil;
import flixel.util.FlxTimer;
import haxe.Json;
import lime.utils.Assets;
import openfl.Lib;
import openfl.display.BlendMode;
import openfl.display.StageQuality;
import openfl.display.BitmapData;
import openfl.filters.BitmapFilter;
import openfl.utils.Assets as OpenFlAssets;
import editors.ChartingState;
import editors.CharacterEditorState;
import flixel.group.FlxSpriteGroup;
import flixel.input.keyboard.FlxKey;
import Note.EventNote;
import openfl.events.KeyboardEvent;
import flixel.effects.particles.FlxEmitter;
import flixel.effects.particles.FlxParticle;
import flixel.util.FlxSave;
import flixel.animation.FlxAnimation;
import flixel.animation.FlxAnimationController;
import animateatlas.AtlasFrameMaker;
import Achievements;
import StageData;
import FunkinLua;
import DialogueBoxPsych;
import Conductor.Rating;
import events.CustomSongEvents;
//XT: Scripted states
import scripting.DebugLuaText;
import scripting.ModchartSprite;
import scripting.ModchartText;
//

#if !flash 
import flixel.addons.display.FlxRuntimeShader;
import openfl.filters.ShaderFilter;
#end

#if sys
import sys.FileSystem;
import sys.io.File;
#if (hxCodec >= "2.6.1") import hxcodec.VideoHandler as MP4Handler;
#elseif (hxCodec == "2.6.0") import VideoHandler as MP4Handler;
#else import vlc.MP4Handler; #end
import hxcodec.VideoSprite;
#end

using StringTools;

class PlayState extends MusicBeatState
{
	var songLoadFailed:Bool = false;
	public static var STRUM_X = 48.5;
	public static var STRUM_X_MIDDLESCROLL = -278;

	// Runtime strum placement: 0 = left half, 1 = right half.
	// Default is normal (opponent left, player right).
	var strumSidePlayer:Int = 1;
	var strumSideOpponent:Int = 0;
	var defaultMiddleScrollPref:Bool = false;

	public static var ratingStuff:Array<Dynamic> = [
		['You Suck!', 0.2], //From 0% to 19%
		['Shit', 0.4], //From 20% to 39%
		['Bad', 0.5], //From 40% to 49%
		['Bruh', 0.6], //From 50% to 59%
		['Meh', 0.69], //From 60% to 68%
		['Nice', 0.7], //69%
		['Good', 0.8], //From 70% to 79%
		['Great', 0.9], //From 80% to 89%
		['Perfect!!', 1], //From 90% to 99%
		['FABULOUS!!!', 1] //The value on this one isn't used actually, since Perfect is always "1"
	];

	//event variables
	private var isCameraOnForcedPos:Bool = false;

	public var boyfriendMap:Map<String, Boyfriend> = new Map();
	public var dadMap:Map<String, Character> = new Map();
	public var gfMap:Map<String, Character> = new Map();
	public var variables:Map<String, Dynamic> = new Map();

	public var BF_X:Float = 770;
	public var BF_Y:Float = 100;
	public var DAD_X:Float = 100;
	public var DAD_Y:Float = 100;
	public var GF_X:Float = 400;
	public var GF_Y:Float = 130;

	public var songSpeedTween:FlxTween;
	public var songSpeed(default, set):Float = 1;
	public var songSpeedType:String = "multiplicative";
	public var noteKillOffset:Float = 350;

	public var playbackRate(default, set):Float = 1;

	public var boyfriendGroup:FlxSpriteGroup;
	public var dadGroup:FlxSpriteGroup;
	public var gfGroup:FlxSpriteGroup;
	public static var curStage:String = '';
	public static var curFolder:String = ''; //XT: Data folder
	public static var isPixelStage:Bool = false;
	public static var SONG:SwagSong = null;
	public static var isStoryMode:Bool = false;
	public static var storyWeek:Int = 0;
	public static var storyPlaylist:Array<String> = [];
	public static var storyDifficulty:Int = 1;

	private static function sanitizeSongSkin(value:String):String
	{
		if(value == null) return '';
		return value.trim();
	}

	public static function getArrowSkinForSide(isPlayerSide:Bool):String
	{
		var sideSkin:String = '';
		if(SONG != null)
		{
			sideSkin = sanitizeSongSkin(isPlayerSide ? SONG.playerArrowSkin : SONG.opponentArrowSkin);
			if(sideSkin.length > 0) return sideSkin;

			var fallbackSkin:String = sanitizeSongSkin(SONG.arrowSkin);
			if(fallbackSkin.length > 0) return fallbackSkin;
		}
		return 'NOTE_assets-pixel';
	}

	public static function getArrowSustainSkinForSide(isPlayerSide:Bool):String
	{
		if(SONG != null)
		{
			var sideEndsSkin:String = sanitizeSongSkin(isPlayerSide ? SONG.playerArrowSkinEnds : SONG.opponentArrowSkinEnds);
			if(sideEndsSkin.length > 0) return sideEndsSkin;

			var sideSkin:String = sanitizeSongSkin(isPlayerSide ? SONG.playerArrowSkin : SONG.opponentArrowSkin);
			if(sideSkin.length > 0) return sideSkin + 'ENDS';
		}
		return '';
	}

	public static function applySideSkinsToNote(note:Note, isPlayerSide:Bool):Void
	{
		if(note == null || note.noteData < 0) return;
		note.texture = getArrowSkinForSide(isPlayerSide);
		note.sustainTexture = getArrowSustainSkinForSide(isPlayerSide);
	}

	#if desktop
	private static var baseWindowTitle:String = null;
	private var windowTitleSong:String = null;
	private var windowTitleCreator:String = null;
	private var windowTitleLastSecond:Int = -1;
	private var windowTitleLastTotalSecond:Int = -1;
	#end

	public var spawnTime:Float = 2000;

	public var vocals:FlxSound;

	public var dad:Character = null;
	public var gf:Character = null;
	public var boyfriend:Boyfriend = null;

	// Sustain sing animation frame-freeze (ported from Lua script reference)
	private static inline var SUSTAIN_FREEZE_MIN_BUFFER_MS:Float = 52;
	private static inline var SUSTAIN_FREEZE_LOCK_FRAME:Int = 0;
	private static inline var SUSTAIN_FREEZE_TAIL_SHIFT_MS:Float = 30;

	private static inline var SUSTAIN_CHAR_BF:Int = 0;
	private static inline var SUSTAIN_CHAR_DAD:Int = 1;
	private static inline var SUSTAIN_CHAR_GF:Int = 2;

	private var sustainLastHit:Array<Float> = [-1000, -1000, -1000];
	private var sustainIsLongNote:Array<Bool> = [false, false, false];

	public var notes:FlxTypedGroup<Note>;
	public var unspawnNotes:Array<Note> = [];
	public var eventNotes:Array<EventNote> = [];

	private var strumLine:FlxSprite;

	//Handles the new epic mega sexy cam code that i've done
	public var camFollow:FlxPoint;
	public var camFollowPos:FlxObject;
	private static var prevCamFollow:FlxPoint;
	private static var prevCamFollowPos:FlxObject;

	// Camera movement-on-hit system (ported from the common Lua script style)
	var camMoveEnabled:Bool = true;
	var camMoveBfOfs:Float = 20;
	var camMoveGfOfs:Float = 20;
	var camMoveDadOfs:Float = 20;
	var camMoveBfOfsX:Float = 0;
	var camMoveBfOfsY:Float = 0;
	var camMoveGfOfsX:Float = 0;
	var camMoveGfOfsY:Float = 0;
	var camMoveDadOfsX:Float = 0;
	var camMoveDadOfsY:Float = 0;
	var camMoveCurrentTarget:String = '';
	var camMoveCurrentSection:Null<String> = null;

	// Mechi-style camera override (per-song / chart-driven)
	public var mechiCamOverride:Bool = false; // stored in chart JSON as song.mechiCam
	public var mechiCamEnableSystem:Bool = true; // toggled by the "Mechi" event (like the Lua script)
	public var mechiCamRotate:Bool = true; // toggled by the "rotation" event (like the Lua script)
	public var mechiCamDadX:Float = 0;
	public var mechiCamDadY:Float = 0;
	public var mechiCamBfX:Float = 0;
	public var mechiCamBfY:Float = 0;
	public var mechiCamGfX:Float = 0;
	public var mechiCamGfY:Float = 0;
	public var mechiCamDadOfs:Float = 60;
	public var mechiCamBfOfs:Float = 60;
	public var mechiCamGfOfs:Float = 0;
	public var mechiCamFollowLerp:Float = 1.8;
	public var mechiCamDadRotation:Float = 1.5;
	public var mechiCamBfRotation:Float = 1.5;
	var mechiCamAngleTween:FlxTween = null;
	var mechiCamAngleTarget:Float = 0;
	var mechiCamAngleControlled:Bool = false;

	public var strumLineNotes:FlxTypedGroup<StrumNote>;
	public var opponentStrums:FlxTypedGroup<StrumNote>;
	public var playerStrums:FlxTypedGroup<StrumNote>;
	public var grpNoteSplashes:FlxTypedGroup<NoteSplash>;

	public var camZooming:Bool = false;
	public var camZoomingMult:Float = 1;
	public var camZoomingDecay:Float = 1;
	public var camBopOn:Bool = false;
	public var camBopCam:Float = 0.04;
	public var camBopHud:Float = 0.03;
	public var camRotateOn:Bool = false;
	public var camRotateStrength:Float = 5; // degrees
	public var camRotateTweenOut:FlxTween = null;
	public var camRotateTweenBack:FlxTween = null;
	public var camRotateHudTweenBack:FlxTween = null;
	private var camRotateDir:Int = 1;
	private var curSong:String = "";

	public var gfSpeed:Int = 1;
	public var health:Float = 2;
	public var combo:Int = 0;
	private var iconComboWinThreshold:Int = 60;
	private var iconComboLoseSeconds:Float = 2.0;
	private var iconComboLoseTimer:Float = 0.0;
	private var iconLastComboValue:Int = 0;

	private var healthBarBG:AttachedSprite;
	public var healthBar:FlxBar;
	var songPercent:Float = 0;

	private var timeBarBG:AttachedSprite;
	public var timeBar:FlxBar;
	private var mcTimeBarOutline:FlxSprite;
	private var mcTimeBarBG:FlxSprite;
	private var mcTimeBar:FlxSprite;

	public var ratingsData:Array<Rating> = [];
	public var sicks:Int = 0;
	public var goods:Int = 0;
	public var bads:Int = 0;
	public var shits:Int = 0;

	private var generatedMusic:Bool = false;
	public var endingSong:Bool = false;
	public var startingSong:Bool = false;
	private var updateTime:Bool = true;
	public static var changedDifficulty:Bool = false;
	public static var chartingMode:Bool = false;

	//Gameplay settings
	public var healthGain:Float = 1;
	public var healthLoss:Float = 1;
	static inline var PASSIVE_HEAL_PER_SECOND:Float = 0.004; // very slow regen (health is 0..2)
	static inline var PASSIVE_HEAL_COMBO_MULT:Float = 2.0; // heal faster when combo >= 60
	static inline var DAMAGE_TILT_MAX:Float = 7; // degrees
	static inline var DAMAGE_TILT_TIME:Float = 0.18;
	var damageFxCooldown:Float = 0;
	var damageCamTween:FlxTween = null;

	inline function triggerPlayerDamageFx(strength:Float = 1):Void {
		if (strength <= 0) return;
		if (damageFxCooldown > 0) return;
		damageFxCooldown = 0.06;

		// Red vignette flash (shared/images/RedVG)
		if (mcRedVGFlash != null) {
			mcRedVGFlash.visible = true;
			mcRedVGFlash.alpha = REDVG_FLASH_ALPHA;
			if (mcRedVGFlashTween != null) mcRedVGFlashTween.cancel();
			mcRedVGFlashTween = FlxTween.tween(mcRedVGFlash, {alpha: 0}, REDVG_FLASH_FADE, {
				ease: FlxEase.quadOut,
				onComplete: function(t:FlxTween) {
					if (mcRedVGFlash != null) mcRedVGFlash.visible = false;
				}
			});
		}

		// Hit sound (optional). These are in assets/preload/sounds/... (renamed into assets/sounds at build time).
		// Don't crash if the files aren't present.
		var existingHits:Array<String> = [];
		for (i in 1...4) {
			var k:String = 'player noises/hit' + i;
			if (Paths.fileExists('sounds/' + k + '.' + Paths.SOUND_EXT, SOUND, false, 'preload')) {
				existingHits.push(k);
			}
		}
		if (existingHits.length > 0) {
			var pick = existingHits[FlxG.random.int(0, existingHits.length - 1)];
			try {
				FlxG.sound.play(Paths.sound(pick, 'preload'), FlxG.random.float(0.7, 0.9));
			} catch (e:Dynamic) {}
		} else {
			var popKey:String = 'player noises/pop';
			if (Paths.fileExists('sounds/' + popKey + '.' + Paths.SOUND_EXT, SOUND, false, 'preload')) {
				try {
					FlxG.sound.play(Paths.sound(popKey, 'preload'), FlxG.random.float(0.7, 0.9));
				} catch (e:Dynamic) {}
			}
		}

		// Character flash red
		if (boyfriend != null) {
			boyfriend.color = FlxColor.RED;
			if (boyfriend.colorTween != null) boyfriend.colorTween.cancel();
			boyfriend.colorTween = FlxTween.color(boyfriend, 0.22, FlxColor.RED, FlxColor.WHITE, {ease: FlxEase.quadOut});
		}

		// Screen tilt kick (camGame + camHUD)
		var s:Float = FlxMath.bound(strength, 0.25, 2);
		var sign:Float = FlxG.random.bool(50) ? 1 : -1;
		var kick:Float = sign * (DAMAGE_TILT_MAX * s);
		if (damageCamTween != null) damageCamTween.cancel();
		camGame.angle = kick;
		camHUD.angle = kick;
		damageCamTween = FlxTween.num(kick, 0, DAMAGE_TILT_TIME, {ease: FlxEase.quadOut}, function(v:Float) {
			camGame.angle = v;
			camHUD.angle = v;
		});
	}

	inline function updateMcVignetteLayout():Void {
		if (mcRedVGLow != null) {
			var sx:Float = FlxG.width / mcRedVGLow.frameWidth;
			var sy:Float = FlxG.height / mcRedVGLow.frameHeight;
			mcRedVGLow.scale.set(sx, sy);
			mcRedVGLow.updateHitbox();
			mcRedVGLow.x = 0;
			mcRedVGLow.y = 0;
		}
		if (mcRedVGFlash != null) {
			var sx2:Float = FlxG.width / mcRedVGFlash.frameWidth;
			var sy2:Float = FlxG.height / mcRedVGFlash.frameHeight;
			mcRedVGFlash.scale.set(sx2, sy2);
			mcRedVGFlash.updateHitbox();
			mcRedVGFlash.x = 0;
			mcRedVGFlash.y = 0;
		}
	}

	inline function updateLowHealthVignette(elapsed:Float):Void {
		if (mcRedVGLow == null) return;
		mcRedVGLowTime += elapsed;

		var hp:Float = FlxMath.bound(health, 0, 2);
		var intensity:Float = 0;
		if (hp < 1) {
			// Start below half health (health < 1). Scale to 0..1 as health goes 1 -> 0.
			intensity = FlxMath.bound(1 - hp, 0, 1);
		}
		var baseTarget:Float = intensity * REDVG2_MAX_ALPHA;
		mcRedVGLowBaseAlpha = FlxMath.lerp(mcRedVGLowBaseAlpha, baseTarget, FlxMath.bound(elapsed * REDVG2_SMOOTH, 0, 1));

		var pulse:Float = 1 + (Math.sin(mcRedVGLowTime * REDVG2_PULSE_SPEED) * REDVG2_PULSE_AMP);
		mcRedVGLow.alpha = mcRedVGLowBaseAlpha * pulse;
		mcRedVGLow.visible = mcRedVGLow.alpha > 0.001;
	}

	inline function ensureVignettesOnTop():Void {
		// Some HUD elements are added later in create(); this guarantees the vignettes stay above everything on camHUD.
		if (mcRedVGLow != null) {
			var idx:Int = members.indexOf(mcRedVGLow);
			if (idx >= 0 && idx < members.length - 2) {
				remove(mcRedVGLow, false);
				add(mcRedVGLow);
			}
		}
		if (mcRedVGFlash != null) {
			var idx2:Int = members.indexOf(mcRedVGFlash);
			if (idx2 >= 0 && idx2 < members.length - 1) {
				remove(mcRedVGFlash, false);
				add(mcRedVGFlash);
			}
		}
	}
	public var instakillOnMiss:Bool = false;
	public var cpuControlled:Bool = false;
	public var practiceMode:Bool = false;

	public var botplaySine:Float = 0;
	public var botplayTxt:FlxText;

	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;
	public var camHUD:FlxCamera;
	public var camGame:FlxCamera;
	public var camOther:FlxCamera;
	public var cameraSpeed:Float = 1;

	// Minecraft-style song toast (top-right slide in/out)
	private var songToast:FlxSpriteGroup;
	private var songToastTimer:FlxTimer;
	private var songToastTweenIn:FlxTween;
	private var songToastTweenOut:FlxTween;
	private var songToastIcon:FlxSprite;
	private var songToastIconBumpTimer:FlxTimer;
	private var songToastIconBumpTween:FlxTween;
	private var songToastIconBaseCX:Float = 0;
	private var songToastIconBaseCY:Float = 0;
	private var songToastIconBaseScaleX:Float = 1;
	private var songToastIconBaseScaleY:Float = 1;

	var dialogue:Array<String> = ['blah blah blah', 'coolswag'];
	var dialogueJson:DialogueFile = null;
	var dialogueEndJson:DialogueFile = null; //

	var dadbattleBlack:BGSprite;
	var dadbattleLight:BGSprite;
	var dadbattleSmokes:FlxSpriteGroup;

	var halloweenBG:BGSprite;
	var halloweenWhite:BGSprite;

	var phillyLightsColors:Array<FlxColor>;
	var phillyWindow:BGSprite;
	var phillyStreet:BGSprite;
	var phillyTrain:BGSprite;
	var blammedLightsBlack:FlxSprite;
	var phillyWindowEvent:BGSprite;
	var trainSound:FlxSound;

	var phillyGlowGradient:PhillyGlow.PhillyGlowGradient;
	var phillyGlowParticles:FlxTypedGroup<PhillyGlow.PhillyGlowParticle>;

	var limoKillingState:Int = 0;
	var limo:BGSprite;
	var limoMetalPole:BGSprite;
	var limoLight:BGSprite;
	var limoCorpse:BGSprite;
	var limoCorpseTwo:BGSprite;
	var bgLimo:BGSprite;
	var grpLimoParticles:FlxTypedGroup<BGSprite>;
	var grpLimoDancers:FlxTypedGroup<BackgroundDancer>;
	var fastCar:BGSprite;

	var upperBoppers:BGSprite;
	var bottomBoppers:BGSprite;
	var santa:BGSprite;
	var heyTimer:Float;
	var cobbleCloudsBackdrop:FlxBackdrop;
	var cobbleBackground:BGSprite;
	var cobbleMidground:BGSprite;
	var cobbleForeground:BGSprite;
	var lastCobbleBpm:Float = -1;
	var cobbleIntroPrepared:Bool = false;
	var cobbleIntroStartY:Float = 0;
	var cobbleIntroTargetY:Float = 0;
	var cobbleIntroBaseZoom:Float = 1;
	var cobbleIntroZoomTween:FlxTween;
	var cobbleIntroPlayed:Bool = false;
	var cobbleIntroRunning:Bool = false;
	var cobbleIntroCamTween:FlxTween;
	var cobbleCloudRiseTween:FlxTween;
	var cobbleCineTopBar:FlxSprite;
	var cobbleCineBottomBar:FlxSprite;
	var cobbleBarsOpened:Bool = false;
	var cobbleBarsTween:FlxTween;
	var cobbleBarsTweenBottom:FlxTween;
	var cobbleZoomOutTween:FlxTween;
	var cobbleStep112Triggered:Bool = false;
	var zoomCineBarsActive:Bool = false;
	var zoomCineBarsBaseZoom:Float = 1;
	var zoomCineBarsZoomRange:Float = 0.35;
	var zoomCineBarsMaxClose:Float = 130;
	var zoomCineBarsFollowSpeed:Float = 6;
	var zoomCineBarsCurrentClose:Float = 0;
	var zoomCineBarsZoomTween:FlxTween;
	var cobbleStepZoomForceTimer:Float = 0;

	var bgGirls:BackgroundGirls;
	var wiggleShit:WiggleEffect = new WiggleEffect();
	var bgGhouls:BGSprite;

	var tankWatchtower:BGSprite;
	var tankGround:BGSprite;
	var tankmanRun:FlxTypedGroup<TankmenBG>;
	var foregroundSprites:FlxTypedGroup<BGSprite>;

	public var songScore:Int = 0;
	public var songHits:Int = 0;
	public var songMisses:Int = 0;
	public var scoreTxt:FlxText;
	public var songTimeTxt:FlxText;
	var timeTxt:FlxText;
	var scoreTxtTween:FlxTween;

	public static var campaignScore:Int = 0;
	public static var campaignMisses:Int = 0;
	public static var seenCutscene:Bool = false;
	public static var deathCounter:Int = 0;

	public var defaultCamZoom:Float = 1.05;

	// how big to stretch the pixel art assets
	public static var daPixelZoom:Float = 6;
	private var singAnimations:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	public var inCutscene:Bool = false;
	public var skipCountdown:Bool = false;
	var songLength:Float = 0;

	public var boyfriendCameraOffset:Array<Float> = null;
	public var opponentCameraOffset:Array<Float> = null;
	public var girlfriendCameraOffset:Array<Float> = null;

	#if desktop
	// Discord RPC variables
	var storyDifficultyText:String = "";
	var detailsText:String = "";
	// var detailsPausedText:String = "";
	#end

	//Achievement shit
	var keysPressed:Array<Bool> = [];
	var boyfriendIdleTime:Float = 0.0;
	var boyfriendIdled:Bool = false;

	// Lua shit
	public static var instance:PlayState;
	#if VIDEOS_ALLOWED
	public var stageVideoSprite:VideoSprite;
	private var stageVideoPath:String;
	private var stageVideoLoop:Bool = true;
	private var stageVideoAlpha:Float = 1;
	private var stageVideoPausedByGame:Bool = false;
	private var stageVideoPausedByFocus:Bool = false;
	private var stageVideoPendingLoopRestart:Bool = false;
	private var stageVideoTargetFPS:Null<Float> = null;
	#end
	public var luaArray:Array<FunkinLua> = [];
	private var luaDebugGroup:FlxTypedGroup<DebugLuaText>;
	public var introSoundsSuffix:String = '';

	// Debug buttons
	private var debugKeysChart:Array<FlxKey>;
	private var debugKeysCharacter:Array<FlxKey>;

	// Less laggy controls
	private var keysArray:Array<Dynamic>;
	private var controlArray:Array<String>;

	var precacheList:Map<String, String> = new Map<String, String>();
	
	// stores the last judgement object
	public static var lastRating:FlxSprite;
	// stores the last combo sprite object
	public static var lastCombo:FlxSprite;
	// stores the last combo score objects in an array

	// Score breakdown UI arrays
	var scoreBreakdownLabels:Array<FlxText> = null;
	var scoreBreakdownValues:Array<FlxText> = null;
	public static var lastScore:Array<FlxSprite> = [];

	// --- Minecraft-style HP bar ---
	var mcHpSquares:Array<FlxSprite> = []; // fill layer (clipped)
	var mcHpSquaresBg:Array<FlxSprite> = []; // empty/background layer
	var mcHpSquaresBorder:Array<FlxSprite> = []; // black border layer
	var mcHpSquaresBlink:Array<FlxSprite> = []; // blink overlay layer (keeps red visible)
	var mcHpHeartState:Array<Int> = []; // 0 empty, 1 half, 2 full
	var mcHpHeartBlinkTime:Array<Float> = []; // <0 = inactive, else seconds since start
	var mcHpHeartBlinkTarget:Array<Int> = []; // 1 half, 2 full
	var mcHpHeartEmptyGraphic:FlxGraphic = null;
	var mcHpHeartHalfGraphic:FlxGraphic = null;
	var mcHpHeartFullGraphic:FlxGraphic = null;
	var mcHpHeartBlink1Graphic:FlxGraphic = null;
	var mcHpHeartBlink2Graphic:FlxGraphic = null;
	var mcHpBaseX:Array<Float> = [];
	var mcHpBaseY:Array<Float> = [];
	var mcHpShakeTime:Float = 0;
	var mcHpPrevHalves:Int = -1;
	var mcHpIconP1CenterX:Float = 0;
	var mcHpIconP2CenterX:Float = 0;
	var mcHpIconP1CenterY:Float = 0;
	var mcHpIconP2CenterY:Float = 0;
	// Reserved in case we want a vertical bump later.
	var mcHpIconP1BumpY:Float = 0;
	var mcHpIconP2BumpY:Float = 0;
	var mcHpIconBumpTween:FlxTween = null;
	var iconP1ComboMotionTime:Float = 0;
	var iconP1ComboMotionStrength:Float = 0;
	var iconBopAngle:Float = 0;
	var mcHpIconsLocked:Bool = false;
	static inline var MC_HP_SQUARES:Int = 10; // 10 squares for 20 HP (halves)
	static inline var MC_HP_SQUARE_SIZE:Int = 16;
	static inline var MC_HP_SPACING:Int = 3; // screen-space pixels between hearts (1px + 2px extra)
	static inline var MC_HP_SCALE:Float = 3;
	static inline var MC_TIMEBAR_SCALE:Float = 3; // scale for assets/shared/images/time bar assets/
	static inline var MC_TIMEBAR_TEXT_SIZE:Int = 24; // larger timebar text (not scaled with the bar)
	static inline var TIMEBAR_Y_OFFSET:Int = 0;
	static inline var INGAME_TIME_TEXT_SIZE:Int = 42;
	static inline var INGAME_TIME_SONGNAME_SIZE:Int = 34;
	static inline var INGAME_SCORE_TEXT_SIZE:Int = 24;
	static inline var INGAME_BOTPLAY_TEXT_SIZE:Int = 44;
	static inline var INGAME_BOTPLAY_Y_ABOVE:Int = 92;
	static inline var INGAME_BOTPLAY_Y_BELOW:Int = 68;
	static inline var INGAME_SCOREBOARD_TITLE_SIZE:Int = 23;
	static inline var INGAME_BREAKDOWN_TEXT_SIZE:Int = 17;
	static inline var INGAME_BREAKDOWN_ROW_SPACING:Int = 13;
	static inline var INGAME_XP_TEXT_SIZE:Int = 20;
	static inline var MC_HP_PIXEL_HEART_NUDGE_X:Float = 1; // screen-space nudge for pixel hearts
	static inline var MC_HP_ICON_PAD:Float = 18;
	static inline var MC_HP_ICON_Y_OFFSET:Float = 8; // move icons down relative to hearts
	static inline var MC_HP_USE_PIXEL_HEARTS:Bool = false; // false = use heart sprite PNGs in assets/shared/images/Hearts/Normal/
	static inline var MC_HP_BORDER:Int = 2; // square border thickness in source pixels (ignored for pixel hearts)
	static inline var MC_HP_ICON_BUMP_TIME:Float = 0.2;
	// Offsets are unused now; we anchor to the old health bar position.
	// --- End Minecraft-style HP bar ---

	// --- Minecraft hotbar ---
	var mcHotbar:FlxSprite = null;
	var mcHotbarSelector:FlxSprite = null;
	var mcHotbarSelected:Int = 0; // 0..8
	var mcHotbarPrevSelected:Int = 0;
	static inline var MC_HOTBAR_SLOTS:Int = 9;
	static inline var MC_HOTBAR_SCALE:Float = 3;
	static inline var MC_HOTBAR_VERT_SCALE:Float = 2.25;
	static inline var MC_HOTBAR_MARGIN_BOTTOM:Int = 18;
	static inline var MC_HOTBAR_MARGIN_TOP:Int = 10;
	// Additional vertical hotbar (middle-left).
	var mcHotbarVert:FlxSprite = null;
	var mcHotbarSelectorVert:FlxSprite = null;
	static inline var MC_HOTBAR_VERT_MARGIN_LEFT:Int = 10;
	// --- End Minecraft hotbar ---

	// --- Damage / low-health vignette overlays (shared/images/RedVG + RedVG2) ---
	var mcRedVGFlash:FlxSprite = null;
	var mcRedVGFlashTween:FlxTween = null;
	var mcRedVGLow:FlxSprite = null;
	var mcRedVGLowTime:Float = 0;
	var mcRedVGLowBaseAlpha:Float = 0;
	static inline var REDVG_FLASH_ALPHA:Float = 0.85;
	static inline var REDVG_FLASH_FADE:Float = 0.18;
	static inline var REDVG2_MAX_ALPHA:Float = 0.55;
	static inline var REDVG2_PULSE_SPEED:Float = 6.2; // radians/sec
	static inline var REDVG2_PULSE_AMP:Float = 0.16;
	static inline var REDVG2_SMOOTH:Float = 10.0;
	// --- End vignette overlays ---

	// --- Note keybind hint labels ---
	var noteKeybindHints:FlxTypedGroup<FlxText> = null;
	var spawnedKeybindHints:Bool = false;
	static inline var NOTE_KEYBIND_HINT_OFFSET:Float = 70;
	static inline var NOTE_KEYBIND_HINT_FADEIN:Float = 0.14;
	static inline var NOTE_KEYBIND_HINT_TRAVEL:Float = 0.85;
	// --- End Note keybind hint labels ---

	// --- Hotbar keybind hint labels ---
	var hotbarKeybindHints:FlxTypedGroup<FlxText> = null;
	var spawnedHotbarHints:Bool = false;
	static inline var HOTBAR_HINT_OFFSET:Float = 38;
	static inline var HOTBAR_HINT_FADEIN:Float = 0.12;
	static inline var HOTBAR_HINT_TRAVEL:Float = 0.70;
	// --- End Hotbar keybind hint labels ---

	// --- Minecraft XP bar ---
	var mcXpBarBG:FlxSprite = null;
	var mcXpBarFill:FlxSprite = null;
	var mcXpText:FlxText = null;
	var mcXpPercent:Float = 1; // 0..1, driven by the potion/item usage meter
	var mcUseMeterValue:Float = 20; // 0..MC_USE_METER_MAX
	var mcUseMeterRegenDelayRemaining:Float = 0;
	var mcUseMeterEmptyRecovering:Bool = false;
	var mcUseMeterEmptyRecoverRemaining:Float = 0;
	var mcUseMeterBlinkTime:Float = 0;
	var mcUseMeterBoostRegen:Bool = false;
	var mcUseMeterRegenPerSecond:Float = 3.0; // units/sec, normal refill speed (tweak)
	var mcUseMeterRegenPerSecondAfterEmpty:Float = 6.0; // units/sec, refill speed after the 3s empty lockout (tweak)
	var mcUseMeterRegenDelayAfterUse:Float = 0.35; // pause refill after consuming (tweak)
	var mcUseMeterEmptyLockSeconds:Float = 3.0; // blink red for this long at 0, then start refilling (tweak)
	static inline var MC_XP_SCALE:Float = 3;
	static inline var MC_USE_METER_MAX:Int = 20;
	static inline var MC_XP_TINT:Int = 0xFFAEEE7A; // matches Preloader percent text color (0xAEEE7A)
	static inline var MC_XP_MARGIN_ABOVE_HOTBAR:Int = 2;
	static inline var MC_HEARTS_MARGIN_ABOVE_XP:Int = 2;
	static inline var MC_DOWNSCROLL_STACK_GAP_HOTBAR_XP:Int = 14;
	static inline var MC_DOWNSCROLL_STACK_GAP_XP_HEARTS:Int = 12;
	// --- End Minecraft XP bar ---

	// Cached heart layout numbers so we can re-anchor hearts relative to the hotbar.
	var mcHpLayoutSquareDrawW:Float = 0;
	var mcHpLayoutSquareDrawH:Float = 0;
	var mcHpLayoutSpacingDraw:Float = 0;
	var mcHpLayoutTotalW:Float = 0;

	function updateMcXpBarLayout():Void {
		if (mcXpBarBG == null || mcXpBarFill == null) return;
		// Keep XP centered like the original stack (not anchored to the vertical hotbar).
		// We compute a "virtual" bottom/top hotbar Y to keep the old spacing.
		var ref = (mcHotbarVert != null) ? mcHotbarVert : mcHotbar;
		if (ref == null) return;
		var xpW:Float = mcXpBarBG.frameWidth * MC_XP_SCALE;
		var xpH:Float = mcXpBarBG.frameHeight * MC_XP_SCALE;
		var hotbarScale:Float = (ref == mcHotbarVert) ? MC_HOTBAR_VERT_SCALE : MC_HOTBAR_SCALE;
		var hotbarH:Float = ref.frameHeight * hotbarScale;
		var down:Bool = ClientPrefs.downScroll;
		var hotbarY:Float = down
			? MC_HOTBAR_MARGIN_TOP
			: Math.round(FlxG.height - hotbarH - MC_HOTBAR_MARGIN_BOTTOM);
		var gapHotbarXp:Int = down ? MC_DOWNSCROLL_STACK_GAP_HOTBAR_XP : MC_XP_MARGIN_ABOVE_HOTBAR;
		mcXpBarBG.x = Math.round((FlxG.width - xpW) * 0.5);
		// Hotbar is TOP on downscroll, BOTTOM on upscroll.
		// So when downscroll, place XP BELOW; otherwise place XP ABOVE.
		mcXpBarBG.y = down
			? Math.round(hotbarY + hotbarH + gapHotbarXp)
			: Math.round(hotbarY - xpH - gapHotbarXp);
		mcXpBarFill.x = mcXpBarBG.x;
		mcXpBarFill.y = mcXpBarBG.y;

		var pct:Float = FlxMath.bound(mcXpPercent, 0, 1);
		var desiredW:Float = Math.round(mcXpBarFill.frameWidth * pct);
		var cr = mcXpBarFill.clipRect;
		if (cr == null || cr.width != desiredW) {
			mcXpBarFill.clipRect = new FlxRect(0, 0, desiredW, mcXpBarFill.frameHeight);
		}

		mcXpBarBG.visible = !ClientPrefs.hideHud;
		mcXpBarFill.visible = !ClientPrefs.hideHud;
		if (mcXpText != null) {
			mcXpText.x = Math.round(mcXpBarBG.x + (xpW * 0.5) - (mcXpText.width * 0.5));
			mcXpText.y = Math.round(mcXpBarBG.y + (xpH * 0.5) - (mcXpText.height * 0.5));
			mcXpText.visible = !ClientPrefs.hideHud;
		}
	}

	function updateMcHeartsLayout():Void {
		if (mcHpBaseX == null || mcHpBaseY == null || mcHpBaseX.length != MC_HP_SQUARES || mcHpBaseY.length != MC_HP_SQUARES) return;
		// Keep hearts centered like the original stack (not anchored to the vertical hotbar).
		var baseX:Float = Math.round((FlxG.width - mcHpLayoutTotalW) * 0.5);
		var baseY:Float;
		var down:Bool = ClientPrefs.downScroll;
		if (mcXpBarBG != null) {
			var xpH:Float = mcXpBarBG.frameHeight * MC_XP_SCALE;
			var gapXpHearts:Int = down ? MC_DOWNSCROLL_STACK_GAP_XP_HEARTS : MC_HEARTS_MARGIN_ABOVE_XP;
			// When downscroll, hotbar is top and XP is below it, so hearts go BELOW XP.
			// When upscroll, hotbar is bottom and XP is above it, so hearts go ABOVE XP.
			if (down) baseY = Math.round(mcXpBarBG.y + xpH + gapXpHearts);
			else baseY = Math.round(mcXpBarBG.y - mcHpLayoutSquareDrawH - gapXpHearts);
		}
		else {
			// Fallback: place relative to the virtual hotbar Y.
			var ref = (mcHotbarVert != null) ? mcHotbarVert : mcHotbar;
			if (ref == null) return;
			var hotbarScale:Float = (ref == mcHotbarVert) ? MC_HOTBAR_VERT_SCALE : MC_HOTBAR_SCALE;
			var hotbarH:Float = ref.frameHeight * hotbarScale;
			var hotbarY:Float = down
				? MC_HOTBAR_MARGIN_TOP
				: Math.round(FlxG.height - hotbarH - MC_HOTBAR_MARGIN_BOTTOM);
			if (down) baseY = Math.round(hotbarY + hotbarH + 10);
			else baseY = Math.round(hotbarY - mcHpLayoutSquareDrawH - 10);
		}

		for (i in 0...MC_HP_SQUARES) {
			mcHpBaseX[i] = Math.round(baseX + i * (mcHpLayoutSquareDrawW + mcHpLayoutSpacingDraw));
			mcHpBaseY[i] = baseY;
		}

		// Keep icons aligned to the heart bar.
		if (mcHpIconsLocked) {
			mcHpIconP2CenterX = baseX - MC_HP_ICON_PAD - (iconP2.width * 0.5);
			mcHpIconP1CenterX = baseX + mcHpLayoutTotalW + MC_HP_ICON_PAD + (iconP1.width * 0.5);
			mcHpIconP2CenterY = baseY + (mcHpLayoutSquareDrawH * 0.5) + MC_HP_ICON_Y_OFFSET;
			mcHpIconP1CenterY = baseY + (mcHpLayoutSquareDrawH * 0.5) + MC_HP_ICON_Y_OFFSET;
			iconP2.x = mcHpIconP2CenterX + iconP2.offset.x - iconP2.origin.x;
			iconP1.x = mcHpIconP1CenterX + iconP1.offset.x - iconP1.origin.x;
			iconP2.y = mcHpIconP2CenterY + iconP2.offset.y - iconP2.origin.y;
			iconP1.y = mcHpIconP1CenterY + iconP1.offset.y - iconP1.origin.y;
		}
	}

	inline function updateMcVerticalTimeBarLayout(barWidth:Int, barHeight:Int):Void {
		if (mcTimeBarBG == null || mcTimeBar == null) return;
		// After rotating 90 degrees, the visual length is the old width and thickness is the old height.
		var vertLength:Int = barWidth;
		var vertThickness:Int = barHeight;
		var marginLeft:Int = 8;
		var barX:Int = marginLeft;
		// With -90 rotation, the bar grows upward from its y (bottom-anchored).
		var barBottomY:Int = Std.int(Math.round((FlxG.height + vertLength) * 0.5));

		for (spr in [mcTimeBarBG, mcTimeBar]) {
			spr.angle = -90;
			spr.origin.set(0, 0);
			spr.offset.set(0, 0);
			spr.x = barX;
			spr.y = barBottomY;
			spr.alpha = ClientPrefs.healthBarAlpha;
			spr.visible = !ClientPrefs.hideHud;
		}
		if (mcTimeBarOutline != null) {
			mcTimeBarOutline.visible = false;
		}
		if (songTimeTxt != null) {
			// Put text under the bar.
			songTimeTxt.width = Std.int(Math.max(vertThickness + 90, 140));
			songTimeTxt.x = Std.int(Math.round(barX - ((songTimeTxt.width - vertThickness) * 0.5)));
			songTimeTxt.y = barBottomY + 4;
			songTimeTxt.alpha = ClientPrefs.healthBarAlpha;
			songTimeTxt.visible = !ClientPrefs.hideHud;
		}
	}

	inline function updateMcTimeBarLayout():Void {
		if (mcTimeBarBG == null || mcTimeBar == null) return;
		var barW:Int = Std.int(Math.round(mcTimeBarBG.frameWidth * MC_TIMEBAR_SCALE));
		var barH:Int = Std.int(Math.round(mcTimeBarBG.frameHeight * MC_TIMEBAR_SCALE));
		var marginTop:Int = 10 + TIMEBAR_Y_OFFSET;
		var barX:Int = Std.int(Math.round((FlxG.width - barW) * 0.5));
		// Prefer to sit just above the XP numbers text ("20/20").
		// Fallback to a fixed top margin if XP text isn't available yet.
		var barY:Int = marginTop;
		if (mcXpText != null) {
			var desiredBottom:Int = Std.int(Math.round(mcXpText.y - 3));
			barY = desiredBottom - barH;
			if (barY < marginTop) barY = marginTop;
		}

		for (spr in [mcTimeBarBG, mcTimeBar]) {
			spr.angle = 0;
			spr.origin.set(0, 0);
			spr.offset.set(0, 0);
			spr.x = barX;
			spr.y = barY;
			spr.alpha = ClientPrefs.healthBarAlpha;
			spr.visible = !ClientPrefs.hideHud;
		}
		if (mcTimeBarOutline != null) {
			mcTimeBarOutline.visible = false;
		}
		if (songTimeTxt != null) {
			// Bossbar-style: place text above the bar and keep width matched.
			songTimeTxt.setFormat(Paths.font('vcr.ttf'), MC_TIMEBAR_TEXT_SIZE, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			songTimeTxt.antialiasing = false;
			songTimeTxt.width = barW;
			songTimeTxt.x = barX;
			// Moved down by 5px from the bossbar-like spacing.
			songTimeTxt.y = Std.int(Math.round(barY - songTimeTxt.height + 3));
			songTimeTxt.alpha = ClientPrefs.healthBarAlpha;
			songTimeTxt.visible = !ClientPrefs.hideHud;
		}
	}

	inline function updateMcMinecraftHudLayout():Void {
		updateMcHotbarLayout();
		updateMcHotbarVerticalLayout();
		updateMcXpBarLayout();
		updateMcHeartsLayout();
		updateMcTimeBarLayout();
	}

	function applyStrumLayoutToGroup(group:FlxTypedGroup<StrumNote>, side:Int, isOpponent:Bool):Void {
		if (group == null) return;
		var baseX:Float = STRUM_X;
		var baseY:Float = ClientPrefs.downScroll ? (FlxG.height - 150) : 50;
		for (strum in group.members) {
			if (strum == null) continue;
			var noteData:Int = strum.ID;
			strum.downScroll = ClientPrefs.downScroll;
			strum.y = baseY;

			var x:Float = baseX;
			x += Note.swagWidth * noteData;
			x += 50;
			x += ((FlxG.width / 2) * side);

			if (isOpponent) {
				if (ClientPrefs.middleScroll) {
					x += 310;
					if (noteData > 1) x += (FlxG.width / 2) + 25;
				}
				if (!ClientPrefs.opponentStrums) strum.alpha = 0;
				else if (ClientPrefs.middleScroll) strum.alpha = 0.35;
				else strum.alpha = 1;
			} else strum.alpha = 1;

			strum.x = x;
		}
	}

	function refreshScrollLayout():Void {
		// Re-anchor the strum reference line.
		if (strumLine != null) {
			strumLine.x = STRUM_X;
			strumLine.y = ClientPrefs.downScroll ? (FlxG.height - 150) : 50;
		}

		// Re-layout strums so notes immediately follow the new receptors.
		applyStrumLayoutToGroup(opponentStrums, strumSideOpponent, true);
		applyStrumLayoutToGroup(playerStrums, strumSidePlayer, false);

		// Keep note draw order consistent with scroll direction.
		if (notes != null) {
			notes.sort(sortByRenderOrder, ClientPrefs.downScroll ? FlxSort.ASCENDING : FlxSort.DESCENDING);
		}

		// Re-position HUD elements that depend on scroll direction.
		updateMcMinecraftHudLayout();
		if (timeTxt != null) timeTxt.y = 19 + TIMEBAR_Y_OFFSET;
		if (timeBarBG != null) timeBarBG.y = timeTxt.y + (timeTxt.height / 4);
		if (timeBar != null && timeBarBG != null) timeBar.y = timeBarBG.y + 4;
		if (botplayTxt != null && timeBarBG != null) {
			botplayTxt.y = ClientPrefs.downScroll ? (timeBarBG.y - INGAME_BOTPLAY_Y_ABOVE) : (timeBarBG.y + INGAME_BOTPLAY_Y_BELOW);
		}
		if (healthBarBG != null) {
			healthBarBG.y = ClientPrefs.downScroll ? (0.11 * FlxG.height) : (FlxG.height * 0.89);
		}
		if (healthBar != null && healthBarBG != null) healthBar.y = healthBarBG.y + 4;
		if (scoreTxt != null && healthBarBG != null) scoreTxt.y = healthBarBG.y + 44;

		setOnLuas('downscroll', ClientPrefs.downScroll);
		setOnLuas('middlescroll', ClientPrefs.middleScroll);
		for (i in 0...playerStrums.length) {
			setOnLuas('defaultPlayerStrumX' + i, playerStrums.members[i].x);
			setOnLuas('defaultPlayerStrumY' + i, playerStrums.members[i].y);
		}
		for (i in 0...opponentStrums.length) {
			setOnLuas('defaultOpponentStrumX' + i, opponentStrums.members[i].x);
			setOnLuas('defaultOpponentStrumY' + i, opponentStrums.members[i].y);
		}
	}

	function setStrumSideMode(mode:String):Void {
		if (mode == null) return;
		var m:String = mode.trim().toUpperCase();
		switch (m) {
			case 'L':
				strumSidePlayer = 0;
				strumSideOpponent = 1;
				ClientPrefs.middleScroll = false;
			case 'M':
				strumSidePlayer = 1;
				strumSideOpponent = 0;
				ClientPrefs.middleScroll = false;
			case 'R':
				strumSidePlayer = 1;
				strumSideOpponent = 0;
				ClientPrefs.middleScroll = false;
			default:
				return;
		}
		refreshScrollLayout();
	}

	public function applyScrollMode(downScroll:Null<Bool>, middleScroll:Null<Bool>):Void {
		var changed:Bool = false;
		if (downScroll != null && ClientPrefs.downScroll != downScroll) {
			ClientPrefs.downScroll = downScroll;
			changed = true;
		}
		if (ClientPrefs.middleScroll) {
			ClientPrefs.middleScroll = false;
			changed = true;
		}
		if (!changed) return;
		refreshScrollLayout();
	}

	inline function mcGetUseCostForSlot(slot:Int):Float {
		// Tweakable defaults: gentle ramp across the bar.
		return 4 + (FlxMath.bound(slot, 0, MC_HOTBAR_SLOTS - 1) * 0.75);
	}

	inline function mcFormatKeybind(keys:Array<FlxKey>):String {
		if (keys == null || keys.length <= 0) return '---';
		var first:FlxKey = keys[0];
		var second:FlxKey = (keys.length > 1) ? keys[1] : NONE;
		var a:String = InputFormatter.getKeyName(first);
		if (second != NONE && second != first) {
			return a + ' / ' + InputFormatter.getKeyName(second);
		}
		return a;
	}

	function spawnNoteKeybindHints():Void {
		if (spawnedKeybindHints) return;
		spawnedKeybindHints = true;
		if (playerStrums == null || playerStrums.length <= 0) return;
		if (noteKeybindHints == null) {
			noteKeybindHints = new FlxTypedGroup<FlxText>();
			noteKeybindHints.cameras = [camHUD];
			add(noteKeybindHints);
		}

		var down:Bool = ClientPrefs.downScroll;
		for (i in 0...playerStrums.length) {
			var spr:StrumNote = playerStrums.members[i];
			if (spr == null) continue;
			var label:String = (i >= 0 && i < keysArray.length) ? mcFormatKeybind(keysArray[i]) : '---';
			var txt:FlxText = new FlxText(0, 0, 0, label, 16);
			txt.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			txt.borderSize = 2;
			txt.scrollFactor.set(0, 0);
			txt.cameras = [camHUD];
			txt.alpha = 0;
			// Start offset depends on scroll direction, then tween toward receptor.
			var endX:Float = (spr.x + (spr.width * 0.5)) - (txt.width * 0.5);
			var endY:Float = spr.y;
			var startY:Float = down ? (endY - NOTE_KEYBIND_HINT_OFFSET) : (endY + NOTE_KEYBIND_HINT_OFFSET);
			txt.x = endX;
			txt.y = startY;
			noteKeybindHints.add(txt);

			FlxTween.tween(txt, {alpha: 1}, NOTE_KEYBIND_HINT_FADEIN, {ease: FlxEase.quadOut});
			FlxTween.tween(txt, {y: endY}, NOTE_KEYBIND_HINT_TRAVEL, {
				startDelay: NOTE_KEYBIND_HINT_FADEIN * 0.5,
				ease: FlxEase.quadInOut,
				onComplete: function(t:FlxTween) {
					// Hold for ~3s, then fade out.
					FlxTween.tween(txt, {alpha: 0}, 0.45, {
						startDelay: 3.0,
						ease: FlxEase.quadIn,
						onComplete: function(t2:FlxTween) {
							if (noteKeybindHints != null) noteKeybindHints.remove(txt, true);
							txt.destroy();
						}
					});
				}
			});
		}
	}

	inline function mcGetHotbarSlotCenterX(slot:Int):Float {
		if (mcHotbar == null || mcHotbarSelector == null) return FlxG.width * 0.5;
		var stepRaw:Float = (mcHotbar.frameWidth - mcHotbarSelector.frameWidth) / (MC_HOTBAR_SLOTS - 1);
		var baseX:Float = mcHotbar.x + (mcHotbarSelector.frameWidth * MC_HOTBAR_SCALE * 0.5);
		return baseX + (slot * stepRaw * MC_HOTBAR_SCALE);
	}

	function spawnHotbarKeybindHints():Void {
		if (spawnedHotbarHints) return;
		spawnedHotbarHints = true;
		if (mcHotbar == null) return;
		if (hotbarKeybindHints == null) {
			hotbarKeybindHints = new FlxTypedGroup<FlxText>();
			hotbarKeybindHints.cameras = [camHUD];
			add(hotbarKeybindHints);
		}
		var down:Bool = ClientPrefs.downScroll;
		var targetY:Float = mcHotbar.y - 22;
		// Hotbar is TOP on downscroll, so start below and move up; otherwise start above and move down.
		var startY:Float = down ? (targetY + HOTBAR_HINT_OFFSET) : (targetY - HOTBAR_HINT_OFFSET);

		// Slot labels 1-3 aligned to slot centers.
		for (slot in 0...MC_HOTBAR_SLOTS) {
			var txt:FlxText = new FlxText(0, 0, 0, Std.string(slot + 1), 16);
			txt.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			txt.borderSize = 2;
			txt.scrollFactor.set(0, 0);
			txt.cameras = [camHUD];
			txt.alpha = 0;
			var cx:Float = mcGetHotbarSlotCenterX(slot);
			txt.x = Math.round(cx - (txt.width * 0.5));
			txt.y = startY;
			hotbarKeybindHints.add(txt);
			FlxTween.tween(txt, {alpha: 1}, HOTBAR_HINT_FADEIN, {ease: FlxEase.quadOut});
			FlxTween.tween(txt, {y: targetY}, HOTBAR_HINT_TRAVEL, {
				startDelay: HOTBAR_HINT_FADEIN * 0.5,
				ease: FlxEase.quadInOut,
				onComplete: function(t:FlxTween) {
					FlxTween.tween(txt, {alpha: 0}, 0.45, {
						startDelay: 3.0,
						ease: FlxEase.quadIn,
						onComplete: function(t2:FlxTween) {
							if (hotbarKeybindHints != null) hotbarKeybindHints.remove(txt, true);
							txt.destroy();
						}
					});
				}
			});
		}

		// Space use hint centered.
		var useTxt:FlxText = new FlxText(0, 0, 0, 'SPACE', 16);
		useTxt.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		useTxt.borderSize = 2;
		useTxt.scrollFactor.set(0, 0);
		useTxt.cameras = [camHUD];
		useTxt.alpha = 0;
		useTxt.x = Math.round((FlxG.width * 0.5) - (useTxt.width * 0.5));
		useTxt.y = startY - 18;
		hotbarKeybindHints.add(useTxt);
		FlxTween.tween(useTxt, {alpha: 1}, HOTBAR_HINT_FADEIN, {ease: FlxEase.quadOut});
		FlxTween.tween(useTxt, {y: (targetY - 18)}, HOTBAR_HINT_TRAVEL, {
			startDelay: HOTBAR_HINT_FADEIN * 0.5,
			ease: FlxEase.quadInOut,
			onComplete: function(t:FlxTween) {
				FlxTween.tween(useTxt, {alpha: 0}, 0.45, {
					startDelay: 3.0,
					ease: FlxEase.quadIn,
					onComplete: function(t2:FlxTween) {
						if (hotbarKeybindHints != null) hotbarKeybindHints.remove(useTxt, true);
						useTxt.destroy();
					}
				});
			}
		});
	}

	public function mcConsumeUseMeter(?amount:Float = 0.25):Bool {
		var a:Float = (amount == null) ? 0.25 : amount;
		if (a <= 0) return true;
		if (mcUseMeterEmptyRecovering) return false;

		// If we're already empty, trigger the empty behavior.
		if (mcUseMeterValue <= 0) {
			mcUseMeterValue = 0;
			mcUseMeterEmptyRecovering = true;
			mcUseMeterEmptyRecoverRemaining = mcUseMeterEmptyLockSeconds;
			mcUseMeterBlinkTime = 0;
			mcUseMeterBoostRegen = true;
			mcUseMeterRegenDelayRemaining = 0;
			return false;
		}

		mcUseMeterValue = FlxMath.bound(mcUseMeterValue - a, 0, MC_USE_METER_MAX);
		mcUseMeterRegenDelayRemaining = mcUseMeterRegenDelayAfterUse;

		// Hitting 0 enters the 3s blink/lockout before refilling again.
		if (mcUseMeterValue <= 0) {
			mcUseMeterValue = 0;
			mcUseMeterEmptyRecovering = true;
			mcUseMeterEmptyRecoverRemaining = mcUseMeterEmptyLockSeconds;
			mcUseMeterBlinkTime = 0;
			mcUseMeterBoostRegen = true;
			mcUseMeterRegenDelayRemaining = 0;
		}
		return true;
	}

	inline function updateMcUseMeter(elapsed:Float):Void {
		var clampedVal:Float = FlxMath.bound(mcUseMeterValue, 0, MC_USE_METER_MAX);
		mcUseMeterValue = clampedVal;
		mcXpPercent = (MC_USE_METER_MAX > 0) ? FlxMath.bound(clampedVal / MC_USE_METER_MAX, 0, 1) : 0;
		if (mcXpText != null) {
			mcXpText.text = Std.int(Math.floor(clampedVal)) + ' / ' + MC_USE_METER_MAX;
			mcXpText.alpha = ClientPrefs.healthBarAlpha;
		}
		if (mcXpBarFill == null) return;

		var baseAlpha:Float = ClientPrefs.healthBarAlpha;
		if (mcUseMeterEmptyRecovering) {
			mcUseMeterEmptyRecoverRemaining -= elapsed;
			mcUseMeterBlinkTime += elapsed;
			mcUseMeterValue = 0;
			mcXpPercent = 0;
			mcXpBarFill.color = FlxColor.RED;
			if (mcXpText != null) mcXpText.color = FlxColor.RED;
			var blinkMul:Float = 0.25 + 0.75 * Math.abs(Math.sin(mcUseMeterBlinkTime * 18));
			mcXpBarFill.alpha = baseAlpha * blinkMul;
			if (mcUseMeterEmptyRecoverRemaining <= 0) {
				mcUseMeterEmptyRecovering = false;
				mcUseMeterValue = 0;
				mcXpBarFill.color = MC_XP_TINT;
				mcXpBarFill.alpha = baseAlpha;
			}
			return;
		}

		mcXpBarFill.color = MC_XP_TINT;
		if (mcXpText != null) mcXpText.color = MC_XP_TINT;
		mcXpBarFill.alpha = baseAlpha;
		if (mcUseMeterRegenDelayRemaining > 0) {
			mcUseMeterRegenDelayRemaining -= elapsed;
			if (mcUseMeterRegenDelayRemaining < 0) mcUseMeterRegenDelayRemaining = 0;
		} else {
			var rate:Float = mcUseMeterBoostRegen ? mcUseMeterRegenPerSecondAfterEmpty : mcUseMeterRegenPerSecond;
			mcUseMeterValue = FlxMath.bound(mcUseMeterValue + (elapsed * rate), 0, MC_USE_METER_MAX);
			if (mcUseMeterBoostRegen && mcUseMeterValue >= MC_USE_METER_MAX) mcUseMeterBoostRegen = false;
		}
		mcXpPercent = (MC_USE_METER_MAX > 0) ? FlxMath.bound(mcUseMeterValue / MC_USE_METER_MAX, 0, 1) : 0;
	}

	inline function updateMcHotbarLayout():Void {
		if (mcHotbar == null || mcHotbarSelector == null) return;
		var hotbarW:Float = mcHotbar.frameWidth * MC_HOTBAR_SCALE;
		var hotbarH:Float = mcHotbar.frameHeight * MC_HOTBAR_SCALE;
		var selW:Float = mcHotbarSelector.frameWidth * MC_HOTBAR_SCALE;
		var selH:Float = mcHotbarSelector.frameHeight * MC_HOTBAR_SCALE;

		mcHotbar.x = Math.round((FlxG.width - hotbarW) * 0.5);
		// Requested: BOTTOM on upscroll, TOP on downscroll.
		mcHotbar.y = ClientPrefs.downScroll
			? MC_HOTBAR_MARGIN_TOP
			: Math.round(FlxG.height - hotbarH - MC_HOTBAR_MARGIN_BOTTOM);

		// Step across the number of slots we support.
		var stepRaw:Float = (mcHotbar.frameWidth - mcHotbarSelector.frameWidth) / (MC_HOTBAR_SLOTS - 1);
		mcHotbarSelector.x = Math.round(mcHotbar.x + (mcHotbarSelected * stepRaw * MC_HOTBAR_SCALE));
		mcHotbarSelector.y = Math.round(mcHotbar.y + (hotbarH - selH) * 0.5);

		mcHotbar.visible = !ClientPrefs.hideHud;
		mcHotbarSelector.visible = !ClientPrefs.hideHud;
	}

	inline function updateMcHotbarVerticalLayout():Void {
		if (mcHotbarVert == null || mcHotbarSelectorVert == null) return;
		var hotbarW:Float = mcHotbarVert.frameWidth * MC_HOTBAR_VERT_SCALE;
		var hotbarH:Float = mcHotbarVert.frameHeight * MC_HOTBAR_VERT_SCALE;
		var selH:Float = mcHotbarSelectorVert.frameHeight * MC_HOTBAR_VERT_SCALE;

		// With -90 rotation around (0,0), the sprite extends upward by its original WIDTH.
		var vertLength:Float = hotbarW;
		var hotbarX:Float = MC_HOTBAR_VERT_MARGIN_LEFT;
		var hotbarBottomY:Float = Math.round((FlxG.height + vertLength) * 0.5);

		mcHotbarVert.x = hotbarX;
		mcHotbarVert.y = hotbarBottomY;
		mcHotbarVert.alpha = ClientPrefs.healthBarAlpha;

		var stepRaw:Float = (mcHotbarVert.frameWidth - mcHotbarSelectorVert.frameWidth) / (MC_HOTBAR_SLOTS - 1);
		var step:Float = stepRaw * MC_HOTBAR_VERT_SCALE;
		mcHotbarSelectorVert.x = Math.round(hotbarX + (hotbarH - selH) * 0.5);
		// Requested: slot 1 at TOP, slot 9 at BOTTOM.
		mcHotbarSelectorVert.y = Math.round(hotbarBottomY - ((MC_HOTBAR_SLOTS - 1 - mcHotbarSelected) * step));
		mcHotbarSelectorVert.alpha = ClientPrefs.healthBarAlpha;

		mcHotbarVert.visible = !ClientPrefs.hideHud;
		mcHotbarSelectorVert.visible = !ClientPrefs.hideHud;
	}

	inline function mcHpJitter(seed:Int):Float {
		var s = Math.sin(seed * 12.9898) * 43758.5453;
		return (s - Math.floor(s)) * 2 - 1; // -1..1
	}

	inline function mcHpMakePixelHeartBitmap(filled:Bool):BitmapData {
		var grid:Int = 8;
		var outW:Int = MC_HP_SQUARE_SIZE;
		var outH:Int = MC_HP_SQUARE_SIZE;
		var scale:Int = Std.int(outW / grid);
		if (scale <= 0) scale = 1;
		var bd = new BitmapData(outW, outH, true, 0x00000000);

		// 8x8 heart mask. '1' = heart pixel.
		var mask:Array<String> = [
			"  11 11 ",
			"11111111",
			"11111111",
			"11111111",
			" 111111 ",
			"  1111  ",
			"   11   ",
			"        "
		];

		// Interior shading template (Minecraft-like):
		// '2' highlight, '1' main, '3' shadow. Outline is detected separately.
		var shade:Array<String> = [
			" 221122 ",
			"22111111",
			"21111133",
			"11111333",
			" 111133 ",
			"  1133  ",
			"   33   ",
			"        "
		];

		inline function isOn(x:Int, y:Int):Bool {
			if (y < 0 || y >= mask.length) return false;
			var row = mask[y];
			if (x < 0 || x >= row.length) return false;
			return row.charCodeAt(x) == '1'.code;
		}

		inline function shadeCode(x:Int, y:Int):Int {
			if (y < 0 || y >= shade.length) return ' '.code;
			var row = shade[y];
			if (x < 0 || x >= row.length) return ' '.code;
			return row.charCodeAt(x);
		}

		var outline:Int = 0xFF000000;
		var main:Int = 0xFFFF0000;
		var dark:Int = 0xFFB00000;
		var highlight:Int = 0xFFFFB0B0;
		var emptyInside:Int = 0xFF400000;

		for (gy in 0...grid) {
			for (gx in 0...grid) {
				if (!isOn(gx, gy)) continue;

				var isEdge:Bool = false;
				// 4-neighbor edge detection keeps the outline a clean 1px.
				if (!isOn(gx - 1, gy) || !isOn(gx + 1, gy) || !isOn(gx, gy - 1) || !isOn(gx, gy + 1)) {
					isEdge = true;
				}
				var col:Int;
				if (isEdge) {
					col = outline;
				} else if (!filled) {
					col = (gy >= 4) ? 0xFF2A0000 : emptyInside;
				} else {
					col = main;
					switch (shadeCode(gx, gy)) {
						case '2'.code:
							col = highlight;
						case '3'.code:
							col = dark;
						default:
							col = main;
					}
				}

				var px0 = gx * scale;
				var py0 = gy * scale;
				for (py in 0...scale) {
					for (px in 0...scale) {
						var xx = px0 + px;
						var yy = py0 + py;
						if (xx >= 0 && xx < outW && yy >= 0 && yy < outH) bd.setPixel32(xx, yy, col);
					}
				}
			}
		}

		return bd;
	}

	// Add after scoreTxt declaration
	var scoreBreakdownTxt:FlxText;
	var maxCombo:Int = 0;

	override public function create()
	{
		trace("PlayState create running");
		//trace('Playback Rate: ' + playbackRate);
		Paths.clearStoredMemory();

		// for lua
		instance = this;
		// Remember player's default preference so events can restore it.
		ClientPrefs.middleScroll = false;
		defaultMiddleScrollPref = false;

		debugKeysChart = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
		// Hard-disable 7 for opening the chart editor.
		if (debugKeysChart != null) debugKeysChart.remove(SEVEN);
		debugKeysCharacter = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_2'));
		// PauseSubState.songName = null; //Reset to default (removed for custom pause menu)
		playbackRate = ClientPrefs.getGameplaySetting('songspeed', 1);

		keysArray = [
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_left')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_down')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_up')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_right'))
		];

		controlArray = [
			'NOTE_LEFT',
			'NOTE_DOWN',
			'NOTE_UP',
			'NOTE_RIGHT'
		];

		//Ratings
		ratingsData.push(new Rating('sick')); //default rating

		var rating:Rating = new Rating('good');
		rating.ratingMod = 0.7;
		rating.score = 200;
		rating.noteSplash = false;
		ratingsData.push(rating);

		var rating:Rating = new Rating('bad');
		rating.ratingMod = 0.4;
		rating.score = 100;
		rating.noteSplash = false;
		ratingsData.push(rating);

		var rating:Rating = new Rating('shit');
		rating.ratingMod = 0;
		rating.score = 50;
		rating.noteSplash = false;
		ratingsData.push(rating);

		       // For the "Just the Two of Us" achievement
		       for (i in 0...keysArray.length)
		       {
			       keysPressed.push(false);
		       }

		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();

		// Gameplay settings
		healthGain = ClientPrefs.getGameplaySetting('healthgain', 1);
		healthLoss = ClientPrefs.getGameplaySetting('healthloss', 1);
		instakillOnMiss = ClientPrefs.getGameplaySetting('instakill', false);
		practiceMode = ClientPrefs.getGameplaySetting('practice', false);
		cpuControlled = ClientPrefs.getGameplaySetting('botplay', false);

		// var gameCam:FlxCamera = FlxG.camera;
		camGame = new FlxCamera();
		camHUD = new FlxCamera();
		camOther = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		camOther.bgColor.alpha = 0;

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
		grpNoteSplashes = new FlxTypedGroup<NoteSplash>();

		FlxG.cameras.setDefaultDrawTarget(camGame, true);
		CustomFadeTransition.nextCamera = camOther;

		#if (!flash && sys)
		applyGamePixelShader();
		#end

		cobbleCineTopBar = new FlxSprite(0, -130).makeGraphic(FlxG.width, 130, FlxColor.BLACK);
		cobbleCineTopBar.cameras = [camHUD];
		cobbleCineTopBar.scrollFactor.set();
		add(cobbleCineTopBar);

		cobbleCineBottomBar = new FlxSprite(0, FlxG.height).makeGraphic(FlxG.width, 130, FlxColor.BLACK);
		cobbleCineBottomBar.cameras = [camHUD];
		cobbleCineBottomBar.scrollFactor.set();
		add(cobbleCineBottomBar);

		// Minecraft-style HP bar is initialized later, after the default health bar is positioned.
		mcHpSquares.resize(0);
		mcHpSquaresBg.resize(0);
		mcHpSquaresBorder.resize(0);
		mcHpBaseX.resize(0);
		mcHpBaseY.resize(0);

		persistentUpdate = true;
		persistentDraw = true;

		if (SONG == null) {
			PlayState.curFolder = 'tutorial'; //XT: Data folder
			SONG = Song.loadFromJson('tutorial');
		}

		// Per-song toggle set via the Chart Editor.
		mechiCamOverride = (SONG != null && SONG.mechiCam == true);
		mechiCamEnableSystem = true;
		mechiCamRotate = true;

		Conductor.mapBPMChanges(SONG);
		Conductor.changeBPM(SONG.bpm);

		#if desktop
		storyDifficultyText = CoolUtil.difficulties[storyDifficulty];

		// String that contains the mode defined here so it isn't necessary to call changePresence for each mode
		if (isStoryMode)
		{
			detailsText = "Story Mode: " + WeekData.getCurrentWeek().weekName;
		}
		else
		{
			detailsText = "Freeplay";
		}

		// String for when the game is paused (removed for custom pause menu)
		#end

		GameOverSubstate.resetVariables();
		var songName:String = Paths.formatToSongPath(SONG.song);
		beginWindowTitleForSong(nameFromSong(SONG.song));

		curStage = SONG.stage;
		//trace('stage is: ' + curStage);
		if(SONG.stage == null || SONG.stage.length < 1) {
			// Vanilla stage fallbacks removed; always use the Week 1 stage.
			curStage = 'stage';
		}
		SONG.stage = curStage;

		var stageData:StageFile = StageData.getStageFile(curStage);
		// If a chart/week references a stage that no longer exists, redirect to Week 1 stage.
		if(stageData == null && curStage != 'stage') {
			curStage = 'stage';
			SONG.stage = curStage;
			stageData = StageData.getStageFile(curStage);
		}
		if(stageData == null) { //Stage couldn't be found, create a dummy stage for preventing a crash
			stageData = {
				directory: "",
				defaultZoom: 0.9,
				isPixelStage: false,

				boyfriend: [770, 100],
				girlfriend: [400, 130],
				opponent: [100, 100],
				hide_girlfriend: false,
				hide_opponent: false,

				camera_boyfriend: [0, 0],
				camera_opponent: [0, 0],
				camera_girlfriend: [0, 0],
				camera_speed: 1
			};
		}

		#if VIDEOS_ALLOWED
		startStageVideoFromStageData(stageData);
		#end

		defaultCamZoom = stageData.defaultZoom;
		isPixelStage = stageData.isPixelStage;
		BF_X = stageData.boyfriend[0];
		BF_Y = stageData.boyfriend[1];
		GF_X = stageData.girlfriend[0];
		GF_Y = stageData.girlfriend[1];
		DAD_X = stageData.opponent[0];
		DAD_Y = stageData.opponent[1];

		if(stageData.camera_speed != null)
			cameraSpeed = stageData.camera_speed;

		boyfriendCameraOffset = stageData.camera_boyfriend;
		if(boyfriendCameraOffset == null) //Fucks sake should have done it since the start :rolling_eyes:
			boyfriendCameraOffset = [0, 0];

		opponentCameraOffset = stageData.camera_opponent;
		if(opponentCameraOffset == null)
			opponentCameraOffset = [0, 0];

		girlfriendCameraOffset = stageData.camera_girlfriend;
		if(girlfriendCameraOffset == null)
			girlfriendCameraOffset = [0, 0];

		boyfriendGroup = new FlxSpriteGroup(BF_X, BF_Y);
		dadGroup = new FlxSpriteGroup(DAD_X, DAD_Y);
		gfGroup = new FlxSpriteGroup(GF_X, GF_Y);

		switch (curStage)
		{
			case 'stage': //Week 1
				var bg:BGSprite = new BGSprite('stageback', -600, -200, 0.9, 0.9);
				add(bg);

				var stageFront:BGSprite = new BGSprite('stagefront', -650, 600, 0.9, 0.9);
				stageFront.setGraphicSize(Std.int(stageFront.width * 1.1));
				stageFront.updateHitbox();
				add(stageFront);
				if(!ClientPrefs.lowQuality) {
					var stageLight:BGSprite = new BGSprite('stage_light', -125, -100, 0.9, 0.9);
					stageLight.setGraphicSize(Std.int(stageLight.width * 1.1));
					stageLight.updateHitbox();
					add(stageLight);
					var stageLight:BGSprite = new BGSprite('stage_light', 1225, -100, 0.9, 0.9);
					stageLight.setGraphicSize(Std.int(stageLight.width * 1.1));
					stageLight.updateHitbox();
					stageLight.flipX = true;
					add(stageLight);

					var stageCurtains:BGSprite = new BGSprite('stagecurtains', -500, -300, 1.3, 1.3);
					stageCurtains.setGraphicSize(Std.int(stageCurtains.width * 0.9));
					stageCurtains.updateHitbox();
					add(stageCurtains);
				}
				dadbattleSmokes = new FlxSpriteGroup(); //troll'd

			case 'no-direction':
				var xOff:Float = 500;
				var bg:BGSprite = new BGSprite('stageback', -600 + xOff, -200, 0.9, 0.9);
				add(bg);

				var stageFront:BGSprite = new BGSprite('stagefront', -650 + xOff, 600, 0.9, 0.9);
				stageFront.setGraphicSize(Std.int(stageFront.width * 1.1));
				stageFront.updateHitbox();
				add(stageFront);
				if(!ClientPrefs.lowQuality) {
					var stageLight:BGSprite = new BGSprite('stage_light', -125 + xOff, -100, 0.9, 0.9);
					stageLight.setGraphicSize(Std.int(stageLight.width * 1.1));
					stageLight.updateHitbox();
					add(stageLight);
					var stageLight:BGSprite = new BGSprite('stage_light', 1225 + xOff, -100, 0.9, 0.9);
					stageLight.setGraphicSize(Std.int(stageLight.width * 1.1));
					stageLight.updateHitbox();
					stageLight.flipX = true;
					add(stageLight);

					var stageCurtains:BGSprite = new BGSprite('stagecurtains', -500 + xOff, -300, 1.3, 1.3);
					stageCurtains.setGraphicSize(Std.int(stageCurtains.width * 0.9));
					stageCurtains.updateHitbox();
					add(stageCurtains);
				}
				dadbattleSmokes = new FlxSpriteGroup(); //troll'd

				case 'cobble-creek':
					var cobbleSkyPos:Array<Float> = (stageData != null && stageData.cobble_sky != null && stageData.cobble_sky.length >= 2) ? [stageData.cobble_sky[0], stageData.cobble_sky[1]] : [0, 0];
					var cobbleCloudPos:Array<Float> = (stageData != null && stageData.cobble_clouds != null && stageData.cobble_clouds.length >= 2) ? [stageData.cobble_clouds[0], stageData.cobble_clouds[1]] : [0, 0];
					var cobbleMidPos:Array<Float> = (stageData != null && stageData.cobble_mid != null && stageData.cobble_mid.length >= 2) ? [stageData.cobble_mid[0], stageData.cobble_mid[1]] : [0, 0];
					var cobbleForePos:Array<Float> = (stageData != null && stageData.cobble_fore != null && stageData.cobble_fore.length >= 2) ? [stageData.cobble_fore[0], stageData.cobble_fore[1]] : [0, 0];
					var cobbleCloudSpeed:Float = (stageData != null && stageData.cobble_cloud_speed != null) ? stageData.cobble_cloud_speed : -22;

					var creekSky:BGSprite = new BGSprite(null, cobbleSkyPos[0], cobbleSkyPos[1], 0.15, 0.15);
					creekSky.loadGraphic(Paths.image('cobble_creek/BG/sky', 'shared'));
					add(creekSky);

					cobbleCloudsBackdrop = new FlxBackdrop(Paths.image('cobble_creek/BG/Clouds', 'shared'), FlxAxes.X);
					cobbleCloudsBackdrop.scrollFactor.set(0.3, 0.3);
					cobbleCloudsBackdrop.x = cobbleCloudPos[0];
					cobbleCloudsBackdrop.y = cobbleCloudPos[1];
					cobbleCloudsBackdrop.velocity.x = cobbleCloudSpeed;
					add(cobbleCloudsBackdrop);

					cobbleBackground = tryCreateCobbleLayer([
						'cobble_creek/BG/bg',
						'cobble_creek/BG/Bg',
						'cobble_creek/BG/BG',
						'cobble_creek/BG/Background'
					], ['idle', 'BG idle_bg', 'Background idle_bg'], cobbleSkyPos[0], cobbleSkyPos[1], 0.35, 0.35);
					if (cobbleBackground != null) add(cobbleBackground);

					cobbleMidground = tryCreateCobbleLayer([
						'cobble_creek/BG/midground',
						'cobble_creek/BG/Midground'
					], ['idle', 'Midground idle_mid'], cobbleMidPos[0], cobbleMidPos[1], 0.65, 0.65);
					if (cobbleMidground != null) add(cobbleMidground);

					cobbleForeground = tryCreateCobbleLayer([
						'cobble_creek/BG/foreground',
						'cobble_creek/BG/Foreground'
					], ['idle', 'Foreground idle_FG'], cobbleForePos[0], cobbleForePos[1], 0.9, 0.9);
					if (cobbleForeground != null) add(cobbleForeground);

			case 'spooky': //Week 2
				if(!ClientPrefs.lowQuality) {
					halloweenBG = new BGSprite('halloween_bg', -200, -100, ['halloweem bg0', 'halloweem bg lightning strike']);
				} else {
					halloweenBG = new BGSprite('halloween_bg_low', -200, -100);
				}
				add(halloweenBG);

				halloweenWhite = new BGSprite(null, -800, -400, 0, 0);
				halloweenWhite.makeGraphic(Std.int(FlxG.width * 2), Std.int(FlxG.height * 2), FlxColor.WHITE);
				halloweenWhite.alpha = 0;
				halloweenWhite.blend = ADD;

				//PRECACHE SOUNDS
				precacheList.set('thunder_1', 'sound');
				precacheList.set('thunder_2', 'sound');

			case 'philly': //Week 3
				if(!ClientPrefs.lowQuality) {
					var bg:BGSprite = new BGSprite('philly/sky', -100, 0, 0.1, 0.1);
					add(bg);
				}

				var city:BGSprite = new BGSprite('philly/city', -10, 0, 0.3, 0.3);
				city.setGraphicSize(Std.int(city.width * 0.85));
				city.updateHitbox();
				add(city);

				phillyLightsColors = [0xFFCC85FF, 0xFFFFEC40, 0xFFFFB753, 0xFFFFE76F, 0xFF76FF67];
				phillyWindow = new BGSprite('philly/window', city.x, city.y, 0.3, 0.3);
				phillyWindow.setGraphicSize(Std.int(phillyWindow.width * 0.85));
				phillyWindow.updateHitbox();
				add(phillyWindow);
				phillyWindow.alpha = 0;

				if(!ClientPrefs.lowQuality) {
					var streetBehind:BGSprite = new BGSprite('philly/behindTrain', -40, 50);
					add(streetBehind);
				}

				phillyTrain = new BGSprite('philly/train', 2000, 360);
				add(phillyTrain);

				trainSound = new FlxSound().loadEmbedded(Paths.sound('train_passes'));
				FlxG.sound.list.add(trainSound);

				phillyStreet = new BGSprite('philly/street', -40, 50);
				add(phillyStreet);

			case 'limo': //Week 4
				var skyBG:BGSprite = new BGSprite('limo/limoSunset', -120, -50, 0.1, 0.1);
				add(skyBG);

				if(!ClientPrefs.lowQuality) {
					limoMetalPole = new BGSprite('gore/metalPole', -500, 220, 0.4, 0.4);
					add(limoMetalPole);

					bgLimo = new BGSprite('limo/bgLimo', -150, 480, 0.4, 0.4, ['background limo pink'], true);
					add(bgLimo);

					limoCorpse = new BGSprite('gore/noooooo', -500, limoMetalPole.y - 130, 0.4, 0.4, ['Henchmen on rail'], true);
					add(limoCorpse);

					limoCorpseTwo = new BGSprite('gore/noooooo', -500, limoMetalPole.y, 0.4, 0.4, ['henchmen death'], true);
					add(limoCorpseTwo);

					grpLimoDancers = new FlxTypedGroup<BackgroundDancer>();
					add(grpLimoDancers);

					for (i in 0...5)
					{
						var dancer:BackgroundDancer = new BackgroundDancer((370 * i) + 170, bgLimo.y - 400);
						dancer.scrollFactor.set(0.4, 0.4);
						grpLimoDancers.add(dancer);
					}

					limoLight = new BGSprite('gore/coldHeartKiller', limoMetalPole.x - 180, limoMetalPole.y - 80, 0.4, 0.4);
					add(limoLight);

					grpLimoParticles = new FlxTypedGroup<BGSprite>();
					add(grpLimoParticles);

					//PRECACHE BLOOD
					var particle:BGSprite = new BGSprite('gore/stupidBlood', -400, -400, 0.4, 0.4, ['blood'], false);
					particle.alpha = 0.01;
					grpLimoParticles.add(particle);
					resetLimoKill();

					//PRECACHE SOUND
					precacheList.set('dancerdeath', 'sound');
				}

				limo = new BGSprite('limo/limoDrive', -120, 550, 1, 1, ['Limo stage'], true);

				fastCar = new BGSprite('limo/fastCarLol', -300, 160);
				fastCar.active = true;
				limoKillingState = 0;

			case 'mall': //Week 5 - Cocoa, Eggnog
				var bg:BGSprite = new BGSprite('christmas/bgWalls', -1000, -500, 0.2, 0.2);
				bg.setGraphicSize(Std.int(bg.width * 0.8));
				bg.updateHitbox();
				add(bg);

				if(!ClientPrefs.lowQuality) {
					upperBoppers = new BGSprite('christmas/upperBop', -240, -90, 0.33, 0.33, ['Upper Crowd Bob']);
					upperBoppers.setGraphicSize(Std.int(upperBoppers.width * 0.85));
					upperBoppers.updateHitbox();
					add(upperBoppers);

					var bgEscalator:BGSprite = new BGSprite('christmas/bgEscalator', -1100, -600, 0.3, 0.3);
					bgEscalator.setGraphicSize(Std.int(bgEscalator.width * 0.9));
					bgEscalator.updateHitbox();
					add(bgEscalator);
				}

				var tree:BGSprite = new BGSprite('christmas/christmasTree', 370, -250, 0.40, 0.40);
				add(tree);

				bottomBoppers = new BGSprite('christmas/bottomBop', -300, 140, 0.9, 0.9, ['Bottom Level Boppers Idle']);
				bottomBoppers.animation.addByPrefix('hey', 'Bottom Level Boppers HEY', 24, false);
				bottomBoppers.setGraphicSize(Std.int(bottomBoppers.width * 1));
				bottomBoppers.updateHitbox();
				add(bottomBoppers);

				var fgSnow:BGSprite = new BGSprite('christmas/fgSnow', -600, 700);
				add(fgSnow);

				santa = new BGSprite('christmas/santa', -840, 150, 1, 1, ['santa idle in fear']);
				add(santa);
				precacheList.set('Lights_Shut_off', 'sound');

			case 'mallEvil': //Week 5 - Winter Horrorland
				var bg:BGSprite = new BGSprite('christmas/evilBG', -400, -500, 0.2, 0.2);
				bg.setGraphicSize(Std.int(bg.width * 0.8));
				bg.updateHitbox();
				add(bg);

				var evilTree:BGSprite = new BGSprite('christmas/evilTree', 300, -300, 0.2, 0.2);
				add(evilTree);

				var evilSnow:BGSprite = new BGSprite('christmas/evilSnow', -200, 700);
				add(evilSnow);

			case 'school': //Week 6 - Senpai, Roses
				GameOverSubstate.deathSoundName = 'fnf_loss_sfx-pixel';
				GameOverSubstate.loopSoundName = 'gameOver-pixel';
				GameOverSubstate.endSoundName = 'gameOverEnd-pixel';
				GameOverSubstate.characterName = 'bf-pixel-dead';

				var bgSky:BGSprite = new BGSprite('weeb/weebSky', 0, 0, 0.1, 0.1);
				add(bgSky);
				bgSky.antialiasing = false;

				var repositionShit = -200;

				var bgSchool:BGSprite = new BGSprite('weeb/weebSchool', repositionShit, 0, 0.6, 0.90);
				add(bgSchool);
				bgSchool.antialiasing = false;

				var bgStreet:BGSprite = new BGSprite('weeb/weebStreet', repositionShit, 0, 0.95, 0.95);
				add(bgStreet);
				bgStreet.antialiasing = false;

				var widShit = Std.int(bgSky.width * 6);
				if(!ClientPrefs.lowQuality) {
					var fgTrees:BGSprite = new BGSprite('weeb/weebTreesBack', repositionShit + 170, 130, 0.9, 0.9);
					fgTrees.setGraphicSize(Std.int(widShit * 0.8));
					fgTrees.updateHitbox();
					add(fgTrees);
					fgTrees.antialiasing = false;
				}

				var bgTrees:FlxSprite = new FlxSprite(repositionShit - 380, -800);
				bgTrees.frames = Paths.getPackerAtlas('weeb/weebTrees');
				bgTrees.animation.add('treeLoop', [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18], 12);
				bgTrees.animation.play('treeLoop');
				bgTrees.scrollFactor.set(0.85, 0.85);
				add(bgTrees);
				bgTrees.antialiasing = false;

				if(!ClientPrefs.lowQuality) {
					var treeLeaves:BGSprite = new BGSprite('weeb/petals', repositionShit, -40, 0.85, 0.85, ['PETALS ALL'], true);
					treeLeaves.setGraphicSize(widShit);
					treeLeaves.updateHitbox();
					add(treeLeaves);
					treeLeaves.antialiasing = false;
				}

				bgSky.setGraphicSize(widShit);
				bgSchool.setGraphicSize(widShit);
				bgStreet.setGraphicSize(widShit);
				bgTrees.setGraphicSize(Std.int(widShit * 1.4));

				bgSky.updateHitbox();
				bgSchool.updateHitbox();
				bgStreet.updateHitbox();
				bgTrees.updateHitbox();

				if(!ClientPrefs.lowQuality) {
					bgGirls = new BackgroundGirls(-100, 190);
					bgGirls.scrollFactor.set(0.9, 0.9);

					bgGirls.setGraphicSize(Std.int(bgGirls.width * daPixelZoom));
					bgGirls.updateHitbox();
					add(bgGirls);
				}

			case 'schoolEvil': //Week 6 - Thorns
				GameOverSubstate.deathSoundName = 'fnf_loss_sfx-pixel';
				GameOverSubstate.loopSoundName = 'gameOver-pixel';
				GameOverSubstate.endSoundName = 'gameOverEnd-pixel';
				GameOverSubstate.characterName = 'bf-pixel-dead';

				/*if(!ClientPrefs.lowQuality) { //Does this even do something?
					var waveEffectBG = new FlxWaveEffect(FlxWaveMode.ALL, 2, -1, 3, 2);
					var waveEffectFG = new FlxWaveEffect(FlxWaveMode.ALL, 2, -1, 5, 2);
				}*/
				var posX = 400;
				var posY = 200;
				if(!ClientPrefs.lowQuality) {
					var bg:BGSprite = new BGSprite('weeb/animatedEvilSchool', posX, posY, 0.8, 0.9, ['background 2'], true);
					bg.scale.set(6, 6);
					bg.antialiasing = false;
					add(bg);

					bgGhouls = new BGSprite('weeb/bgGhouls', -100, 190, 0.9, 0.9, ['BG freaks glitch instance'], false);
					bgGhouls.setGraphicSize(Std.int(bgGhouls.width * daPixelZoom));
					bgGhouls.updateHitbox();
					bgGhouls.visible = false;
					bgGhouls.antialiasing = false;
					add(bgGhouls);
				} else {
					var bg:BGSprite = new BGSprite('weeb/animatedEvilSchool_low', posX, posY, 0.8, 0.9);
					bg.scale.set(6, 6);
					bg.antialiasing = false;
					add(bg);
				}

			case 'tank': //Week 7 - Ugh, Guns, Stress
				var sky:BGSprite = new BGSprite('tankSky', -400, -400, 0, 0);
				add(sky);

				if(!ClientPrefs.lowQuality)
				{
					var clouds:BGSprite = new BGSprite('tankClouds', FlxG.random.int(-700, -100), FlxG.random.int(-20, 20), 0.1, 0.1);
					clouds.active = true;
					clouds.velocity.x = FlxG.random.float(5, 15);
					add(clouds);

					var mountains:BGSprite = new BGSprite('tankMountains', -300, -20, 0.2, 0.2);
					mountains.setGraphicSize(Std.int(1.2 * mountains.width));
					mountains.updateHitbox();
					add(mountains);

					var buildings:BGSprite = new BGSprite('tankBuildings', -200, 0, 0.3, 0.3);
					buildings.setGraphicSize(Std.int(1.1 * buildings.width));
					buildings.updateHitbox();
					add(buildings);
				}

				var ruins:BGSprite = new BGSprite('tankRuins',-200,0,.35,.35);
				ruins.setGraphicSize(Std.int(1.1 * ruins.width));
				ruins.updateHitbox();
				add(ruins);

				if(!ClientPrefs.lowQuality)
				{
					var smokeLeft:BGSprite = new BGSprite('smokeLeft', -200, -100, 0.4, 0.4, ['SmokeBlurLeft'], true);
					add(smokeLeft);
					var smokeRight:BGSprite = new BGSprite('smokeRight', 1100, -100, 0.4, 0.4, ['SmokeRight'], true);
					add(smokeRight);

					tankWatchtower = new BGSprite('tankWatchtower', 100, 50, 0.5, 0.5, ['watchtower gradient color']);
					add(tankWatchtower);
				}

				tankGround = new BGSprite('tankRolling', 300, 300, 0.5, 0.5,['BG tank w lighting'], true);
				add(tankGround);

				tankmanRun = new FlxTypedGroup<TankmenBG>();
				add(tankmanRun);

				var ground:BGSprite = new BGSprite('tankGround', -420, -150);
				ground.setGraphicSize(Std.int(1.15 * ground.width));
				ground.updateHitbox();
				add(ground);
				moveTank();

				foregroundSprites = new FlxTypedGroup<BGSprite>();
				foregroundSprites.add(new BGSprite('tank0', -500, 650, 1.7, 1.5, ['fg']));
				if(!ClientPrefs.lowQuality) foregroundSprites.add(new BGSprite('tank1', -300, 750, 2, 0.2, ['fg']));
				foregroundSprites.add(new BGSprite('tank2', 450, 940, 1.5, 1.5, ['foreground']));
				if(!ClientPrefs.lowQuality) foregroundSprites.add(new BGSprite('tank4', 1300, 900, 1.5, 1.5, ['fg']));
				foregroundSprites.add(new BGSprite('tank5', 1620, 700, 1.5, 1.5, ['fg']));
				if(!ClientPrefs.lowQuality) foregroundSprites.add(new BGSprite('tank3', 1300, 1200, 3.5, 2.5, ['fg']));
		}

		switch(Paths.formatToSongPath(SONG.song))
		{
			case 'stress':
				GameOverSubstate.characterName = 'bf-holding-gf-dead';
		}

		if(isPixelStage) {
			introSoundsSuffix = '-pixel';
		}

		// Match the sample Lua script behavior for these songs.
		if (SONG != null && SONG.song != null)
		{
			if (SONG.song == 'Phantasm')
			{
				camMoveBfOfsX = 100;
			}
			else if (SONG.song == 'Leak ma Balls')
			{
				camMoveEnabled = false;
			}
		}

		add(gfGroup); //Needed for blammed lights

		// Shitty layering but whatev it works LOL
		if (curStage == 'limo')
			add(limo);

		add(dadGroup);
		add(boyfriendGroup);

		switch(curStage)
		{
			case 'spooky':
				add(halloweenWhite);
			case 'tank':
				add(foregroundSprites);
		}

		#if LUA_ALLOWED
		luaDebugGroup = new FlxTypedGroup<DebugLuaText>();
		luaDebugGroup.cameras = [camOther];
		add(luaDebugGroup);
		#end

		// "GLOBAL" SCRIPTS
		#if LUA_ALLOWED
		var filesPushed:Array<String> = [];
		var foldersToCheck:Array<String> = [Paths.getPreloadPath('scripts/')];

		#if MODS_ALLOWED
		foldersToCheck.insert(0, Paths.mods('scripts/'));
		if(Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Paths.currentModDirectory + '/scripts/'));

		for(mod in Paths.getGlobalMods())
			foldersToCheck.insert(0, Paths.mods(mod + '/scripts/'));
		#end

		for (folder in foldersToCheck)
		{
			if(FileSystem.exists(folder))
			{
				for (file in FileSystem.readDirectory(folder))
				{
					if(file.endsWith('.lua') && !filesPushed.contains(file))
					{
						luaArray.push(new FunkinLua(folder + file));
						filesPushed.push(file);
					}
				}
			}
		}
		#end

		// STAGE SCRIPTS
		#if (MODS_ALLOWED && LUA_ALLOWED)
		startLuasOnFolder('stages/' + curStage + '.lua');
		#end

		var gfVersion:String = SONG.gfVersion;
		if(gfVersion == null || gfVersion.length < 1)
		{
			switch (curStage)
			{
				case 'limo':
					gfVersion = 'gf-car';
				case 'mall' | 'mallEvil':
					gfVersion = 'gf-christmas';
				case 'school' | 'schoolEvil':
					gfVersion = 'gf-pixel';
				case 'tank':
					gfVersion = 'gf-tankmen';
				default:
					gfVersion = 'gf';
			}

			switch(Paths.formatToSongPath(SONG.song))
			{
				case 'stress':
					gfVersion = 'pico-speaker';
			}
			SONG.gfVersion = gfVersion; //Fix for the Chart Editor
		}

		if (!stageData.hide_girlfriend)
		{
			gf = new Character(0, 0, gfVersion);
			startCharacterPos(gf);
			gf.scrollFactor.set(0.9, 0.9);
			gfGroup.add(gf);
			startCharacterLua(gf.curCharacter);

			if(gfVersion == 'pico-speaker')
			{
				if(!ClientPrefs.lowQuality)
				{
					var firstTank:TankmenBG = new TankmenBG(20, 500, true);
					firstTank.resetShit(20, 600, true);
					firstTank.strumTime = 10;
					tankmanRun.add(firstTank);

					for (i in 0...TankmenBG.animationNotes.length)
					{
						if(FlxG.random.bool(16)) {
							var tankBih = tankmanRun.recycle(TankmenBG);
							tankBih.strumTime = TankmenBG.animationNotes[i][0];
							tankBih.resetShit(500, 200 + FlxG.random.int(50, 100), TankmenBG.animationNotes[i][1] < 2);
							tankmanRun.add(tankBih);
						}
					}
				}
			}
		}

		dad = new Character(0, 0, SONG.player2);
		startCharacterPos(dad, true);
		dadGroup.add(dad);
		startCharacterLua(dad.curCharacter);
		if (stageData != null && stageData.hide_opponent == true)
		{
			dad.visible = false;
			dadGroup.visible = false;
		}

		boyfriend = new Boyfriend(0, 0, SONG.player1);
		startCharacterPos(boyfriend);
		if (Paths.formatToSongPath(curStage) == 'exploration-walk')
		{
			boyfriend.scrollFactor.set(0.9, 0.9);
		}
		boyfriendGroup.add(boyfriend);
		startCharacterLua(boyfriend.curCharacter);
		// (Removed a song-specific boyfriend flip special-case.)

		#if (!flash && sys)
		applyCharacterShadows();
		#end

		if (curStage == 'cobble-creek')
		{
			// Keep characters locked to the foreground parallax depth.
			boyfriendGroup.scrollFactor.set(0.9, 0.9);
			dadGroup.scrollFactor.set(0.9, 0.9);
			gfGroup.scrollFactor.set(0.9, 0.9);

			boyfriend.scrollFactor.set(0.9, 0.9);
			dad.scrollFactor.set(0.9, 0.9);
			if (gf != null) gf.scrollFactor.set(0.9, 0.9);
		}

		var camPos:FlxPoint = new FlxPoint(girlfriendCameraOffset[0], girlfriendCameraOffset[1]);
		if(gf != null)
		{
			camPos.x += gf.getGraphicMidpoint().x + gf.cameraPosition[0];
			camPos.y += gf.getGraphicMidpoint().y + gf.cameraPosition[1];
		}

		if(dad.curCharacter.startsWith('gf')) {
			dad.setPosition(GF_X, GF_Y);
			if(gf != null)
				gf.visible = false;
		}

		switch(curStage)
		{
			case 'limo':
				resetFastCar();
				// addBehindGF(fastCar); // Unknown identifier removed

			case 'schoolEvil':
				var evilTrail = new FlxTrail(dad, null, 4, 24, 0.3, 0.069); //nice
				// addBehindDad(evilTrail); // Unknown identifier removed
		}

		//XT: Dialogue autoload
		dialogueJson = null; //
		dialogueEndJson = null; //

		trace('Data Folder: $curFolder');
		dialogueJson = loadPsychDialogue(curFolder);
		dialogueEndJson = loadPsychDialogue(curFolder, '-end');
		
		/*var file:String = Paths.json(songName + '/dialogue'); //Checks for json/Psych Engine dialogue
		if (OpenFlAssets.exists(file)) {
			dialogueJson = DialogueBoxPsych.parseDialogue(file);
		}*/
		//

		var file:String = Paths.txt(songName + '/' + songName + 'Dialogue'); //Checks for vanilla/Senpai dialogue
		if (OpenFlAssets.exists(file)) {
			dialogue = CoolUtil.coolTextFile(file);
		}
		var doof:DialogueBox = new DialogueBox(false, dialogue);
		// doof.x += 70;
		// doof.y = FlxG.height * 0.5;
		doof.scrollFactor.set();
		doof.finishThing = startCountdown;
		// doof.nextDialogueThing = startNextDialogue; // Unknown identifier removed
		// doof.skipDialogueThing = skipDialogue; // Unknown identifier removed

		Conductor.songPosition = -5000 / Conductor.songPosition;

		strumLine = new FlxSprite(STRUM_X, 50).makeGraphic(FlxG.width, 10);
		if(ClientPrefs.downScroll) strumLine.y = FlxG.height - 150;
		strumLine.scrollFactor.set();

		var showTime:Bool = (ClientPrefs.timeBarType != 'Disabled');
		timeTxt = new FlxText(STRUM_X + (FlxG.width / 2) - 248, 19 + TIMEBAR_Y_OFFSET, 400, "", INGAME_TIME_TEXT_SIZE);
		timeTxt.setFormat(Paths.font("vcr.ttf"), INGAME_TIME_TEXT_SIZE, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		timeTxt.scrollFactor.set();
		timeTxt.alpha = 0;
		timeTxt.borderSize = 2;
		timeTxt.visible = showTime;
		timeTxt.y = 19 + TIMEBAR_Y_OFFSET;

		if(ClientPrefs.timeBarType == 'Song Name')
		{
			timeTxt.text = SONG.song;
		}
		updateTime = showTime;

		timeBarBG = new AttachedSprite('timeBar');
		timeBarBG.x = timeTxt.x;
		timeBarBG.y = timeTxt.y + (timeTxt.height / 4);
		timeBarBG.scrollFactor.set();
		timeBarBG.alpha = 0;
		timeBarBG.visible = false;
		timeBarBG.color = FlxColor.BLACK;
		timeBarBG.xAdd = -4;
		timeBarBG.yAdd = -4;
		add(timeBarBG);

		timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
			'songPercent', 0, 1);
		timeBar.scrollFactor.set();
		timeBar.createFilledBar(0xFF000000, 0xFFFFFFFF);
		timeBar.numDivisions = 800; //How much lag this causes?? Should i tone it down to idk, 400 or 200?
		timeBar.alpha = 0;
		timeBar.visible = showTime;
		add(timeBar);
		add(timeTxt);
		timeBarBG.sprTracker = timeBar;

		strumLineNotes = new FlxTypedGroup<StrumNote>();
		add(strumLineNotes);
		add(grpNoteSplashes);

		if(ClientPrefs.timeBarType == 'Song Name')
		{
			timeTxt.size = INGAME_TIME_SONGNAME_SIZE;
			timeTxt.y += 4;
		}

		var splash:NoteSplash = new NoteSplash(100, 100, 0);
		grpNoteSplashes.add(splash);
		splash.alpha = 0.0;

		opponentStrums = new FlxTypedGroup<StrumNote>();
		playerStrums = new FlxTypedGroup<StrumNote>();

		// startCountdown();

		generateSong(SONG.song);
		if (songLoadFailed) return;

		// After all characters being loaded, it makes then invisible 0.01s later so that the player won't freeze when you change characters
		// add(strumLine);

		camFollow = new FlxPoint();
		camFollowPos = new FlxObject(0, 0, 1, 1);

		snapCamFollowToPos(camPos.x, camPos.y);
		if (prevCamFollow != null)
		{
			camFollow = prevCamFollow;
			prevCamFollow = null;
		}
		if (prevCamFollowPos != null)
		{
			camFollowPos = prevCamFollowPos;
			prevCamFollowPos = null;
		}
		add(camFollowPos);

		FlxG.camera.follow(camFollowPos, LOCKON, 1);
		// FlxG.camera.setScrollBounds(0, FlxG.width, 0, FlxG.height);
		FlxG.camera.zoom = defaultCamZoom;
		FlxG.camera.focusOn(camFollow);

		if (curStage == 'cobble-creek')
		{
			cobbleIntroBaseZoom = defaultCamZoom;
			cobbleIntroPrepared = false;
			cobbleBarsOpened = false;
			cobbleStep112Triggered = false;
			if (cobbleCineTopBar != null) cobbleCineTopBar.y = -cobbleCineTopBar.height;
			if (cobbleCineBottomBar != null) cobbleCineBottomBar.y = FlxG.height;
		}
		else
		{
			if (cobbleCineTopBar != null) cobbleCineTopBar.y = -cobbleCineTopBar.height;
			if (cobbleCineBottomBar != null) cobbleCineBottomBar.y = FlxG.height;
		}

		FlxG.worldBounds.set(0, 0, FlxG.width, FlxG.height);

		FlxG.fixedTimestep = false;
		moveCameraSection();
		initMechiCamBasePositions();

		healthBarBG = new AttachedSprite('healthBar');
		healthBarBG.y = FlxG.height * 0.89;
		healthBarBG.screenCenter(X);
		healthBarBG.scrollFactor.set();
		healthBarBG.visible = !ClientPrefs.hideHud;
		healthBarBG.xAdd = -4;
		healthBarBG.yAdd = -4;
		add(healthBarBG);
		if(ClientPrefs.downScroll) healthBarBG.y = 0.11 * FlxG.height;

		healthBar = new FlxBar(healthBarBG.x + 4, healthBarBG.y + 4, RIGHT_TO_LEFT, Std.int(healthBarBG.width - 8), Std.int(healthBarBG.height - 8), this,
			'health', 0, 2);
		healthBar.scrollFactor.set();
		// healthBar
		healthBar.visible = !ClientPrefs.hideHud;
		healthBar.alpha = ClientPrefs.healthBarAlpha;
		add(healthBar);
		healthBarBG.sprTracker = healthBar;

		iconP1 = new HealthIcon(boyfriend.healthIcon, true);
		iconP1.y = healthBar.y - 75;
		iconP1.visible = !ClientPrefs.hideHud;
		iconP1.alpha = ClientPrefs.healthBarAlpha;
		add(iconP1);

		iconP2 = new HealthIcon(dad.healthIcon, false);
		iconP2.y = healthBar.y - 75;
		iconP2.visible = !ClientPrefs.hideHud;
		iconP2.alpha = ClientPrefs.healthBarAlpha;
		add(iconP2);
		reloadHealthBarColors();

		// --- Replace default health bar with square bar ---
		// Keep healthBar/healthBarBG alive for scripts, but hide them visually.
		healthBar.visible = false;
		healthBarBG.visible = false;
		healthBar.alpha = 0;
		healthBarBG.alpha = 0;

		// Clear any previous heart bar sprites (safety on state reload)
		for (spr in mcHpSquares) if (spr != null) { remove(spr, true); spr.destroy(); }
		for (spr in mcHpSquaresBg) if (spr != null) { remove(spr, true); spr.destroy(); }
		for (spr in mcHpSquaresBorder) if (spr != null) { remove(spr, true); spr.destroy(); }
		for (spr in mcHpSquaresBlink) if (spr != null) { remove(spr, true); spr.destroy(); }
		mcHpSquares.resize(0);
		mcHpSquaresBg.resize(0);
		mcHpSquaresBorder.resize(0);
		mcHpSquaresBlink.resize(0);
		mcHpHeartState.resize(0);
		mcHpBaseX.resize(0);
		mcHpBaseY.resize(0);

		var heartEmptyGraphic:FlxGraphic = null;
		var heartHalfGraphic:FlxGraphic = null;
		var heartFullGraphic:FlxGraphic = null;
		if (MC_HP_USE_PIXEL_HEARTS) {
			heartEmptyGraphic = FlxGraphic.fromBitmapData(mcHpMakePixelHeartBitmap(false));
			heartFullGraphic = FlxGraphic.fromBitmapData(mcHpMakePixelHeartBitmap(true));
		} else {
			heartEmptyGraphic = Paths.image('Hearts/Normal/heart_empty');
			heartHalfGraphic = Paths.image('Hearts/Normal/heart_half');
			heartFullGraphic = Paths.image('Hearts/Normal/heart_full');
		}

		// Use the actual heart sprite size so spacing matches the art.
		var rawHeartW:Int = MC_HP_SQUARE_SIZE;
		var rawHeartH:Int = MC_HP_SQUARE_SIZE;
		if (!MC_HP_USE_PIXEL_HEARTS && heartEmptyGraphic != null) {
			rawHeartW = heartEmptyGraphic.width;
			rawHeartH = heartEmptyGraphic.height;
		}
		var squareDrawW:Float = rawHeartW * MC_HP_SCALE;
		var squareDrawH:Float = rawHeartH * MC_HP_SCALE;
		var spacingDraw:Float = MC_HP_SPACING; // keep a true 1px gap even when scaled
		var totalW:Float = (MC_HP_SQUARES * squareDrawW) + ((MC_HP_SQUARES - 1) * spacingDraw);
		mcHpLayoutSquareDrawW = squareDrawW;
		mcHpLayoutSquareDrawH = squareDrawH;
		mcHpLayoutSpacingDraw = spacingDraw;
		mcHpLayoutTotalW = totalW;
		// Pixel-snap positions so scaled pixel art doesn't look uneven.
		// Center on screen so larger hearts don't get constrained by the old healthBarBG width.
		var baseX:Float = Math.round((FlxG.width - totalW) * 0.5);
		var baseY:Float = Math.round(healthBarBG.y + (healthBarBG.height - squareDrawH) / 2);
		var barAlpha:Float = ClientPrefs.healthBarAlpha;
		// Cache for update loop (avoid repeated lookups).
		mcHpHeartEmptyGraphic = heartEmptyGraphic;
		mcHpHeartHalfGraphic = heartHalfGraphic;
		mcHpHeartFullGraphic = heartFullGraphic;
		mcHpHeartBlink1Graphic = Paths.image('Hearts/Normal/heart blink1');
		mcHpHeartBlink2Graphic = Paths.image('Hearts/Normal/heart blink2');

		var innerSize:Int = MC_HP_SQUARE_SIZE;
		var insetDraw:Float = 0;
		var heartNudgeX:Float = MC_HP_USE_PIXEL_HEARTS ? MC_HP_PIXEL_HEART_NUDGE_X : 0;
		for (i in 0...MC_HP_SQUARES) {
			var xPos:Float = Math.round(baseX + i * (squareDrawW + spacingDraw));
			var yPos:Float = baseY;
			mcHpBaseX.push(xPos);
			mcHpBaseY.push(yPos);

			var bg = new FlxSprite(xPos + insetDraw + heartNudgeX, yPos + insetDraw);
			bg.loadGraphic(heartEmptyGraphic);
			bg.antialiasing = false;
			bg.scale.set(MC_HP_SCALE, MC_HP_SCALE);
			bg.updateHitbox();
			bg.scrollFactor.set(0, 0);
			bg.cameras = [camHUD];
			bg.alpha = barAlpha;
			add(bg);
			mcHpSquaresBg.push(bg);

			// Blink layer goes BETWEEN empty background and red fill.
			// This keeps the red overlay visually on top (Minecraft-like).
			var blink = new FlxSprite(xPos + insetDraw + heartNudgeX, yPos + insetDraw);
			blink.loadGraphic(mcHpHeartBlink1Graphic);
			blink.antialiasing = false;
			blink.scale.set(MC_HP_SCALE, MC_HP_SCALE);
			blink.updateHitbox();
			blink.scrollFactor.set(0, 0);
			blink.cameras = [camHUD];
			blink.blend = BlendMode.ADD;
			blink.alpha = barAlpha;
			blink.visible = false;
			add(blink);
			mcHpSquaresBlink.push(blink);

			// Red fill overlay
			var fg = new FlxSprite(xPos + insetDraw + heartNudgeX, yPos + insetDraw);
			fg.loadGraphic(heartFullGraphic);
			fg.antialiasing = false;
			fg.scale.set(MC_HP_SCALE, MC_HP_SCALE);
			fg.updateHitbox();
			fg.scrollFactor.set(0, 0);
			fg.cameras = [camHUD];
			fg.alpha = barAlpha;
			if (MC_HP_USE_PIXEL_HEARTS) fg.clipRect = new FlxRect(0, 0, innerSize, innerSize);
			add(fg);
			mcHpSquares.push(fg);

			mcHpHeartState.push(-1);
			mcHpHeartBlinkTime.push(-1);
			mcHpHeartBlinkTarget.push(2);
		}
		// Initialize previous health halves so we don't flash on spawn.
		mcHpPrevHalves = Math.round(FlxMath.bound(health, 0, 2) * 10);

		// Put icons on the sides of the bar: opponent left, player right (lock by center so scale changes won't shift)
		mcHpIconP2CenterX = baseX - MC_HP_ICON_PAD - (iconP2.width * 0.5);
		mcHpIconP1CenterX = baseX + totalW + MC_HP_ICON_PAD + (iconP1.width * 0.5);
		mcHpIconP2CenterY = baseY + (squareDrawH * 0.5);
		mcHpIconP1CenterY = baseY + (squareDrawH * 0.5);
		mcHpIconsLocked = true;
		// Center based on the rendered graphic (accounts for offset), not just the hitbox.
		// Flixel positions the pivot at (x - offset + origin), independent of scale.
		// So to keep bumps centered, lock using center + offset - origin (no origin*scale).
		iconP2.x = mcHpIconP2CenterX + iconP2.offset.x - iconP2.origin.x;
		iconP1.x = mcHpIconP1CenterX + iconP1.offset.x - iconP1.origin.x;
		iconP2.y = mcHpIconP2CenterY + iconP2.offset.y - iconP2.origin.y;
		iconP1.y = mcHpIconP1CenterY + iconP1.offset.y - iconP1.origin.y;
		// --- End replace default health bar ---

		scoreTxt = new FlxText(0, healthBarBG.y + 44, FlxG.width, "", INGAME_SCORE_TEXT_SIZE);
		scoreTxt.setFormat(Paths.font("vcr.ttf"), INGAME_SCORE_TEXT_SIZE, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreTxt.scrollFactor.set();
		scoreTxt.borderSize = 1.25;
		scoreTxt.visible = !ClientPrefs.hideHud && !cpuControlled; //XT: Botplay
		add(scoreTxt);

		botplayTxt = new FlxText(400, timeBarBG.y + INGAME_BOTPLAY_Y_BELOW, FlxG.width - 800, "pussy mode ON", INGAME_BOTPLAY_TEXT_SIZE);
		botplayTxt.setFormat(Paths.font("vcr.ttf"), INGAME_BOTPLAY_TEXT_SIZE, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		botplayTxt.scrollFactor.set();
		botplayTxt.borderSize = 1.25;
		botplayTxt.visible = false; //cpuControlled; //XT: Botplay
		add(botplayTxt);
		if(ClientPrefs.downScroll) {
			botplayTxt.y = timeBarBG.y - INGAME_BOTPLAY_Y_ABOVE;
		}

		   // Remove old single FlxText
		   // Create colored FlxText objects for each label/value
		   var scoreboardX = FlxG.width - 196;
		   var scoreboardTitle = new FlxText(scoreboardX, FlxG.height / 2 - 90, 0, "Score", INGAME_SCOREBOARD_TITLE_SIZE);
		   scoreboardTitle.setFormat(Paths.font("vcr.ttf"), INGAME_SCOREBOARD_TITLE_SIZE, FlxColor.WHITE, LEFT, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
		   scoreboardTitle.scrollFactor.set();
		   scoreboardTitle.borderSize = 0;
		   scoreboardTitle.visible = !ClientPrefs.hideHud && !cpuControlled;
		   scoreboardTitle.cameras = [camHUD];
		   var noteLayerIndex = members.indexOf(notes);
		   if (noteLayerIndex >= 0) insert(noteLayerIndex, scoreboardTitle);
		   else add(scoreboardTitle);

		   var breakdownY = FlxG.height / 2 - 60;
		   var breakdownX = scoreboardX;
		   var breakdownSize = INGAME_BREAKDOWN_TEXT_SIZE;
		   var breakdownRowSpacing = INGAME_BREAKDOWN_ROW_SPACING;
		   var labelNames = ["Score", "Combo", "Max Combo", "Misses"];
		   // Add a semi-transparent black background
		   var scoreboardBG = new FlxSprite(breakdownX - 8, breakdownY - 32).makeGraphic(178, 42 + labelNames.length * breakdownRowSpacing + 8, FlxColor.BLACK);
		   scoreboardBG.alpha = 0.5;
		   scoreboardBG.scrollFactor.set();
		   scoreboardBG.visible = !ClientPrefs.hideHud && !cpuControlled;
		   scoreboardBG.cameras = [camHUD];
		   insert(members.indexOf(scoreboardTitle), scoreboardBG); // Put BG behind title/labels

		   scoreBreakdownLabels = [];
		   scoreBreakdownValues = [];
		   var customRed = FlxColor.fromRGB(255, 85, 85);
		   for (i in 0...labelNames.length) {
			   var label = new FlxText(breakdownX, breakdownY + i * breakdownRowSpacing, 0, labelNames[i], breakdownSize);
			   label.setFormat(Paths.font("vcr.ttf"), breakdownSize, FlxColor.WHITE, LEFT, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
			   label.color = FlxColor.WHITE;
			   label.scrollFactor.set();
			   label.borderSize = 0;
			   label.visible = !ClientPrefs.hideHud && !cpuControlled;
			   label.cameras = [camHUD];
			   noteLayerIndex = members.indexOf(notes);
			   if (noteLayerIndex >= 0) insert(noteLayerIndex, label);
			   else add(label);
			   scoreBreakdownLabels.push(label);
			   var value = new FlxText(breakdownX + 102, label.y, 70, "0", breakdownSize);
			   value.setFormat(Paths.font("vcr.ttf"), breakdownSize, customRed, RIGHT, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
			   value.scrollFactor.set();
			   value.borderSize = 0;
			   value.visible = !ClientPrefs.hideHud && !cpuControlled;
			   value.cameras = [camHUD];
			   noteLayerIndex = members.indexOf(notes);
			   if (noteLayerIndex >= 0) insert(noteLayerIndex, value);
			   else add(value);
			   scoreBreakdownValues.push(value);
		   }

		strumLineNotes.cameras = [camHUD];
		grpNoteSplashes.cameras = [camHUD];
		notes.cameras = [camHUD];
		healthBar.cameras = [camHUD];
		healthBarBG.cameras = [camHUD];
		iconP1.cameras = [camHUD];
		iconP2.cameras = [camHUD];
		scoreTxt.cameras = [camHUD];
		botplayTxt.cameras = [camHUD];
		// Hide default time bar and background (we replace it below)
		timeBar.visible = false;
		timeBarBG.visible = false;
		timeTxt.visible = false;

		// Create the Minecraft-style time bar only if enabled.
		if (ClientPrefs.timeBarType != 'Disabled')
		{
			// Load the assets from: assets/shared/images/time bar assets/
			var emptyGraphic = Paths.image('time bar assets/empty', 'shared');
			var fullGraphic = Paths.image('time bar assets/full', 'shared');

			// Place the bar at the top center of the screen (fixed position regardless of scroll).
			var rawW:Int = (emptyGraphic != null) ? emptyGraphic.width : 384;
			var rawH:Int = (emptyGraphic != null) ? emptyGraphic.height : 24;
			var barWidth:Int = Std.int(Math.round(rawW * MC_TIMEBAR_SCALE));
			var barHeight:Int = Std.int(Math.round(rawH * MC_TIMEBAR_SCALE));
			var barX:Int = Std.int(Math.round((FlxG.width - barWidth) * 0.5));
			var barY:Int = 40 + TIMEBAR_Y_OFFSET;

			// Bar background (empty)
			mcTimeBarBG = new FlxSprite(barX, barY);
			mcTimeBarBG.loadGraphic(emptyGraphic);
			mcTimeBarBG.scale.set(MC_TIMEBAR_SCALE, MC_TIMEBAR_SCALE);
			mcTimeBarBG.updateHitbox();
			mcTimeBarBG.antialiasing = false;
			mcTimeBarBG.cameras = [camHUD];
			mcTimeBarBG.alpha = ClientPrefs.healthBarAlpha;
			mcTimeBarBG.visible = !ClientPrefs.hideHud;
			add(mcTimeBarBG);

			// Fill (full) - we clip it each frame to represent progress
			mcTimeBar = new FlxSprite(barX, barY);
			mcTimeBar.loadGraphic(fullGraphic);
			mcTimeBar.scale.set(MC_TIMEBAR_SCALE, MC_TIMEBAR_SCALE);
			mcTimeBar.updateHitbox();
			mcTimeBar.antialiasing = false;
			mcTimeBar.cameras = [camHUD];
			mcTimeBar.alpha = ClientPrefs.healthBarAlpha;
			mcTimeBar.visible = !ClientPrefs.hideHud;
			mcTimeBar.clipRect = new FlxRect(0, 0, 0, mcTimeBar.frameHeight);
			add(mcTimeBar);

			// Rail removed by request.
			mcTimeBarOutline = null;


			// Bossbar-style text above the bar
			var mcSongTimeTxt = new FlxText(barX, barY - MC_TIMEBAR_TEXT_SIZE - 1, barWidth, "", MC_TIMEBAR_TEXT_SIZE);
			mcSongTimeTxt.setFormat(Paths.font("vcr.ttf"), MC_TIMEBAR_TEXT_SIZE, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			mcSongTimeTxt.antialiasing = false;
			mcSongTimeTxt.cameras = [camHUD];
			mcSongTimeTxt.alpha = ClientPrefs.healthBarAlpha;
			mcSongTimeTxt.visible = !ClientPrefs.hideHud;
			add(mcSongTimeTxt);
			this.songTimeTxt = mcSongTimeTxt;
			updateMcTimeBarLayout();
		}

		// Minecraft XP bar (between hearts and hotbar)
		if (mcXpBarBG != null) { remove(mcXpBarBG, true); mcXpBarBG.destroy(); }
		if (mcXpBarFill != null) { remove(mcXpBarFill, true); mcXpBarFill.destroy(); }
		if (mcXpText != null) { remove(mcXpText, true); mcXpText.destroy(); }
		mcXpBarBG = new FlxSprite();
		mcXpBarBG.loadGraphic(Paths.image('MChudelements/XPBarEmpty', 'shared'));
		mcXpBarBG.antialiasing = false;
		mcXpBarBG.scale.set(MC_XP_SCALE, MC_XP_SCALE);
		mcXpBarBG.updateHitbox();
		mcXpBarBG.scrollFactor.set(0, 0);
		mcXpBarBG.cameras = [camHUD];
		mcXpBarBG.alpha = ClientPrefs.healthBarAlpha;
		add(mcXpBarBG);

		mcXpBarFill = new FlxSprite();
		mcXpBarFill.loadGraphic(Paths.image('MChudelements/XPBarFullColored', 'shared'));
		mcXpBarFill.antialiasing = false;
		mcXpBarFill.scale.set(MC_XP_SCALE, MC_XP_SCALE);
		mcXpBarFill.updateHitbox();
		mcXpBarFill.scrollFactor.set(0, 0);
		mcXpBarFill.cameras = [camHUD];
		mcXpBarFill.alpha = ClientPrefs.healthBarAlpha;
		mcXpBarFill.color = MC_XP_TINT;
		mcXpBarFill.clipRect = new FlxRect(0, 0, 0, mcXpBarFill.frameHeight);
		add(mcXpBarFill);

		mcXpText = new FlxText(0, 0, 0, '20 / ' + MC_USE_METER_MAX, INGAME_XP_TEXT_SIZE);
		mcXpText.setFormat(Paths.font('vcr.ttf'), INGAME_XP_TEXT_SIZE, MC_XP_TINT, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		mcXpText.borderSize = 2.5;
		mcXpText.scrollFactor.set(0, 0);
		mcXpText.cameras = [camHUD];
		mcXpText.alpha = ClientPrefs.healthBarAlpha;
		add(mcXpText);

		// Minecraft hotbar: remove old bottom-center version (we use the vertical one instead)
		if (mcHotbar != null) { remove(mcHotbar, true); mcHotbar.destroy(); }
		if (mcHotbarSelector != null) { remove(mcHotbarSelector, true); mcHotbarSelector.destroy(); }
		if (mcHotbarVert != null) { remove(mcHotbarVert, true); mcHotbarVert.destroy(); }
		if (mcHotbarSelectorVert != null) { remove(mcHotbarSelectorVert, true); mcHotbarSelectorVert.destroy(); }
		mcHotbar = null;
		mcHotbarSelector = null;

		// Vertical copy (middle-left)
		mcHotbarVert = new FlxSprite();
		mcHotbarVert.loadGraphic(Paths.image('MCHUD/hotbar', 'shared'));
		mcHotbarVert.antialiasing = false;
		mcHotbarVert.scale.set(MC_HOTBAR_VERT_SCALE, MC_HOTBAR_VERT_SCALE);
		mcHotbarVert.updateHitbox();
		mcHotbarVert.scrollFactor.set(0, 0);
		mcHotbarVert.cameras = [camHUD];
		mcHotbarVert.alpha = ClientPrefs.healthBarAlpha;
		mcHotbarVert.angle = -90;
		mcHotbarVert.origin.set(0, 0);
		mcHotbarVert.offset.set(0, 0);
		add(mcHotbarVert);

		mcHotbarSelectorVert = new FlxSprite();
		mcHotbarSelectorVert.loadGraphic(Paths.image('MCHUD/selectedItem', 'shared'));
		mcHotbarSelectorVert.antialiasing = false;
		mcHotbarSelectorVert.scale.set(MC_HOTBAR_VERT_SCALE, MC_HOTBAR_VERT_SCALE);
		mcHotbarSelectorVert.updateHitbox();
		mcHotbarSelectorVert.scrollFactor.set(0, 0);
		mcHotbarSelectorVert.cameras = [camHUD];
		mcHotbarSelectorVert.alpha = ClientPrefs.healthBarAlpha;
		mcHotbarSelectorVert.angle = -90;
		mcHotbarSelectorVert.origin.set(0, 0);
		mcHotbarSelectorVert.offset.set(0, 0);
		add(mcHotbarSelectorVert);
		updateMcMinecraftHudLayout();

		// Damage/low-health vignette overlays (shared/images/RedVG + RedVG2) - draw on top of HUD
		if (mcRedVGLow != null) { remove(mcRedVGLow, true); mcRedVGLow.destroy(); }
		if (mcRedVGFlash != null) { remove(mcRedVGFlash, true); mcRedVGFlash.destroy(); }
		mcRedVGLowBaseAlpha = 0;
		mcRedVGLowTime = 0;

		mcRedVGLow = new FlxSprite(0, 0);
		var redLowGraphic = Paths.image('RedVG2', 'shared');
		if (redLowGraphic != null) {
			mcRedVGLow.loadGraphic(redLowGraphic);
			mcRedVGLow.scrollFactor.set(0, 0);
			mcRedVGLow.cameras = [camHUD];
			mcRedVGLow.antialiasing = ClientPrefs.globalAntialiasing;
			mcRedVGLow.alpha = 0;
			mcRedVGLow.visible = false;
			add(mcRedVGLow);
		} else {
			mcRedVGLow.destroy();
			mcRedVGLow = null;
		}

		mcRedVGFlash = new FlxSprite(0, 0);
		var redFlashGraphic = Paths.image('RedVG', 'shared');
		if (redFlashGraphic != null) {
			mcRedVGFlash.loadGraphic(redFlashGraphic);
			mcRedVGFlash.scrollFactor.set(0, 0);
			mcRedVGFlash.cameras = [camHUD];
			mcRedVGFlash.antialiasing = ClientPrefs.globalAntialiasing;
			mcRedVGFlash.alpha = 0;
			mcRedVGFlash.visible = false;
			add(mcRedVGFlash);
		} else {
			mcRedVGFlash.destroy();
			mcRedVGFlash = null;
		}
		updateMcVignetteLayout();

		doof.cameras = [camHUD];

		// if (SONG.song == 'South')
		// FlxG.camera.alpha = 0.7;
		// UI_camera.zoom = 1;

		// cameras = [FlxG.cameras.list[1]];
		startingSong = true;
		
		#if LUA_ALLOWED
			for (notetype in noteTypeMap.keys())
			{
				startLuasOnFolder('custom_notetypes/' + notetype + '.lua');
			}
			#end
			noteTypeMap.clear();
			noteTypeMap = null;

		if(eventNotes.length > 1)
		{
			for (event in eventNotes) event.strumTime -= eventNoteEarlyTrigger(event);
			eventNotes.sort(sortByTime);
		}

		// SONG SPECIFIC SCRIPTS
		#if LUA_ALLOWED
		var filesPushed:Array<String> = [];
		var foldersToCheck:Array<String> = [Paths.getPreloadPath('data/' + Paths.formatToSongPath(SONG.song) + '/')];

		#if MODS_ALLOWED
		foldersToCheck.insert(0, Paths.mods('data/' + Paths.formatToSongPath(SONG.song) + '/'));
		if(Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Paths.currentModDirectory + '/data/' + Paths.formatToSongPath(SONG.song) + '/'));

		for(mod in Paths.getGlobalMods())
			foldersToCheck.insert(0, Paths.mods(mod + '/data/' + Paths.formatToSongPath(SONG.song) + '/' ));// using push instead of insert because these should run after everything else
		#end

		for (folder in foldersToCheck)
		{
			if(FileSystem.exists(folder))
			{
				for (file in FileSystem.readDirectory(folder))
				{
					if(file.endsWith('.lua') && !filesPushed.contains(file))
					{
						luaArray.push(new FunkinLua(folder + file));
						filesPushed.push(file);
					}
				}
			}
		}
		#end

		var songIdForCutscene:String = (SONG != null && SONG.song != null && SONG.song.length > 0) ? SONG.song : curSong;
		var daSong:String = Paths.formatToSongPath(songIdForCutscene);
		if (isStoryMode && !seenCutscene)
		{
			#if VIDEOS_ALLOWED
			inline function videoKeyExists(key:String):Bool
			{
				var path:String = Paths.video(key);
				#if sys
				return FileSystem.exists(path);
				#else
				return OpenFlAssets.exists(path);
				#end
			}
			// Auto-play a cutscene video if one exists for this song.
			// Supports classic names ("song cutscene", "songCutscene") plus
			// underscore variants like "song_cutscene".
			var cutsceneKeys:Array<String> = [];
			inline function addCutsceneKey(key:String):Void
			{
				if (key == null) return;
				var trimmed:String = key.trim();
				if (trimmed.length < 1 || cutsceneKeys.contains(trimmed)) return;
				cutsceneKeys.push(trimmed);
			}

			var baseNames:Array<String> = [];
			inline function addBaseName(name:String):Void
			{
				if (name == null) return;
				var trimmed:String = name.trim();
				if (trimmed.length < 1 || baseNames.contains(trimmed)) return;
				baseNames.push(trimmed);
			}

			addBaseName(songIdForCutscene);
			addBaseName(daSong);
			addBaseName(curSong);

			for (base in baseNames.copy())
			{
				addBaseName(base.toLowerCase());
				addBaseName(base.replace('-', ' '));
				addBaseName(base.replace('-', '_'));
				addBaseName(base.replace(' ', '-'));
				addBaseName(base.replace(' ', '_'));
			}

			for (base in baseNames)
			{
				addCutsceneKey(base + ' cutscene');
				addCutsceneKey(base + '_cutscene');
				addCutsceneKey(base + 'Cutscene');
			}

			// Explicit aliases for underscore-based filenames used by this project.
			switch (daSong)
			{
				case 'no-direction':
					addCutsceneKey('no_direction_cutscene');
				case 'cobble-creek':
					addCutsceneKey('cobble_creek_cutscene');
				default:
			}
			for (k in cutsceneKeys)
			{
				if (k != null && k.trim().length > 0 && videoKeyExists(k))
				{
					seenCutscene = true;
					startVideo(k);
					return;
				}
			}
			#end

			switch (daSong)
			{
				case "monster":
					var whiteScreen:FlxSprite = new FlxSprite(0, 0).makeGraphic(Std.int(FlxG.width * 2), Std.int(FlxG.height * 2), FlxColor.WHITE);
					add(whiteScreen);
					whiteScreen.scrollFactor.set();
					whiteScreen.blend = ADD;
					camHUD.visible = false;
					snapCamFollowToPos(dad.getMidpoint().x + 150, dad.getMidpoint().y - 100);
					inCutscene = true;

					FlxTween.tween(whiteScreen, {alpha: 0}, 1, {
						startDelay: 0.1,
						ease: FlxEase.linear,
						onComplete: function(twn:FlxTween)
						{
							camHUD.visible = true;
							remove(whiteScreen);
							startCountdown();
						}
					});
					FlxG.sound.play(Paths.soundRandom('thunder_', 1, 2));
					if(gf != null) gf.playAnim('scared', true);
					boyfriend.playAnim('scared', true);

				case "winter-horrorland":
					var blackScreen:FlxSprite = new FlxSprite().makeGraphic(Std.int(FlxG.width * 2), Std.int(FlxG.height * 2), FlxColor.BLACK);
					add(blackScreen);
					blackScreen.scrollFactor.set();
					camHUD.visible = false;
					inCutscene = true;

					FlxTween.tween(blackScreen, {alpha: 0}, 0.7, {
						ease: FlxEase.linear,
						onComplete: function(twn:FlxTween) {
							remove(blackScreen);
						}
					});
					FlxG.sound.play(Paths.sound('Lights_Turn_On'));
					snapCamFollowToPos(400, -2050);
					FlxG.camera.focusOn(camFollow);
					FlxG.camera.zoom = 1.5;

					new FlxTimer().start(0.8, function(tmr:FlxTimer)
					{
						camHUD.visible = true;
						remove(blackScreen);
						FlxTween.tween(FlxG.camera, {zoom: defaultCamZoom}, 2.5, {
							ease: FlxEase.quadInOut,
							onComplete: function(twn:FlxTween)
							{
								startCountdown();
							}
						});
					});
				case 'senpai' | 'roses' | 'thorns':
					if(daSong == 'roses') FlxG.sound.play(Paths.sound('ANGRY'));
					schoolIntro(doof);

				case 'ugh' | 'guns' | 'stress':
					tankIntro();

				default:
					if (daSong == 'cobble-creek' && curStage == 'cobble-creek' && !cobbleIntroPlayed)
					{
						startCobbleCreekIntroPan();
					}
					else
					{
						startCountdown();
					}
			}
			//seenCutscene = true; //XT
		}
		else
		{
			startCountdown();
		}
		RecalculateRating();

		//PRECACHING MISS SOUNDS BECAUSE I THINK THEY CAN LAG PEOPLE AND FUCK THEM UP IDK HOW HAXE WORKS
		if(ClientPrefs.hitsoundEnabled && ClientPrefs.hitsoundVolume > 0) precacheList.set('hitsound', 'sound');
		precacheList.set('missnote1', 'sound');
		precacheList.set('missnote2', 'sound');
		precacheList.set('missnote3', 'sound');

		precacheList.set('alphabet', 'image');
	
		#if desktop
		// Updating Discord Rich Presence.
		DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		#end

		if(!ClientPrefs.controllerMode)
		{
			FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}
		callOnLuas('onCreatePost', []);

		super.create();

		cacheCountdown();
		cachePopUpScore();
		for (key => type in precacheList)
		{
			//trace('Key $key is type $type');
			switch(type)
			{
				case 'image':
					Paths.image(key);
				case 'sound':
					Paths.sound(key);
				case 'music':
					Paths.music(key);
			}
		}
		Paths.clearUnusedMemory();
		
		CustomFadeTransition.nextCamera = camOther;
		if(eventNotes.length < 1) checkEventNote();

		// (Removed debug Heart_Normal sprite; it can crash if atlas is missing)
	}

	// XT: Dialogue autoload + Language Support
	public function searchPsychDialogue(songName:String, file:String = 'dialogue'):String {
		var resp:String = null;
		
		#if (desktop && MODS_ALLOWED)
		var paths:Array<String> = [
			'mods/' + Paths.currentModDirectory + '/data/$songName/$file${LanguageSupport.currentLangExt()}.json',
			'mods/data/$songName/$file${LanguageSupport.currentLangExt()}.json',
			Paths.json(songName + '/$file${LanguageSupport.currentLangExt()}'),
			'mods/' + Paths.currentModDirectory + '/data/$songName/$file.json',
			'mods/data/$songName/$file.json',
			Paths.json(songName + '/$file')
		];
		for (path in paths) {
			if (FileSystem.exists(path)) {
				trace('Autodialogue found: $path');
				resp = path;
				break;
			}
		}
		#else
		var paths:Array<String> = [
			Paths.json(songName + '/$file${LanguageSupport.currentLangExt()}'),
			Paths.json(songName + '/$file')
		];
		for (path in paths) {
			if (OpenFlAssets.exists(path)) {
				resp = path;
				break;
			}
		}
		#end
		return resp;
	}

	function loadPsychDialogue(songName:String, suffix:String = ''):DialogueFile {
		var path:String = searchPsychDialogue(songName, 'dialogue' + suffix);
		var diag:DialogueFile = null;
		if (path != null) diag = DialogueBoxPsych.parseDialogue(path);
		return diag;
	}
	//

	#if (!flash && sys)
	public var runtimeShaders:Map<String, Array<String>> = new Map<String, Array<String>>();
	var characterShadowShader:FlxRuntimeShader;
	var gamePixelShader:FlxRuntimeShader;

	function applyGamePixelShader():Void
	{
		if (camGame == null) return;
		if (gamePixelShader == null)
		{
			gamePixelShader = createRuntimeShader('pixel');
			if (gamePixelShader == null || gamePixelShader.data == null || gamePixelShader.data.size == null)
			{
				var fallbackPixelFrag:String =
					"#pragma header\n"
					+ "uniform float size;\n"
					+ "void main()\n"
					+ "{\n"
					+ "    vec2 uv = openfl_TextureCoordv;\n"
					+ "    if (size <= 0.0)\n"
					+ "    {\n"
					+ "        gl_FragColor = flixel_texture2D(bitmap, uv);\n"
					+ "        return;\n"
					+ "    }\n"
					+ "    float pixelBlock = max(1.0, size * 0.65);\n"
					+ "    vec2 blockStep = vec2(pixelBlock) / openfl_TextureSize;\n"
					+ "    vec2 snappedUV = floor(uv / blockStep) * blockStep + (blockStep * 0.5);\n"
					+ "    vec2 texel = 1.0 / openfl_TextureSize;\n"
					+ "    vec2 sharpUV = (floor(snappedUV / texel) + 0.5) * texel;\n"
					+ "    gl_FragColor = flixel_texture2D(bitmap, sharpUV);\n"
					+ "}\n";
				gamePixelShader = new FlxRuntimeShader(fallbackPixelFrag, null);
			}
			if (gamePixelShader != null && gamePixelShader.data.size != null)
			{
				gamePixelShader.data.size.value = [5.5];
			}
		}

		if (gamePixelShader == null) return;
		var filterList = [new ShaderFilter(gamePixelShader)];
		var cameraDyn:Dynamic = camGame;
		if (cameraDyn != null)
		{
			var applied:Bool = false;
			try
			{
				untyped cameraDyn.setFilters(filterList);
				applied = true;
			}
			catch (e:Dynamic) {}

			if (!applied && Reflect.hasField(cameraDyn, 'setFilters'))
			{
				Reflect.callMethod(cameraDyn, Reflect.field(cameraDyn, 'setFilters'), [filterList]);
				applied = true;
			}
			if (!applied && Reflect.hasField(cameraDyn, 'filters'))
			{
				Reflect.setField(cameraDyn, 'filters', filterList);
				applied = true;
			}
			if (!applied && Reflect.hasField(cameraDyn, '_filters'))
			{
				Reflect.setField(cameraDyn, '_filters', filterList);
				applied = true;
			}
			if (!applied && Reflect.hasField(cameraDyn, 'flashSprite'))
			{
				var flashSpr:Dynamic = Reflect.field(cameraDyn, 'flashSprite');
				if (flashSpr != null)
				{
					Reflect.setField(flashSpr, 'filters', filterList);
					applied = true;
				}
			}
		}
	}

	function applyCharacterShadows():Void
	{
		if (!ClientPrefs.shaders) return;
		if (characterShadowShader == null)
		{
			characterShadowShader = createRuntimeShader('ShadowShader');
			if (characterShadowShader != null)
			{
				if (characterShadowShader.data.shadowAlpha != null) characterShadowShader.data.shadowAlpha.value = [0.75];
				if (characterShadowShader.data.shadowBlur != null) characterShadowShader.data.shadowBlur.value = [2.0];
				if (characterShadowShader.data.shadowOffset != null) characterShadowShader.data.shadowOffset.value = [0.018, 0.030];
			}
		}

		if (characterShadowShader == null) return;
		if (boyfriend != null) boyfriend.shader = characterShadowShader;
		if (dad != null) dad.shader = characterShadowShader;
		if (gf != null) gf.shader = characterShadowShader;
	}

	public function createRuntimeShader(name:String):FlxRuntimeShader
	{
		if(!ClientPrefs.shaders) return new FlxRuntimeShader();

		#if (!flash && sys)
		if(!runtimeShaders.exists(name) && !initLuaShader(name))
		{
			FlxG.log.warn('Shader $name is missing!');
			return new FlxRuntimeShader();
		}

		var arr:Array<String> = runtimeShaders.get(name);
		return new FlxRuntimeShader(arr[0], arr[1]);
		#else
		FlxG.log.warn("Platform unsupported for Runtime Shaders!");
		return null;
		#end
	}

	public function initLuaShader(name:String, ?glslVersion:Int = 120)
	{
		if(!ClientPrefs.shaders) return false;

		if(runtimeShaders.exists(name))
		{
			FlxG.log.warn('Shader $name was already initialized!');
			return true;
		}

		var foldersToCheck:Array<String> = [];
		#if MODS_ALLOWED
		foldersToCheck.push(Paths.mods('shaders/'));
		if(Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Paths.currentModDirectory + '/shaders/'));

		for(mod in Paths.getGlobalMods())
			foldersToCheck.insert(0, Paths.mods(mod + '/shaders/'));
		#end
		
		for (folder in foldersToCheck)
		{
			if(FileSystem.exists(folder))
			{
				var frag:String = folder + name + '.frag';
				var vert:String = folder + name + '.vert';
				var found:Bool = false;
				if(FileSystem.exists(frag))
				{
					frag = File.getContent(frag);
					found = true;
				}
				else frag = null;

				if (FileSystem.exists(vert))
				{
					vert = File.getContent(vert);
					found = true;
				}
				else vert = null;

				if(found)
				{
					runtimeShaders.set(name, [frag, vert]);
					//trace('Found shader $name!');
					return true;
				}
			}
		}

		var fragAssetPath:String = Paths.shaderFragment(name);
		var vertAssetPath:String = Paths.shaderVertex(name);
		var assetFrag:String = null;
		var assetVert:String = null;
		var foundAsset:Bool = false;

		if (OpenFlAssets.exists(fragAssetPath))
		{
			assetFrag = OpenFlAssets.getText(fragAssetPath);
			foundAsset = true;
		}
		if (OpenFlAssets.exists(vertAssetPath))
		{
			assetVert = OpenFlAssets.getText(vertAssetPath);
			foundAsset = true;
		}

		if (foundAsset)
		{
			runtimeShaders.set(name, [assetFrag, assetVert]);
			return true;
		}
		FlxG.log.warn('Missing shader $name .frag AND .vert files!');
		return false;
	}
	#end

	function set_songSpeed(value:Float):Float
	{
		if(generatedMusic)
		{
			var ratio:Float = value / songSpeed; //funny word huh
			for (note in notes) note.resizeByRatio(ratio);
			for (note in unspawnNotes) note.resizeByRatio(ratio);
		}
		songSpeed = value;
		noteKillOffset = 350 / songSpeed;
		return value;
	}

	function set_playbackRate(value:Float):Float
	{
		if(generatedMusic)
		{
			if(vocals != null) vocals.pitch = value;
			FlxG.sound.music.pitch = value;
		}
		playbackRate = value;
		FlxAnimationController.globalSpeed = value;
		trace('Anim speed: ' + FlxAnimationController.globalSpeed);
		Conductor.safeZoneOffset = (ClientPrefs.safeFrames / 60) * 1000 * value;
		setOnLuas('playbackRate', playbackRate);
		return value;
	}

	public function addTextToDebug(text:String, color:FlxColor) {
		#if LUA_ALLOWED
		luaDebugGroup.forEachAlive(function(spr:DebugLuaText) {
			spr.y += 20;
		});

		if(luaDebugGroup.members.length > 34) {
			var blah = luaDebugGroup.members[34];
			//blah.destroy(); //??
			luaDebugGroup.remove(blah);
			blah.destroy(); //XT
		}
		luaDebugGroup.insert(0, new DebugLuaText(text, luaDebugGroup, color));
		#end
	}

	public function reloadHealthBarColors() {
		healthBar.createFilledBar(FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]),
			FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]));

		healthBar.updateBar();
	}

	public function addCharacterToList(newCharacter:String, type:Int) {
		switch(type) {
			case 0:
				if(!boyfriendMap.exists(newCharacter)) {
					var newBoyfriend:Boyfriend = new Boyfriend(0, 0, newCharacter);
					boyfriendMap.set(newCharacter, newBoyfriend);
					boyfriendGroup.add(newBoyfriend);
					startCharacterPos(newBoyfriend);
					newBoyfriend.alpha = 0.00001;
					startCharacterLua(newBoyfriend.curCharacter);
				}

			case 1:
				if(!dadMap.exists(newCharacter)) {
					var newDad:Character = new Character(0, 0, newCharacter);
					dadMap.set(newCharacter, newDad);
					dadGroup.add(newDad);
					startCharacterPos(newDad, true);
					newDad.alpha = 0.00001;
					startCharacterLua(newDad.curCharacter);
				}

			case 2:
				if(gf != null && !gfMap.exists(newCharacter)) {
					var newGf:Character = new Character(0, 0, newCharacter);
					newGf.scrollFactor.set(0.9, 0.9);
					gfMap.set(newCharacter, newGf);
					gfGroup.add(newGf);
					startCharacterPos(newGf);
					newGf.alpha = 0.00001;
					startCharacterLua(newGf.curCharacter);
				}
		}
	}

	function startCharacterLua(name:String)
	{
		#if LUA_ALLOWED
		var doPush:Bool = false;
		var luaFile:String = 'characters/' + name + '.lua';
		#if MODS_ALLOWED
		if(FileSystem.exists(Paths.modFolders(luaFile))) {
			luaFile = Paths.modFolders(luaFile);
			doPush = true;
		} else {
			luaFile = Paths.getPreloadPath(luaFile);
			if(FileSystem.exists(luaFile)) {
				doPush = true;
			}
		}
		#else
		luaFile = Paths.getPreloadPath(luaFile);
		if(Assets.exists(luaFile)) {
			doPush = true;
		}
		#end

		if(doPush)
		{
			for (script in luaArray)
			{
				if(script.scriptName == luaFile) return;
			}
			luaArray.push(new FunkinLua(luaFile));
		}
		#end
	}

	public override function getLuaObject(tag:String, text:Bool=true):FlxSprite {
		var obj:FlxSprite = super.getLuaObject(tag, text);
		if (obj == null && variables.exists(tag))
			obj = variables.get(tag);
		return obj;
	}

	function startCharacterPos(char:Character, ?gfCheck:Bool = false) {
		if(gfCheck && char.curCharacter.startsWith('gf')) { //IF DAD IS GIRLFRIEND, HE GOES TO HER POSITION
			char.setPosition(GF_X, GF_Y);
			char.scrollFactor.set(0.9, 0.9);
			char.danceEveryNumBeats = 2;
		}
	}

	public function startVideo(name:String)
	{
		#if VIDEOS_ALLOWED
		inCutscene = true;

		var filepath:String = Paths.video(name);
		#if sys
		if(!FileSystem.exists(filepath))
		#else
		if(!OpenFlAssets.exists(filepath))
		#end
		{
			FlxG.log.warn('Couldnt find video file: ' + name);
			startAndEnd();
			return;
		}

		var video:MP4Handler = new MP4Handler();
		// Try to scale video audio to the same master+music volume the game uses.
		try
		{
			var vidVol:Float = ClientPrefs.soundVolume * ClientPrefs.getGameplayMusicVolume();
			if (vidVol < 0) vidVol = 0;
			if (vidVol > 1) vidVol = 1;
			var dyn:Dynamic = video;
			if (Reflect.hasField(dyn, 'volume')) Reflect.setProperty(dyn, 'volume', vidVol);
			// Some hxCodec versions keep the actual sprite/channel under different fields.
			var vidSprite:Dynamic = Reflect.field(dyn, 'vidSprite');
			if (vidSprite != null && Reflect.hasField(vidSprite, 'volume')) Reflect.setProperty(vidSprite, 'volume', vidVol);
		}
		catch (e:Dynamic) {}
		video.playVideo(filepath);
		video.finishCallback = function()
		{
			startAndEnd();
			return;
		}
		#else
		FlxG.log.warn('Platform not supported!');
		startAndEnd();
		return;
		#end
	}

	#if VIDEOS_ALLOWED
	public function startStageVideoFromStageData(stageData:StageFile):Void
	{
		if (stageData == null) return;
		if (stageData.bgVideo == null || stageData.bgVideo.trim().length < 1) return;

		var videoName:String = stageData.bgVideo;
		var shouldLoop:Bool = (stageData.bgVideoLoop == null) ? true : stageData.bgVideoLoop;
		var alpha:Float = (stageData.bgVideoAlpha == null) ? 1 : stageData.bgVideoAlpha;
		var targetFPS:Null<Float> = stageData.bgVideoFPS;

		// Delay a tick so OpenFL/Flixel is fully initialized before the video backend boots.
		new FlxTimer().start(0.1, function(_)
		{
			if (destroyed) return;
			startStageVideo(videoName, shouldLoop, alpha, targetFPS);
		});
	}

	public function startStageVideo(name:String, loop:Bool = true, alpha:Float = 1, targetFPS:Null<Float> = null):Void
	{
		stopStageVideo();

		var trimmed:String = name.trim();
		if (trimmed.length < 1) return;

		var normalized:String = trimmed.replace('\\', '/');
		var lowerNorm:String = normalized.toLowerCase();
		var filepath:String = null;

		// If the value looks like a path (contains a slash), treat it as a direct filepath.
		var looksLikePath:Bool = (normalized.indexOf('/') != -1) || lowerNorm.startsWith('assets/');
		if (looksLikePath)
		{
			filepath = normalized;
			if (!lowerNorm.endsWith('.' + Paths.VIDEO_EXT))
			{
				filepath += '.' + Paths.VIDEO_EXT;
			}
		}
		else
		{
			// Otherwise, treat it as a normal video key in assets/videos (or mods/videos).
			var key:String = trimmed;
			var lower:String = trimmed.toLowerCase();
			if (lower.endsWith('.' + Paths.VIDEO_EXT))
			{
				key = trimmed.substr(0, trimmed.length - (Paths.VIDEO_EXT.length + 1));
			}
			filepath = Paths.video(key);
		}

		#if sys
		// hxCodec expects a real filesystem path. Make it absolute so it still works
		// even if the process working directory isn't the same as the executable folder.
		var playPath:String = filepath;
		if (!haxe.io.Path.isAbsolute(playPath))
		{
			playPath = haxe.io.Path.join([Sys.getCwd(), playPath]);
		}
		playPath = haxe.io.Path.normalize(playPath);
		#end

		var finalPath:String = filepath;
		#if sys
		finalPath = playPath;
		#end
		#if sys
		if(!FileSystem.exists(playPath))
		#else
		if(!OpenFlAssets.exists(filepath))
		#end
		{
			#if sys
			FlxG.log.warn('Couldnt find stage video file: ' + playPath + ' (cwd: ' + Sys.getCwd() + ')');
			#else
			FlxG.log.warn('Couldnt find stage video file: ' + filepath);
			#end
			return;
		}

		stageVideoPath = finalPath;
		stageVideoLoop = loop;
		stageVideoAlpha = alpha;
		stageVideoTargetFPS = targetFPS;
		stageVideoPausedByGame = false;
		stageVideoPendingLoopRestart = false;

		// Render the stage video through Flixel so it can live on camGame and obey draw order.
		stageVideoSprite = new VideoSprite(0, 0);
		// Keep stage videos screen-anchored so state-to-state camera scroll doesn't offset them.
		stageVideoSprite.scrollFactor.set(0, 0);
		stageVideoSprite.cameras = [camGame];
		stageVideoSprite.alpha = alpha;
		// Add a small bleed so the video always covers the full screen.
		stageVideoSprite.canvasWidth = FlxG.width + 40;
		stageVideoSprite.canvasHeight = FlxG.height + 40;
		stageVideoSprite.x = -20;
		stageVideoSprite.y = -20;
		stageVideoSprite.antialiasing = ClientPrefs.globalAntialiasing;
		if (stageVideoTargetFPS != null && stageVideoTargetFPS > 0)
		{
			var desiredFPS:Float = stageVideoTargetFPS;
			var attemptsLeft:Int = 10;
			var applyTarget:Void->Void = null;
			applyTarget = function()
			{
				if (stageVideoSprite == null || stageVideoSprite.bitmap == null) return;
				var srcFPS:Float = 0;
				try srcFPS = stageVideoSprite.bitmap.fps catch (_:Dynamic) srcFPS = 0;
				if (srcFPS <= 0.1)
				{
					if (attemptsLeft-- > 0)
						new FlxTimer().start(0.05, function(_) applyTarget());
					return;
				}
				// Only slow down; never speed up a low-FPS source.
				if (srcFPS > desiredFPS)
				{
					var rate:Float = desiredFPS / srcFPS;
					if (rate < 0.05) rate = 0.05;
					try stageVideoSprite.bitmap.rate = rate catch (_:Dynamic) {};
				}
				else
				{
					try stageVideoSprite.bitmap.rate = 1 catch (_:Dynamic) {};
				}
			};

		// Apply once the video has a valid FPS (and retry briefly if needed).
		// Also enforce pause state in case pause happened before the bitmap finished loading.
		var enforcePause:Void->Void = function()
		{
			if (stageVideoSprite == null || stageVideoSprite.bitmap == null) return;
			if (paused || stageVideoPausedByGame || stageVideoPausedByFocus)
			{
				try stageVideoSprite.bitmap.pause() catch (_:Dynamic) {};
			}
		};
		stageVideoSprite.openingCallback = function() { applyTarget(); enforcePause(); };
		stageVideoSprite.graphicLoadedCallback = function() { applyTarget(); enforcePause(); };
		}
		try {
			stageVideoSprite.bitmap.canSkip = false;
		} catch (_:Dynamic) {}
		try {
			stageVideoSprite.bitmap.canUseSound = false;
		} catch (_:Dynamic) {}

		// Put it behind everything in PlayState.
		insert(0, stageVideoSprite);
		stageVideoSprite.playVideo(finalPath, loop, false);
		enforceStageVideoBehindGame();
	}

	private function enforceStageVideoBehindGame():Void
	{
		if (stageVideoSprite == null) return;
		try {
			var idx:Int = members.indexOf(stageVideoSprite);
			if (idx > 0) {
				remove(stageVideoSprite, false);
				insert(0, stageVideoSprite);
			}
		} catch (_:Dynamic) {}
	}

	private function pauseStageVideo():Void
	{
		if (stageVideoSprite == null) return;
		try {
			if (stageVideoSprite.bitmap != null) stageVideoSprite.bitmap.pause();
		} catch (_:Dynamic) {}
	}

	private function resumeStageVideo():Void
	{
		if (stageVideoSprite == null) return;
		try {
			if (stageVideoSprite.bitmap != null) stageVideoSprite.bitmap.resume();
			enforceStageVideoBehindGame();
		} catch (_:Dynamic) {}
	}

	public function stopStageVideo():Void
	{
		if (stageVideoSprite == null) return;
		try {
			if (stageVideoSprite.bitmap != null) {
				try stageVideoSprite.bitmap.pause() catch (_:Dynamic) {};
				try stageVideoSprite.bitmap.dispose() catch (_:Dynamic) {};
				try FlxG.removeChild(stageVideoSprite.bitmap) catch (_:Dynamic) {};
			}
		} catch (_:Dynamic) {}
		remove(stageVideoSprite, true);
		stageVideoSprite = null;
	}
	#end

	function startAndEnd()
	{
		if(endingSong)
			endSong();
		else
			startCountdown();
	}

	var dialogueCount:Int = 0;
	public var psychDialogue:DialogueBoxPsych;
	//You don't have to add a song, just saying. You can just do "startDialogue(dialogueJson);" and it should work
	public function startDialogue(dialogueFile:DialogueFile, ?song:String = null):Void
	{
		// TO DO: Make this more flexible, maybe?
	
		if(psychDialogue != null) return;

		if(dialogueFile.dialogue.length > 0) {
			inCutscene = true;
			precacheList.set('dialogue', 'sound');
			precacheList.set('dialogueClose', 'sound');
			psychDialogue = new DialogueBoxPsych(dialogueFile, song);
			psychDialogue.scrollFactor.set();
			if(endingSong) {
				psychDialogue.finishThing = function() {
					psychDialogue = null;
					dialogueEndJson = null; //XT: Dialogue autoload
					endSong();
				}
			} else {
				psychDialogue.finishThing = function() {
					psychDialogue = null;
					dialogueJson = null; //XT: Dialogue autoload
					startCountdown();
				}
			}
			// psychDialogue.nextDialogueThing = startNextDialogue; // Unknown identifier removed
			// psychDialogue.skipDialogueThing = skipDialogue; // Unknown identifier removed
			psychDialogue.cameras = [camHUD];
			add(psychDialogue);
		} else {
			FlxG.log.warn('Your dialogue file is badly formatted!');
			if(endingSong) {
				dialogueEndJson = null; //XT: Dialogue autoload
				endSong();
			} else {
				dialogueJson = null; //XT: Dialogue autoload
				startCountdown();
			}
		}
	}

	function schoolIntro(?dialogueBox:DialogueBox):Void
	{
		inCutscene = true;
		var black:FlxSprite = new FlxSprite(-100, -100).makeGraphic(FlxG.width * 2, FlxG.height * 2, FlxColor.BLACK);
		black.scrollFactor.set();
		add(black);

		var red:FlxSprite = new FlxSprite(-100, -100).makeGraphic(FlxG.width * 2, FlxG.height * 2, 0xFFff1b31);
		red.scrollFactor.set();

		var senpaiEvil:FlxSprite = new FlxSprite();
		senpaiEvil.frames = Paths.getSparrowAtlas('weeb/senpaiCrazy');
		senpaiEvil.animation.addByPrefix('idle', 'Senpai Pre Explosion', 24, false);
		senpaiEvil.setGraphicSize(Std.int(senpaiEvil.width * 6));
		senpaiEvil.scrollFactor.set();
		senpaiEvil.updateHitbox();
		senpaiEvil.screenCenter();
		senpaiEvil.x += 300;

		var songName:String = Paths.formatToSongPath(SONG.song);
		if (songName == 'roses' || songName == 'thorns')
		{
			remove(black);

			if (songName == 'thorns')
			{
				add(red);
				camHUD.visible = false;
			}
		}

		new FlxTimer().start(0.3, function(tmr:FlxTimer)
		{
			black.alpha -= 0.15;

			if (black.alpha > 0)
			{
				tmr.reset(0.3);
			}
			else
			{
				if (dialogueBox != null)
				{
					if (Paths.formatToSongPath(SONG.song) == 'thorns')
					{
						add(senpaiEvil);
						senpaiEvil.alpha = 0;
						new FlxTimer().start(0.3, function(swagTimer:FlxTimer)
						{
							senpaiEvil.alpha += 0.15;
							if (senpaiEvil.alpha < 1)
							{
								swagTimer.reset();
							}
							else
							{
								senpaiEvil.animation.play('idle');
								FlxG.sound.play(Paths.sound('Senpai_Dies'), 1, false, null, true, function()
								{
									remove(senpaiEvil);
									remove(red);
									FlxG.camera.fade(FlxColor.WHITE, 0.01, true, function()
									{
										add(dialogueBox);
										camHUD.visible = true;
									}, true);
								});
								new FlxTimer().start(3.2, function(deadTime:FlxTimer)
								{
									FlxG.camera.fade(FlxColor.WHITE, 1.6, false);
								});
							}
						});
					}
					else
					{
						add(dialogueBox);
					}
				}
				else
					startCountdown();

				remove(black);
			}
		});
	}

	function tankIntro()
	{
		var cutsceneHandler:CutsceneHandler = new CutsceneHandler();

		var songName:String = Paths.formatToSongPath(SONG.song);
		dadGroup.alpha = 0.00001;
		camHUD.visible = false;
		//inCutscene = true; //this would stop the camera movement, oops

		var tankman:FlxSprite = new FlxSprite(-20, 320);
		tankman.frames = Paths.getSparrowAtlas('cutscenes/' + songName);
		tankman.antialiasing = ClientPrefs.globalAntialiasing;
		// addBehindDad(tankman); // Unknown identifier removed
		cutsceneHandler.push(tankman);

		var tankman2:FlxSprite = new FlxSprite(16, 312);
		tankman2.antialiasing = ClientPrefs.globalAntialiasing;
		tankman2.alpha = 0.000001;
		cutsceneHandler.push(tankman2);
		var gfDance:FlxSprite = new FlxSprite(gf.x - 107, gf.y + 140);
		gfDance.antialiasing = ClientPrefs.globalAntialiasing;
		cutsceneHandler.push(gfDance);
		var gfCutscene:FlxSprite = new FlxSprite(gf.x - 104, gf.y + 122);
		gfCutscene.antialiasing = ClientPrefs.globalAntialiasing;
		cutsceneHandler.push(gfCutscene);
		var picoCutscene:FlxSprite = new FlxSprite(gf.x - 849, gf.y - 264);
		picoCutscene.antialiasing = ClientPrefs.globalAntialiasing;
		cutsceneHandler.push(picoCutscene);
		var boyfriendCutscene:FlxSprite = new FlxSprite(boyfriend.x + 5, boyfriend.y + 20);
		boyfriendCutscene.antialiasing = ClientPrefs.globalAntialiasing;
		cutsceneHandler.push(boyfriendCutscene);

		cutsceneHandler.finishCallback = function()
		{
			var timeForStuff:Float = Conductor.crochet / 1000 * 4.5;
			FlxG.sound.music.fadeOut(timeForStuff);
			FlxTween.tween(FlxG.camera, {zoom: defaultCamZoom}, timeForStuff, {ease: FlxEase.quadInOut});
			moveCamera(true);
			startCountdown();

			dadGroup.alpha = 1;
			camHUD.visible = true;
			boyfriend.animation.finishCallback = null;
			gf.animation.finishCallback = null;
			gf.dance();
		};

		camFollow.set(dad.x + 280, dad.y + 170);
		switch(songName)
		{
			case 'ugh':
				cutsceneHandler.endTime = 12;
				cutsceneHandler.music = 'DISTORTO';
				precacheList.set('wellWellWell', 'sound');
				precacheList.set('killYou', 'sound');
				precacheList.set('bfBeep', 'sound');

				var wellWellWell:FlxSound = new FlxSound().loadEmbedded(Paths.sound('wellWellWell'));
				FlxG.sound.list.add(wellWellWell);

				tankman.animation.addByPrefix('wellWell', 'TANK TALK 1 P1', 24, false);
				tankman.animation.addByPrefix('killYou', 'TANK TALK 1 P2', 24, false);
				tankman.animation.play('wellWell', true);
				FlxG.camera.zoom *= 1.2;

				// Well well well, what do we got here?
				cutsceneHandler.timer(0.1, function()
				{
					wellWellWell.play(true);
				});

				// Move camera to BF
				cutsceneHandler.timer(3, function()
				{
					camFollow.x += 750;
					camFollow.y += 100;
				});

				// Beep!
				cutsceneHandler.timer(4.5, function()
				{
					boyfriend.playAnim('singUP', true);
					boyfriend.specialAnim = true;
					FlxG.sound.play(Paths.sound('bfBeep'));
				});

				// Move camera to Tankman
				cutsceneHandler.timer(6, function()
				{
					camFollow.x -= 750;
					camFollow.y -= 100;

					// We should just kill you but... what the hell, it's been a boring day... let's see what you've got!
					tankman.animation.play('killYou', true);
					FlxG.sound.play(Paths.sound('killYou'));
				});

			case 'guns':
				cutsceneHandler.endTime = 11.5;
				cutsceneHandler.music = 'DISTORTO';
				tankman.x += 40;
				tankman.y += 10;
				precacheList.set('tankSong2', 'sound');

				var tightBars:FlxSound = new FlxSound().loadEmbedded(Paths.sound('tankSong2'));
				FlxG.sound.list.add(tightBars);

				tankman.animation.addByPrefix('tightBars', 'TANK TALK 2', 24, false);
				tankman.animation.play('tightBars', true);
				boyfriend.animation.curAnim.finish();

				cutsceneHandler.onStart = function()
				{
					tightBars.play(true);
					FlxTween.tween(FlxG.camera, {zoom: defaultCamZoom * 1.2}, 4, {ease: FlxEase.quadInOut});
					FlxTween.tween(FlxG.camera, {zoom: defaultCamZoom * 1.2 * 1.2}, 0.5, {ease: FlxEase.quadInOut, startDelay: 4});
					FlxTween.tween(FlxG.camera, {zoom: defaultCamZoom * 1.2}, 1, {ease: FlxEase.quadInOut, startDelay: 4.5});
				};

				cutsceneHandler.timer(4, function()
				{
					gf.playAnim('sad', true);
					gf.animation.finishCallback = function(name:String)
					{
						gf.playAnim('sad', true);
					};
				});

			case 'stress':
				cutsceneHandler.endTime = 35.5;
				tankman.x -= 54;
				tankman.y -= 14;
				gfGroup.alpha = 0.00001;
				boyfriendGroup.alpha = 0.00001;
				camFollow.set(dad.x + 400, dad.y + 170);
				FlxTween.tween(FlxG.camera, {zoom: 0.9 * 1.2}, 1, {ease: FlxEase.quadInOut});
				foregroundSprites.forEach(function(spr:BGSprite)
				{
					spr.y += 100;
				});
				precacheList.set('stressCutscene', 'sound');

				tankman2.frames = Paths.getSparrowAtlas('cutscenes/stress2');
				// addBehindDad(tankman2); // Unknown identifier removed

				if (!ClientPrefs.lowQuality)
				{
					gfDance.frames = Paths.getSparrowAtlas('characters/gfTankmen');
					gfDance.animation.addByPrefix('dance', 'GF Dancing at Gunpoint', 24, true);
					gfDance.animation.play('dance', true);
					// addBehindGF(gfDance); // Unknown identifier removed
				}

				gfCutscene.frames = Paths.getSparrowAtlas('cutscenes/stressGF');
				gfCutscene.animation.addByPrefix('dieBitch', 'GF STARTS TO TURN PART 1', 24, false);
				gfCutscene.animation.addByPrefix('getRektLmao', 'GF STARTS TO TURN PART 2', 24, false);
				gfCutscene.animation.play('dieBitch', true);
				gfCutscene.animation.pause();
				// addBehindGF(gfCutscene); // Unknown identifier removed
				if (!ClientPrefs.lowQuality)
				{
					gfCutscene.alpha = 0.00001;
				}

				picoCutscene.frames = AtlasFrameMaker.construct('cutscenes/stressPico');
				picoCutscene.animation.addByPrefix('anim', 'Pico Badass', 24, false);
				// addBehindGF(picoCutscene); // Unknown identifier removed
				picoCutscene.alpha = 0.00001;

				boyfriendCutscene.frames = Paths.getSparrowAtlas('characters/BOYFRIEND');
				boyfriendCutscene.animation.addByPrefix('idle', 'BF idle dance', 24, false);
				boyfriendCutscene.animation.play('idle', true);
				boyfriendCutscene.animation.curAnim.finish();
				// addBehindBF(boyfriendCutscene); // Unknown identifier removed

				var cutsceneSnd:FlxSound = new FlxSound().loadEmbedded(Paths.sound('stressCutscene'));
				FlxG.sound.list.add(cutsceneSnd);

				tankman.animation.addByPrefix('godEffingDamnIt', 'TANK TALK 3', 24, false);
				tankman.animation.play('godEffingDamnIt', true);

				var calledTimes:Int = 0;
				var zoomBack:Void->Void = function()
				{
					var camPosX:Float = 630;
					var camPosY:Float = 425;
					camFollow.set(camPosX, camPosY);
					camFollowPos.setPosition(camPosX, camPosY);
					FlxG.camera.zoom = 0.8;
					cameraSpeed = 1;

					calledTimes++;
					if (calledTimes > 1)
					{
						foregroundSprites.forEach(function(spr:BGSprite)
						{
							spr.y -= 100;
						});
					}
				}

				cutsceneHandler.onStart = function()
				{
					cutsceneSnd.play(true);
				};

				cutsceneHandler.timer(15.2, function()
				{
					FlxTween.tween(camFollow, {x: 650, y: 300}, 1, {ease: FlxEase.sineOut});
					FlxTween.tween(FlxG.camera, {zoom: 0.9 * 1.2 * 1.2}, 2.25, {ease: FlxEase.quadInOut});

					gfDance.visible = false;
					gfCutscene.alpha = 1;
					gfCutscene.animation.play('dieBitch', true);
					gfCutscene.animation.finishCallback = function(name:String)
					{
						if(name == 'dieBitch') //Next part
						{
							gfCutscene.animation.play('getRektLmao', true);
							gfCutscene.offset.set(224, 445);
						}
						else
						{
							gfCutscene.visible = false;
							picoCutscene.alpha = 1;
							picoCutscene.animation.play('anim', true);

							boyfriendGroup.alpha = 1;
							boyfriendCutscene.visible = false;
							boyfriend.playAnim('bfCatch', true);
							boyfriend.animation.finishCallback = function(name:String)
							{
								if(name != 'idle')
								{
									boyfriend.playAnim('idle', true);
									boyfriend.animation.curAnim.finish(); //Instantly goes to last frame
								}
							};

							picoCutscene.animation.finishCallback = function(name:String)
							{
								picoCutscene.visible = false;
								gfGroup.alpha = 1;
								picoCutscene.animation.finishCallback = null;
							};
							gfCutscene.animation.finishCallback = null;
						}
					};
				});

				cutsceneHandler.timer(17.5, function()
				{
					zoomBack();
				});

				cutsceneHandler.timer(19.5, function()
				{
					tankman2.animation.addByPrefix('lookWhoItIs', 'TANK TALK 3', 24, false);
					tankman2.animation.play('lookWhoItIs', true);
					tankman2.alpha = 1;
					tankman.visible = false;
				});

				cutsceneHandler.timer(20, function()
				{
					camFollow.set(dad.x + 500, dad.y + 170);
				});

				cutsceneHandler.timer(31.2, function()
				{
					boyfriend.playAnim('singUPmiss', true);
					boyfriend.animation.finishCallback = function(name:String)
					{
						if (name == 'singUPmiss')
						{
							boyfriend.playAnim('idle', true);
							boyfriend.animation.curAnim.finish(); //Instantly goes to last frame
						}
					};

					camFollow.set(boyfriend.x + 280, boyfriend.y + 200);
					cameraSpeed = 12;
					FlxTween.tween(FlxG.camera, {zoom: 0.9 * 1.2 * 1.2}, 0.25, {ease: FlxEase.elasticOut});
				});

				cutsceneHandler.timer(32.2, function()
				{
					zoomBack();
				});
		}
	}

	var startTimer:FlxTimer;
	var finishTimer:FlxTimer = null;

	// For being able to mess with the sprites on Lua
	public var countdownReady:FlxSprite;
	public var countdownSet:FlxSprite;
	public var countdownGo:FlxSprite;
	public static var startOnTime:Float = 0;

	function cacheCountdown()
	{
		var introAssets:Map<String, Array<String>> = new Map<String, Array<String>>();
		introAssets.set('default', ['ready', 'set', 'go']);
		introAssets.set('pixel', ['pixelUI/ready-pixel', 'pixelUI/set-pixel', 'pixelUI/date-pixel']);

		var introAlts:Array<String> = introAssets.get('default');
		if (isPixelStage) introAlts = introAssets.get('pixel');
		
		for (asset in introAlts)
			Paths.image(asset);
		
		Paths.sound('intro3' + introSoundsSuffix);
		Paths.sound('intro2' + introSoundsSuffix);
		Paths.sound('intro1' + introSoundsSuffix);
		Paths.sound('introGo' + introSoundsSuffix);
	}

	function startCobbleCreekIntroPan():Void
	{
		if (cobbleIntroPlayed || curStage != 'cobble-creek' || camFollowPos == null || camFollow == null)
			return;

		cobbleIntroPlayed = true;
		cobbleIntroRunning = true;
		inCutscene = true;
		cobbleBarsOpened = false;

		var centerX:Float = camFollowPos.x;
		var centerY:Float = camFollowPos.y;
		if (dad != null && boyfriend != null)
		{
			centerX = (dad.getMidpoint().x + boyfriend.getMidpoint().x) * 0.5;
			centerY = (dad.getMidpoint().y + boyfriend.getMidpoint().y) * 0.5 - 60;
		}
		camFollowPos.x = centerX;
		camFollowPos.y = centerY;
		camFollow.x = centerX;
		camFollow.y = centerY;

		var targetCamX:Float = centerX;
		var targetCamY:Float = centerY;
		if (dad != null)
		{
			targetCamX = dad.getMidpoint().x + 150 + dad.cameraPosition[0] + opponentCameraOffset[0];
			targetCamY = dad.getMidpoint().y - 100 + dad.cameraPosition[1] + opponentCameraOffset[1];
		}

		if (cobbleCloudRiseTween != null)
		{
			cobbleCloudRiseTween.cancel();
			cobbleCloudRiseTween = null;
		}

		if (cobbleIntroCamTween != null)
		{
			cobbleIntroCamTween.cancel();
			cobbleIntroCamTween = null;
		}
		cobbleIntroCamTween = FlxTween.tween(camFollowPos, {x: targetCamX, y: targetCamY}, 4.2, {
			ease: FlxEase.sineInOut,
			onUpdate: function(_) {
				camFollow.x = camFollowPos.x;
				camFollow.y = camFollowPos.y;
			},
			onComplete: function(_) {
				camFollow.x = targetCamX;
				camFollow.y = targetCamY;
				cobbleIntroPrepared = false;
				cobbleIntroRunning = false;
				inCutscene = false;
				cobbleIntroCamTween = null;
				cobbleIntroZoomTween = null;
				startCountdown();
			}
		});

		if (cobbleIntroZoomTween != null)
		{
			cobbleIntroZoomTween.cancel();
			cobbleIntroZoomTween = null;
		}
		FlxG.camera.zoom = cobbleIntroBaseZoom;
		FlxG.camera.fade(FlxColor.BLACK, 0.01, false);
		cobbleIntroZoomTween = null;
	}

	function startCobbleCinematicBarsClose():Void
	{
		if (cobbleCineTopBar == null || cobbleCineBottomBar == null) return;
		if (cobbleBarsTween != null) cobbleBarsTween.cancel();
		if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();
		cobbleCineTopBar.y = -cobbleCineTopBar.height;
		cobbleCineBottomBar.y = FlxG.height;
		cobbleBarsTween = FlxTween.tween(cobbleCineTopBar, {y: 0}, 2.0, {ease: FlxEase.sineInOut});
		cobbleBarsTweenBottom = FlxTween.tween(cobbleCineBottomBar, {y: FlxG.height - cobbleCineBottomBar.height}, 2.0, {ease: FlxEase.sineInOut});
	}

	function openCobbleCinematicBarsOnOpponentSing():Void
	{
		if (curStage != 'cobble-creek' || cobbleBarsOpened) return;
		cobbleBarsOpened = true;
		FlxG.camera.fade(FlxColor.BLACK, 0.4, true);
		if (cobbleCineTopBar == null || cobbleCineBottomBar == null) return;

		if (cobbleBarsTween != null) cobbleBarsTween.cancel();
		if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();
		cobbleBarsTween = FlxTween.tween(cobbleCineTopBar, {y: -cobbleCineTopBar.height}, 2.0, {ease: FlxEase.sineInOut});
		cobbleBarsTweenBottom = FlxTween.tween(cobbleCineBottomBar, {y: FlxG.height}, 2.0, {ease: FlxEase.sineInOut});

		if (cobbleZoomOutTween != null) {
			cobbleZoomOutTween.cancel();
			cobbleZoomOutTween = null;
		}
	}

	function triggerCobbleStep112Cinematic():Void
	{
		if (curStage != 'cobble-creek' || cobbleStep112Triggered) return;
		if (Paths.formatToSongPath(SONG.song) != 'cobble-creek') return;
		cobbleStep112Triggered = true;

		if (cobbleZoomOutTween != null) cobbleZoomOutTween.cancel();
		if (cobbleIntroZoomTween != null) cobbleIntroZoomTween.cancel();
		cobbleZoomOutTween = null;
		cobbleIntroZoomTween = null;
		FlxG.camera.zoom = cobbleIntroBaseZoom;

		if (cobbleCineTopBar != null && cobbleCineBottomBar != null)
		{
			if (cobbleBarsTween != null) cobbleBarsTween.cancel();
			if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();

			cobbleCineTopBar.y = -cobbleCineTopBar.height;
			cobbleCineBottomBar.y = FlxG.height;

			cobbleBarsTween = FlxTween.tween(cobbleCineTopBar, {y: 0}, 2.8, {ease: FlxEase.sineInOut});
			cobbleBarsTweenBottom = FlxTween.tween(cobbleCineBottomBar, {y: FlxG.height - cobbleCineBottomBar.height}, 2.8, {ease: FlxEase.sineInOut});
		}

		cobbleZoomOutTween = null;
	}

	function triggerCobblePatternStepZoom(step:Int):Void
	{
		if (curStage != 'cobble-creek') return;
		if (Paths.formatToSongPath(SONG.song) != 'cobble-creek') return;

		var camDelta:Float = 0;
		var hudDelta:Float = 0;
		var barsClose:Float = 0;

		switch (step)
		{
			case 160 | 176 | 200 | 224:
				camDelta = 0.075;
				hudDelta = 0.035;
				barsClose = 56;
			case 192:
				camDelta = -0.045;
				hudDelta = -0.02;
				barsClose = 24;
			case 240:
				camDelta = -0.03;
				hudDelta = -0.014;
				barsClose = 30;
			case 241:
				FlxG.camera.zoom = defaultCamZoom;
				camHUD.zoom = 1;
				camZooming = false;
				cobbleStepZoomForceTimer = 0;
				if (cobbleBarsTween != null) cobbleBarsTween.cancel();
				if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();
				if (cobbleCineTopBar != null) cobbleCineTopBar.y = -cobbleCineTopBar.height;
				if (cobbleCineBottomBar != null) cobbleCineBottomBar.y = FlxG.height;
				return;
			default:
				return;
		}

		camDelta = 0;
		hudDelta = 0;
		cobbleStepZoomForceTimer = 0;

		if (cobbleCineTopBar != null && cobbleCineBottomBar != null)
		{
			if (cobbleBarsTween != null) cobbleBarsTween.cancel();
			if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();
			var clampedClose:Float = CoolUtil.boundTo(barsClose, 0, cobbleCineTopBar.height);
			cobbleBarsTween = FlxTween.tween(cobbleCineTopBar, {y: -cobbleCineTopBar.height + clampedClose}, 0.12, {ease: FlxEase.quadOut});
			cobbleBarsTweenBottom = FlxTween.tween(cobbleCineBottomBar, {y: FlxG.height - clampedClose}, 0.12, {ease: FlxEase.quadOut});
		}
	}

	function bumpHudIcons(?peakScale:Float = 1.2):Void
	{
		if (iconP1 == null || iconP2 == null) return;
		if (Math.isNaN(peakScale) || peakScale <= 1) peakScale = 1.2;

		iconP1.scale.set(peakScale, peakScale);
		iconP2.scale.set(peakScale, peakScale);
		iconP1.updateHitbox();
		iconP2.updateHitbox();
	}

	function bopIconAnglesByTick(tick:Int):Void
	{
		iconBopAngle = (tick % 2 == 0) ? 10 : -10;
		if (iconP1 != null) iconP1.angle = iconBopAngle;
		if (iconP2 != null) iconP2.angle = iconBopAngle;
		bumpHudIcons(1.2);
	}

	function updateZoomCinematicBars(elapsed:Float):Void
	{
		if (!zoomCineBarsActive) return;
		if (cobbleCineTopBar == null || cobbleCineBottomBar == null) return;

		if (Math.isNaN(zoomCineBarsZoomRange) || zoomCineBarsZoomRange <= 0) zoomCineBarsZoomRange = 0.35;
		if (Math.isNaN(zoomCineBarsBaseZoom)) zoomCineBarsBaseZoom = defaultCamZoom;
		if (Math.isNaN(zoomCineBarsMaxClose) || zoomCineBarsMaxClose <= 0) zoomCineBarsMaxClose = cobbleCineTopBar.height;
		if (Math.isNaN(zoomCineBarsFollowSpeed) || zoomCineBarsFollowSpeed <= 0) zoomCineBarsFollowSpeed = 6;

		var closeMax:Float = Math.min(zoomCineBarsMaxClose, cobbleCineTopBar.height);
		var zoomPercent:Float = CoolUtil.boundTo((FlxG.camera.zoom - zoomCineBarsBaseZoom) / zoomCineBarsZoomRange, 0, 1);
		var targetClose:Float = closeMax * zoomPercent;
		var lerpT:Float = CoolUtil.boundTo(elapsed * zoomCineBarsFollowSpeed * playbackRate, 0, 1);
		zoomCineBarsCurrentClose = FlxMath.lerp(zoomCineBarsCurrentClose, targetClose, lerpT);

		cobbleCineTopBar.y = -cobbleCineTopBar.height + zoomCineBarsCurrentClose;
		cobbleCineBottomBar.y = FlxG.height - zoomCineBarsCurrentClose;
	}

	function syncCobbleBackgroundToBpm(?force:Bool = false):Void
	{
		if (curStage != 'cobble-creek') return;
		var bpm:Float = Conductor.bpm;
		if (!force && bpm == lastCobbleBpm) return;
		lastCobbleBpm = bpm;

		var applySync = function(spr:BGSprite)
		{
			if (spr == null || spr.animation == null || spr.animation.curAnim == null) return;
			var anim = spr.animation.curAnim;
			var frames = anim.numFrames;
			if (frames < 1) return;

			// One full loop every 2 beats.
			var fps:Int = Math.round(frames * bpm / 120);
			if (fps < 1) fps = 1;
			if (fps > 120) fps = 120;
			anim.frameRate = fps;
		};

		applySync(cobbleBackground);
		applySync(cobbleMidground);
		applySync(cobbleForeground);
	}

	function tryCreateCobbleLayer(paths:Array<String>, prefixes:Array<String>, x:Float, y:Float, scrollX:Float, scrollY:Float):BGSprite
	{
		for (atlasPath in paths)
		{
			try
			{
				var atlas:FlxAtlasFrames = Paths.getSparrowAtlas(atlasPath, 'shared');
				if (atlas == null) atlas = Paths.getSparrowAtlas(atlasPath);
				if (atlas == null) continue;

				var spr:BGSprite = new BGSprite(null, x, y, scrollX, scrollY);
				spr.frames = atlas;

				for (prefix in prefixes)
				{
					try
					{
						spr.animation.addByPrefix(prefix, prefix, 24, true);
						spr.animation.play(prefix);
						if (spr.animation.curAnim != null && spr.animation.curAnim.numFrames > 0)
						{
							spr.active = true;
							return spr;
						}
					}
					catch (_:Dynamic) {}
				}
			}
			catch (_:Dynamic) {}
		}
		return null;
	}

	public function startCountdown():Void
	{
		if(startedCountdown) {
			callOnLuas('onStartCountdown', []);
			return;
		}

		if (curStage == 'cobble-creek')
		{
			cobbleIntroPrepared = false;
			cobbleIntroRunning = false;
			syncCobbleBackgroundToBpm(true);
		}

		inCutscene = false;
		var shouldSkipCountdown:Bool = skipCountdown || (Paths.formatToSongPath(SONG.song) == 'cobble-creek');
		var ret:Dynamic = callOnLuas('onStartCountdown', [], false);
		//XT: Dialogue autoload
		if (ret == FunkinLua.Function_Stop) {
			seenCutscene = true; //Cancel the autoload, the script will most likely handle it
		} else {
			if (dialogueJson != null && isStoryMode && !seenCutscene) {
				seenCutscene = true;
				startDialogue(dialogueJson);
				return;
			}
		//
			if (shouldSkipCountdown || startOnTime > 0) skipArrowStartTween = true;

			generateStaticArrows(0);
			generateStaticArrows(1);
			spawnNoteKeybindHints();
			spawnHotbarKeybindHints();
			for (i in 0...playerStrums.length) {
				setOnLuas('defaultPlayerStrumX' + i, playerStrums.members[i].x);
				setOnLuas('defaultPlayerStrumY' + i, playerStrums.members[i].y);
			}
			for (i in 0...opponentStrums.length) {
				setOnLuas('defaultOpponentStrumX' + i, opponentStrums.members[i].x);
				setOnLuas('defaultOpponentStrumY' + i, opponentStrums.members[i].y);
				//if(ClientPrefs.middleScroll) opponentStrums.members[i].visible = false;
			}

			startedCountdown = true;
			// Enable the classic camera bump by default (some songs may have few/no opponent notes,
			// so relying on opponentNoteHit() to set this can make bumps never trigger).
			if (Paths.formatToSongPath(SONG.song) != 'tutorial')
				camZooming = true;
			Conductor.songPosition = -Conductor.crochet * 5;
			setOnLuas('startedCountdown', true);
			callOnLuas('onCountdownStarted', []);

			var swagCounter:Int = 0;

			if(startOnTime < 0) startOnTime = 0;

			if (startOnTime > 0) {
				// clearNotesBefore(startOnTime); // Unknown identifier removed
				// setSongTime(startOnTime - 350); // Unknown identifier removed
				return;
			}
			else if (shouldSkipCountdown)
			{
				Conductor.songPosition = 0;
				startSong();
				return;
			}

			startTimer = new FlxTimer().start(Conductor.crochet / 1000 / playbackRate, function(tmr:FlxTimer)
			{
				bopIconAnglesByTick(swagCounter);
				if (gf != null && tmr.loopsLeft % Math.round(gfSpeed * gf.danceEveryNumBeats) == 0 && gf.animation.curAnim != null && !gf.animation.curAnim.name.startsWith("sing") && !gf.stunned)
				{
					gf.dance();
				}
				if (tmr.loopsLeft % boyfriend.danceEveryNumBeats == 0 && boyfriend.animation.curAnim != null && !boyfriend.animation.curAnim.name.startsWith('sing') && !boyfriend.stunned)
				{
					boyfriend.dance();
				}
				if (tmr.loopsLeft % dad.danceEveryNumBeats == 0 && dad.animation.curAnim != null && !dad.animation.curAnim.name.startsWith('sing') && !dad.stunned)
				{
					dad.dance();
				}

				var introAssets:Map<String, Array<String>> = new Map<String, Array<String>>();
				introAssets.set('default', ['ready', 'set', 'go']);
				introAssets.set('pixel', ['pixelUI/ready-pixel', 'pixelUI/set-pixel', 'pixelUI/date-pixel']);

				var introAlts:Array<String> = introAssets.get('default');
				var antialias:Bool = ClientPrefs.globalAntialiasing;
				if(isPixelStage) {
					introAlts = introAssets.get('pixel');
					antialias = false;
				}

				// head bopping for bg characters on Mall
				if(curStage == 'mall') {
					if(!ClientPrefs.lowQuality && upperBoppers != null)
						upperBoppers.dance(true);

					if (bottomBoppers != null) bottomBoppers.dance(true);
					if (santa != null) santa.dance(true);
				}

				switch (swagCounter)
				{
					case 0:
						FlxG.sound.play(Paths.sound('intro3' + introSoundsSuffix), 0.6);
					case 1:
						countdownReady = new FlxSprite().loadGraphic(Paths.image(introAlts[0]));
						countdownReady.cameras = [FlxG.camera];
						countdownReady.scrollFactor.set();
						countdownReady.updateHitbox();

						if (PlayState.isPixelStage)
							countdownReady.setGraphicSize(Std.int(countdownReady.width * daPixelZoom));

						countdownReady.screenCenter();
						countdownReady.antialiasing = antialias;
						insert(members.indexOf(notes), countdownReady);
						FlxTween.tween(countdownReady, {/*y: countdownReady.y + 100,*/ alpha: 0}, Conductor.crochet / 1000, {
							ease: FlxEase.cubeInOut,
							onComplete: function(twn:FlxTween)
							{
								remove(countdownReady);
								countdownReady.destroy();
							}
						});
						FlxG.sound.play(Paths.sound('intro2' + introSoundsSuffix), 0.6);
					case 2:
						countdownSet = new FlxSprite().loadGraphic(Paths.image(introAlts[1]));
						countdownSet.cameras = [FlxG.camera];
						countdownSet.scrollFactor.set();

						if (PlayState.isPixelStage)
							countdownSet.setGraphicSize(Std.int(countdownSet.width * daPixelZoom));

						countdownSet.screenCenter();
						countdownSet.antialiasing = antialias;
						insert(members.indexOf(notes), countdownSet);
						FlxTween.tween(countdownSet, {/*y: countdownSet.y + 100,*/ alpha: 0}, Conductor.crochet / 1000, {
							ease: FlxEase.cubeInOut,
							onComplete: function(twn:FlxTween)
							{
								remove(countdownSet);
								countdownSet.destroy();
							}
						});
						FlxG.sound.play(Paths.sound('intro1' + introSoundsSuffix), 0.6);
					case 3:
						countdownGo = new FlxSprite().loadGraphic(Paths.image(introAlts[2]));
						countdownGo.cameras = [FlxG.camera];
						countdownGo.scrollFactor.set();

						if (PlayState.isPixelStage)
							countdownGo.setGraphicSize(Std.int(countdownGo.width * daPixelZoom));

						countdownGo.updateHitbox();

						countdownGo.screenCenter();
						countdownGo.antialiasing = antialias;
						insert(members.indexOf(notes), countdownGo);
						FlxTween.tween(countdownGo, {/*y: countdownGo.y + 100,*/ alpha: 0}, Conductor.crochet / 1000, {
							ease: FlxEase.cubeInOut,
							onComplete: function(twn:FlxTween)
							{
								remove(countdownGo);
								countdownGo.destroy();
							}
						});
						FlxG.sound.play(Paths.sound('introGo' + introSoundsSuffix), 0.6);
					case 4:
				}

				notes.forEachAlive(function(note:Note) {
					if(ClientPrefs.opponentStrums || note.mustPress)
					{
						note.copyAlpha = false;
						note.alpha = note.multAlpha;
						if(ClientPrefs.middleScroll && !note.mustPress) {
							note.alpha *= 0.35;
						}
					}
				});
				callOnLuas('onCountdownTick', [swagCounter]);

				swagCounter += 1;
				// generateSong('fresh');
			}, 5);
		}
	}

	public function startSong():Void
	{
		startingSong = false;
		bopIconAnglesByTick(curBeat);

		// previousFrameTime = FlxG.game.ticks; // Unknown identifier removed
		// lastReportedPlayheadPosition = 0; // Unknown identifier removed

		FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), ClientPrefs.getGameplayMusicVolume(), false);
		FlxG.sound.music.pitch = playbackRate;
		FlxG.sound.music.onComplete = finishSong.bind();
		vocals.volume = ClientPrefs.getGameplayMusicVolume();
		vocals.play();
		showSongToast(PlayState.SONG.song);

		if(startOnTime > 0)
		{
			// setSongTime(startOnTime - 500); // Unknown identifier removed
		}
		startOnTime = 0;

		if(paused) {
			//trace('Oopsie doopsie! Paused sound');
			FlxG.sound.music.pause();
			vocals.pause();
		}

		// Song duration in a float, useful for the time left feature
		songLength = FlxG.sound.music.length;
		updateWindowTitleTick(true);
		FlxTween.tween(timeBar, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		FlxTween.tween(timeTxt, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		if (mcTimeBar != null) {
			FlxTween.tween(mcTimeBar, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		}
		if (mcTimeBarBG != null) {
			FlxTween.tween(mcTimeBarBG, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		}
		if (mcTimeBarOutline != null) {
			FlxTween.tween(mcTimeBarOutline, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		}
		if (songTimeTxt != null) {
			FlxTween.tween(songTimeTxt, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		}

		switch(curStage)
		{
			case 'tank':
				if(!ClientPrefs.lowQuality) tankWatchtower.dance();
				foregroundSprites.forEach(function(spr:BGSprite)
				{
					spr.dance();
				});
		}

		#if desktop
		// Updating Discord Rich Presence (with Time Left)
		DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter(), true, songLength);
		#end
		setOnLuas('songLength', songLength);
		callOnLuas('onSongStart', []);
	}

	private inline function nameFromSong(songName:String):String
	{
		return (songName != null && songName.length > 0) ? songName : curSong;
	}

	private function getSongCreatorFromCredits(songName:String):String
	{
		var name:String = (songName != null && songName.length > 0) ? songName : curSong;
		if (name == null || name.length <= 0) return null;

		var creator:String = null;
		var songPath:String = Paths.formatToSongPath(name);

		// Global credits mapping file (one file for all songs): assets/preload/data/Song credits.txt
		// Expected line format: Creator-<songPath>
		try {
			var globalRaw:String = Paths.getTextFromFile('data/Song credits.txt');
			if (globalRaw != null) {
				var suffix:String = '-' + songPath;
				var linesG:Array<String> = globalRaw.split('\n');
				for (l in linesG) {
					var s:String = StringTools.trim(l);
					if (s == null || s.length <= 0) continue;
					if (s.startsWith('#') || s.startsWith('//')) continue;
					var sLower:String = s.toLowerCase();
					if (sLower.endsWith(suffix)) {
						creator = StringTools.trim(s.substr(0, s.length - suffix.length));
						if (creator != null && creator.length > 0) break;
					}
				}
			}
		} catch(e:Dynamic) {
			// ignore, fallback to per-song files
		}

		var creditsKeys:Array<String> = [
			// Simplest: drop it directly in assets/preload/data/<song>.txt
			'data/' + songPath + '.txt',
			// Other supported layouts (fallbacks)
			'data/Song credits/' + songPath + '.txt',
			'data/' + songPath + '/Song credits.txt',
			'data/credits/' + songPath + '.txt',
			'data/' + songPath + '/credits.txt',
			'data/credits/' + songPath + '/credits.txt'
		];
		for (creditsKey in creditsKeys)
		{
			if (creator != null && creator.length > 0) break;
			var creditsRaw:String = null;
			try {
				creditsRaw = Paths.getTextFromFile(creditsKey);
			} catch(e:Dynamic) {
				creditsRaw = null;
			}
			if (creditsRaw == null) continue;
			var lines:Array<String> = creditsRaw.split('\n');
			for (l in lines)
			{
				var s:String = StringTools.trim(l);
				if (s != null && s.length > 0) {
					creator = s;
					break;
				}
			}
		}

		return (creator != null && creator.length > 0) ? creator : null;
	}

	private function updateWindowTitleForSong(songName:String):Void
	{
		#if desktop
		try {
			if (baseWindowTitle == null || baseWindowTitle.length <= 0) {
				var rawTitle:String = null;
				try {
					rawTitle = Application.current.meta.get('title');
				} catch(e:Dynamic) {
					rawTitle = null;
				}
				if (rawTitle == null || rawTitle.length <= 0) rawTitle = Application.current.window.title;
				if (rawTitle != null) {
					var sepIndex:Int = rawTitle.indexOf(' | ');
					baseWindowTitle = (sepIndex >= 0) ? rawTitle.substr(0, sepIndex) : rawTitle;
				}
			}
			var name:String = (songName != null && songName.length > 0) ? songName : curSong;
			if (name == null || name.length <= 0) return;
			var creator:String = getSongCreatorFromCredits(name);
			windowTitleSong = name;
			windowTitleCreator = creator;
			windowTitleLastSecond = -1;
			windowTitleLastTotalSecond = -1;
			updateWindowTitleTick(true);
		} catch(e:Dynamic) {
			// ignore
		}
		#end
	}

	private function beginWindowTitleForSong(songName:String):Void
	{
		updateWindowTitleForSong(songName);
	}

	private inline function safeSecondsFromMs(ms:Float):Int
	{
		var s:Int = Math.floor(ms / 1000);
		return (s < 0) ? 0 : s;
	}

	private function updateWindowTitleTick(force:Bool = false):Void
	{
		#if desktop
		try {
			if (Application.current == null || Application.current.window == null) return;
			if (baseWindowTitle == null || baseWindowTitle.length <= 0) {
				var rawTitle:String = null;
				try {
					rawTitle = Application.current.meta.get('title');
				} catch(e:Dynamic) {
					rawTitle = null;
				}
				if (rawTitle == null || rawTitle.length <= 0) rawTitle = Application.current.window.title;
				if (rawTitle != null) {
					var sepIndex:Int = rawTitle.indexOf(' | ');
					baseWindowTitle = (sepIndex >= 0) ? rawTitle.substr(0, sepIndex) : rawTitle;
				}
			}
			if (windowTitleSong == null || windowTitleSong.length <= 0) return;

			var curTime:Float = Conductor.songPosition - ClientPrefs.noteOffset;
			if (curTime < 0) curTime = 0;
			var elapsedSeconds:Int = safeSecondsFromMs(curTime);
			var totalSeconds:Int = (songLength > 0) ? safeSecondsFromMs(songLength) : 0;
			if (!force && elapsedSeconds == windowTitleLastSecond && totalSeconds == windowTitleLastTotalSecond) return;
			windowTitleLastSecond = elapsedSeconds;
			windowTitleLastTotalSecond = totalSeconds;

			var leftSeconds:Int = totalSeconds - elapsedSeconds;
			if (leftSeconds < 0) leftSeconds = 0;

			var elapsedStr:String = FlxStringUtil.formatTime(elapsedSeconds, false);
			var totalStr:String = FlxStringUtil.formatTime(totalSeconds, false);
			var leftStr:String = FlxStringUtil.formatTime(leftSeconds, false);

			var title:String = (baseWindowTitle != null && baseWindowTitle.length > 0) ? baseWindowTitle : '';
			if (title.length > 0) title += ' | ';
			title += windowTitleSong;
			if (windowTitleCreator != null && windowTitleCreator.length > 0) title += ' | By: ' + windowTitleCreator;
			title += ' | ' + elapsedStr + '/' + totalStr;
			title += ' | Left: ' + leftStr;

			Application.current.window.title = title;
		} catch(e:Dynamic) {
			// ignore
		}
		#end
	}

	private function showSongToast(?toastSongName:String):Void
	{
		var name:String = (toastSongName != null && toastSongName.length > 0) ? toastSongName : curSong;
		if (name == null || name.length <= 0) return;

		var toastDelay:Float = 0.6;
		var toastSlideTime:Float = 0.85;
		var toastHoldTime:Float = 3.0;
		var toastScale:Float = 1.5;
		var toastIconBpm:Float = 100;

		// Clean up any previous toast
		if (songToastTweenIn != null) {
			songToastTweenIn.cancel();
			songToastTweenIn = null;
		}
		if (songToastTweenOut != null) {
			songToastTweenOut.cancel();
			songToastTweenOut = null;
		}
		if (songToastTimer != null) {
			songToastTimer.cancel();
			songToastTimer = null;
		}
		if (songToastIconBumpTimer != null) {
			songToastIconBumpTimer.cancel();
			songToastIconBumpTimer = null;
		}
		if (songToastIconBumpTween != null) {
			songToastIconBumpTween.cancel();
			songToastIconBumpTween = null;
		}
		songToastIcon = null;
		if (songToast != null) {
			remove(songToast, true);
			songToast.destroy();
			songToast = null;
		}

		var marginX:Int = 12;
		var marginY:Int = 28;
		var baseFontSize:Int = 16;
		var minFontSize:Int = 4;

		songToast = new FlxSpriteGroup();
		songToast.scrollFactor.set(0, 0);
		songToast.cameras = [camHUD];

		// Credits: read from credits txt (first non-empty line = creator)
		var displayText:String = name;
		var creator:String = getSongCreatorFromCredits(name);
		if (creator != null && creator.length > 0) displayText = creator + '-' + name;

		// Background: prefer the provided Minecraft-style toast image.
		var toastBg:FlxSprite = new FlxSprite();
		var toastGraphic = Paths.image('Song_toast', 'preload');
		if (toastGraphic == null) toastGraphic = Paths.image('Song_toast');
		if (toastGraphic != null)
		{
			toastBg.loadGraphic(toastGraphic);
			toastBg.setGraphicSize(Std.int(toastBg.width * toastScale), Std.int(toastBg.height * toastScale));
			toastBg.updateHitbox();
			toastBg.scrollFactor.set(0, 0);
		}
		else
		{
			// Fallback if missing
			toastBg.makeGraphic(Std.int(160 * toastScale), Std.int(32 * toastScale), FlxColor.BLACK);
			toastBg.alpha = 0.75;
			toastBg.scrollFactor.set(0, 0);
		}

		// Optional left icon (before text). Prefer creator icon from credits.
		var toastIcon:FlxSprite = null;
		var iconGraphic:FlxGraphic = null;
		if (creator != null && creator.length > 0)
		{
			// Main: assets/preload/images/credits/<Creator>.png
			iconGraphic = Paths.image('credits/' + creator, 'preload');
			if (iconGraphic == null) iconGraphic = Paths.image('credits/' + creator);
			// Alternate folder name some people use
			if (iconGraphic == null) iconGraphic = Paths.image('credits/Song credit icons/' + creator, 'preload');
			if (iconGraphic == null) iconGraphic = Paths.image('credits/Song credit icons/' + creator);
		}
		// Fallbacks if creator icon isn't found
		if (iconGraphic == null) iconGraphic = Paths.image('Song_toast_icon', 'preload');
		if (iconGraphic == null) iconGraphic = Paths.image('Song_toast_icon');
		if (iconGraphic == null) iconGraphic = Paths.image('achievements/toastie', 'preload');
		if (iconGraphic == null) iconGraphic = Paths.image('achievements/toastie');
		if (iconGraphic != null)
		{
			toastIcon = new FlxSprite();
			toastIcon.loadGraphic(iconGraphic);
			var iconSize:Int = Std.int((toastBg.height - Math.max(6, Std.int(10 * toastScale))) * 1.12);
			if (iconSize > Std.int(toastBg.height)) iconSize = Std.int(toastBg.height);
			if (iconSize > 0)
			{
				toastIcon.setGraphicSize(iconSize, iconSize);
				toastIcon.updateHitbox();
			}
			toastIcon.centerOrigin();
			// Use centered offset so scaling doesn't shift perceived position
			toastIcon.offset.set(toastIcon.frameWidth * 0.5, toastIcon.frameHeight * 0.5);
			toastIcon.scrollFactor.set(0, 0);
		}

		var padLeft:Float = Math.max(8, 10 * toastScale);
		var padRight:Float = Math.max(8, 10 * toastScale);
		var padY:Float = Math.max(6, 8 * toastScale);
		var iconGap:Float = Math.max(6, 8 * toastScale);
		var textX:Float = padLeft;
		if (toastIcon != null) textX = padLeft + toastIcon.width + iconGap;
		var maxTextW:Float = Math.max(10, toastBg.width - textX - padRight);
		var maxTextH:Float = Math.max(10, toastBg.height - (padY * 2));

		// Text: left-aligned after icon; wraps to a second line when needed, shrinking to always fit.
		var toastText:FlxText = new FlxText(0, 0, maxTextW, displayText, baseFontSize);
		toastText.setFormat(Paths.font('Minecraftia.ttf'), baseFontSize, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		toastText.borderSize = 1.5;
		toastText.scrollFactor.set(0, 0);
		toastText.wordWrap = true;
		toastText.fieldWidth = maxTextW;
		toastText.scale.set(1, 1);
		toastText.updateHitbox();

		// If creator-song doesn't fit as one line, split into two lines: creator-\n song
		if (creator != null && creator.length > 0 && toastText.textField != null)
		{
			if (toastText.textField.textWidth > maxTextW)
			{
				toastText.text = creator + '-\n' + name;
				toastText.fieldWidth = maxTextW;
				toastText.updateHitbox();
			}
		}

		var curSize:Int = baseFontSize;
		while (curSize > minFontSize && toastText.textField != null &&
			(toastText.textField.textWidth > maxTextW || toastText.textField.textHeight > maxTextH))
		{
			curSize--;
			toastText.setFormat(Paths.font('Minecraftia.ttf'), curSize, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			toastText.fieldWidth = maxTextW;
			toastText.updateHitbox();
		}
		toastText.updateHitbox();

		toastText.x = Math.round(textX);
		toastText.y = Math.round((toastBg.height - toastText.height) * 0.5);
		toastText.fieldWidth = maxTextW;

		if (toastIcon != null)
		{
			// Because offset is centered, x/y here represent the icon's center point.
			toastIcon.x = Math.round(padLeft + (toastIcon.width * 0.5));
			toastIcon.y = Math.round(toastBg.height * 0.5);
			songToastIcon = toastIcon;
			songToastIconBaseCX = toastIcon.x;
			songToastIconBaseCY = toastIcon.y;
			songToastIconBaseScaleX = toastIcon.scale.x;
			songToastIconBaseScaleY = toastIcon.scale.y;
		}

		songToast.add(toastBg);
		if (toastIcon != null) songToast.add(toastIcon);
		songToast.add(toastText);

		var endX:Float = FlxG.width - toastBg.width - marginX;
		var offX:Float = FlxG.width + marginX;
		songToast.x = offX;
		songToast.y = marginY;

		add(songToast);

		// 100 BPM icon bump (independent of song BPM)
		if (songToastIcon != null && toastIconBpm > 0)
		{
			var interval:Float = 60 / toastIconBpm;
			new FlxTimer().start(toastDelay, function(_)
			{
				if (songToastIcon == null) return;
				songToastIconBumpTimer = new FlxTimer().start(interval, function(_)
				{
					if (songToastIcon == null) return;
					if (songToastIconBumpTween != null) {
						songToastIconBumpTween.cancel();
						songToastIconBumpTween = null;
					}
					var peakX:Float = songToastIconBaseScaleX * 1.22;
					var peakY:Float = songToastIconBaseScaleY * 1.22;
					// Snap to peak instantly, then ease back slowly.
					songToastIcon.scale.set(peakX, peakY);
					songToastIconBumpTween = FlxTween.tween(songToastIcon.scale, {x: songToastIconBaseScaleX, y: songToastIconBaseScaleY}, 0.30, {
						ease: FlxEase.sineOut,
						onComplete: function(_)
						{
							songToastIconBumpTween = null;
						}
					});
				}, 0);
			});
		}
		songToastTweenIn = FlxTween.tween(songToast, {x: endX}, toastSlideTime, {
			startDelay: toastDelay,
			ease: FlxEase.cubeOut,
			onComplete: function(_)
			{
				songToastTweenIn = null;
				songToastTimer = new FlxTimer().start(toastHoldTime, function(_)
				{
					songToastTimer = null;
					songToastTweenOut = FlxTween.tween(songToast, {x: offX}, toastSlideTime, {
						ease: FlxEase.cubeIn,
						onComplete: function(_)
						{
							songToastTweenOut = null;
							if (songToastIconBumpTimer != null) {
								songToastIconBumpTimer.cancel();
								songToastIconBumpTimer = null;
							}
							if (songToastIconBumpTween != null) {
								songToastIconBumpTween.cancel();
								songToastIconBumpTween = null;
							}
							songToastIcon = null;
							if (songToast != null) {
								remove(songToast, true);
								songToast.destroy();
								songToast = null;
							}
						}
					});
				});
			}
		});
	}

	var debugNum:Int = 0;
	private var noteTypeMap:Map<String, Bool> = new Map<String, Bool>();
	private var eventPushedMap:Map<String, Bool> = new Map<String, Bool>();
	private function generateSong(dataPath:String):Void
	{
		// FlxG.log.add(ChartParser.parse());
		songSpeedType = ClientPrefs.getGameplaySetting('scrolltype','multiplicative');

		switch(songSpeedType)
		{
			case "multiplicative":
				songSpeed = SONG.speed * ClientPrefs.getGameplaySetting('scrollspeed', 1);
			case "constant":
				songSpeed = ClientPrefs.getGameplaySetting('scrollspeed', 1);
		}

		var songData = SONG;
		Conductor.changeBPM(songData.bpm);

		curSong = songData.song;

		try {
			if (SONG.needsVoices)
				vocals = new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song));
			else
				vocals = new FlxSound();

			vocals.pitch = playbackRate;
			FlxG.sound.list.add(vocals);
			FlxG.sound.list.add(new FlxSound().loadEmbedded(Paths.inst(PlayState.SONG.song)));
		} catch (e:Dynamic) {
			failToLoadSong('Failed to load song audio for "' + PlayState.SONG.song + '":\n' + Std.string(e));
			return;
		}

		notes = new FlxTypedGroup<Note>();
		add(notes);

		var noteData:Array<SwagSection>;

		// NEW SHIT
		noteData = songData.notes;

		var playerCounter:Int = 0;

		var daBeats:Int = 0; // Not exactly representative of 'daBeats' lol, just how much it has looped

		var songName:String = Paths.formatToSongPath(SONG.song);
		var file:String = Paths.json(songName + '/events');
		#if MODS_ALLOWED
		if (FileSystem.exists(Paths.modsJson(songName + '/events')) || FileSystem.exists(file))
		#else
		if (OpenFlAssets.exists(file))
		#end
		{
			var eventsSong = Song.loadFromJson('events', songName);
			var eventsData:Array<Dynamic> = (eventsSong != null && eventsSong.events != null) ? eventsSong.events : [];
			for (event in eventsData) //Event Notes
			{
				for (i in 0...event[1].length)
				{
					var newEventNote:Array<Dynamic> = [event[0], event[1][i][0], event[1][i][1], event[1][i][2]];
					var subEvent:EventNote = {
						strumTime: newEventNote[0] + ClientPrefs.noteOffset,
						event: newEventNote[1],
						value1: newEventNote[2],
						value2: newEventNote[3]
					};
					eventNotes.push(subEvent);
					eventPushed(subEvent);
				}
			}
		}

		for (section in noteData)
		{
			for (songNotes in section.sectionNotes)
			{
				var daStrumTime:Float = songNotes[0];
				var daNoteData:Int = Std.int(songNotes[1] % 4);

				var gottaHitNote:Bool = section.mustHitSection;

				if (songNotes[1] > 3)
				{
					gottaHitNote = !section.mustHitSection;
				}

				var oldNote:Note;
				if (unspawnNotes.length > 0)
					oldNote = unspawnNotes[Std.int(unspawnNotes.length - 1)];
				else
					oldNote = null;

				var swagNote:Note = new Note(daStrumTime, daNoteData, oldNote);
				swagNote.mustPress = gottaHitNote;
				PlayState.applySideSkinsToNote(swagNote, swagNote.mustPress);
				swagNote.sustainLength = songNotes[2];
				swagNote.gfNote = (section.gfSection && (songNotes[1]<4));
				swagNote.noteType = songNotes[3];
				if(!Std.isOfType(songNotes[3], String)) swagNote.noteType = editors.ChartingState.noteTypeList[songNotes[3]]; //Backward compatibility + compatibility with Week 7 charts

				swagNote.scrollFactor.set();

				var susLength:Float = swagNote.sustainLength;

				susLength = susLength / Conductor.stepCrochet;
				unspawnNotes.push(swagNote);

				var floorSus:Int = Math.floor(susLength);
				if(floorSus > 0) {
					for (susNote in 0...floorSus+1)
					{
						oldNote = unspawnNotes[Std.int(unspawnNotes.length - 1)];

						var sustainNote:Note = new Note(daStrumTime + (Conductor.stepCrochet * susNote) + (Conductor.stepCrochet / FlxMath.roundDecimal(songSpeed, 2)), daNoteData, oldNote, true);
						sustainNote.mustPress = gottaHitNote;
						PlayState.applySideSkinsToNote(sustainNote, sustainNote.mustPress);
						sustainNote.gfNote = (section.gfSection && (songNotes[1]<4));
						sustainNote.noteType = swagNote.noteType;
						sustainNote.scrollFactor.set();
						swagNote.tail.push(sustainNote);
						sustainNote.parent = swagNote;
						unspawnNotes.push(sustainNote);

						if (sustainNote.mustPress)
						{
							sustainNote.x += FlxG.width / 2; // general offset
						}
						else if(ClientPrefs.middleScroll)
						{
							sustainNote.x += 310;
							if(daNoteData > 1) //Up and Right
							{
								sustainNote.x += FlxG.width / 2 + 25;
							}
						}
					}
				}

				if (swagNote.mustPress)
				{
					swagNote.x += FlxG.width / 2; // general offset
				}
				else if(ClientPrefs.middleScroll)
				{
					swagNote.x += 310;
					if(daNoteData > 1) //Up and Right
					{
						swagNote.x += FlxG.width / 2 + 25;
					}
				}

				if(!noteTypeMap.exists(swagNote.noteType)) {
					noteTypeMap.set(swagNote.noteType, true);
				}
			}
			daBeats += 1;
		}
		for (event in songData.events) //Event Notes
		{
			for (i in 0...event[1].length)
			{
				var newEventNote:Array<Dynamic> = [event[0], event[1][i][0], event[1][i][1], event[1][i][2]];
				var subEvent:EventNote = {
					strumTime: newEventNote[0] + ClientPrefs.noteOffset,
					event: newEventNote[1],
					value1: newEventNote[2],
					value2: newEventNote[3]
				};
				eventNotes.push(subEvent);
				eventPushed(subEvent);
			}
		}

		// trace(unspawnNotes.length);
		// playerCounter += 1;

		unspawnNotes.sort(sortByTime);
		generatedMusic = true;
	}

	private function failToLoadSong(message:String):Void
	{
		if (songLoadFailed) return;
		songLoadFailed = true;
		transitioning = true;
		canPause = false;
		endingSong = true;
		updateTime = false;
		try {
			if (FlxG.sound.music != null) FlxG.sound.music.stop();
		} catch (_:Dynamic) {}
		try {
			if (vocals != null) vocals.stop();
		} catch (_:Dynamic) {}

		var fullMsg = 'Missing/invalid song assets.\n\n' + message;
		if (Song.lastLoadError != null) fullMsg += '\n\nChart load error: ' + Song.lastLoadError;
		MusicBeatState.switchState(new ErrorState(fullMsg, (isStoryMode ? MusicBeatState.STORYMODE_STATE : MusicBeatState.FREEPLAY_STATE)));
	}

	function eventPushed(event:EventNote) {
		switch(event.event) {
			case 'Change Character':
				var charType:Int = 0;
				switch(event.value1.toLowerCase()) {
					case 'gf' | 'girlfriend' | '1':
						charType = 2;
					case 'dad' | 'opponent' | '0':
						charType = 1;
					default:
						charType = Std.parseInt(event.value1);
						if(Math.isNaN(charType)) charType = 0;
				}

				var newCharacter:String = event.value2;
				addCharacterToList(newCharacter, charType);
		}

		if(!eventPushedMap.exists(event.event)) {
			eventPushedMap.set(event.event, true);
		}
	}

	function eventNoteEarlyTrigger(event:EventNote):Float {
		var returnedValue:Null<Float> = callOnLuas('eventEarlyTrigger', [event.event, event.value1, event.value2, event.strumTime], [], [0]);
		if(returnedValue != null && returnedValue != 0 && returnedValue != FunkinLua.Function_Continue) {
			return returnedValue;
		}
		return 0;
	}

	function sortByTime(Obj1:Dynamic, Obj2:Dynamic):Int
	{
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1.strumTime, Obj2.strumTime);
	}

	function sortByRenderOrder(Order:Int, Obj1:Note, Obj2:Note):Int
	{
		// Draw sustain notes after regular notes so sustains stay in front.
		if (Obj1.isSustainNote != Obj2.isSustainNote)
		{
			return Obj1.isSustainNote ? 1 : -1;
		}

		var result:Int = FlxSort.byValues(Order, Obj1.y, Obj2.y);
		if (result == 0)
		{
			result = FlxSort.byValues(Order, Obj1.strumTime, Obj2.strumTime);
		}
		return result;
	}

	public var skipArrowStartTween:Bool = false; //for lua
	private function generateStaticArrows(player:Int):Void
	{
		for (i in 0...4)
		{
			// FlxG.log.add(i);
			var targetAlpha:Float = 1;
			if (player < 1)
			{
				if(!ClientPrefs.opponentStrums) targetAlpha = 0;
				else if(ClientPrefs.middleScroll) targetAlpha = 0.35;
			}

			var babyArrow:StrumNote = new StrumNote(ClientPrefs.middleScroll ? STRUM_X_MIDDLESCROLL : STRUM_X, strumLine.y, i, player);
			babyArrow.downScroll = ClientPrefs.downScroll;
			if (!isStoryMode && !skipArrowStartTween)
			{
				//babyArrow.y -= 10;
				babyArrow.alpha = 0;
				FlxTween.tween(babyArrow, {/*y: babyArrow.y + 10,*/ alpha: targetAlpha}, 1, {ease: FlxEase.circOut, startDelay: 0.5 + (0.2 * i)});
			}
			else
			{
				babyArrow.alpha = targetAlpha;
			}

			if (player == 1)
			{
				playerStrums.add(babyArrow);
			}
			else
			{
				if(ClientPrefs.middleScroll)
				{
					babyArrow.x += 310;
					if(i > 1) { //Up and Right
						babyArrow.x += FlxG.width / 2 + 25;
					}
				}
				opponentStrums.add(babyArrow);
			}

			strumLineNotes.add(babyArrow);
			babyArrow.postAddedToGroup();
		}
	}

	override function openSubState(SubState:FlxSubState)
	{
		if (paused)
		{
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.pause();
				vocals.pause();
			}

			if (startTimer != null && !startTimer.finished)
				startTimer.active = false;
			if (finishTimer != null && !finishTimer.finished)
				finishTimer.active = false;
			if (songSpeedTween != null)
				songSpeedTween.active = false;

			if(carTimer != null) carTimer.active = false;

			var chars:Array<Character> = [boyfriend, gf, dad];
			for (char in chars) {
				if(char != null && char.colorTween != null) {
					char.colorTween.active = false;
				}
			}

			for (tween in modchartTweens) {
				tween.unwrap().active = false; //XT
			}
			for (timer in modchartTimers) {
				timer.active = false;
			}

			#if VIDEOS_ALLOWED
			// Keep background video in sync with pause.
			if (stageVideoSprite != null) {
				stageVideoPausedByGame = true;
				pauseStageVideo();
			}
			#end
		}

		super.openSubState(SubState);
	}

	override function closeSubState()
	{
		if (paused)
		{
			if (FlxG.sound.music != null && !startingSong)
			{
				resyncVocals();
			}

			if (startTimer != null && !startTimer.finished)
				startTimer.active = true;
			if (finishTimer != null && !finishTimer.finished)
				finishTimer.active = true;
			if (songSpeedTween != null)
				songSpeedTween.active = true;

			if(carTimer != null) carTimer.active = true;

			var chars:Array<Character> = [boyfriend, gf, dad];
			for (char in chars) {
				if(char != null && char.colorTween != null) {
					char.colorTween.active = true;
				}
			}

			for (tween in modchartTweens) {
				tween.unwrap().active = true; //XT
			}
			for (timer in modchartTimers) {
				timer.active = true;
			}
			paused = false;
			callOnLuas('onResume', []);

			#if VIDEOS_ALLOWED
			if (stageVideoSprite != null && stageVideoPausedByGame) {
				stageVideoPausedByGame = false;
				resumeStageVideo();
			}
			#end

			#if desktop
			if (startTimer != null && startTimer.finished)
			{
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter(), true, songLength - Conductor.songPosition - ClientPrefs.noteOffset);
			}
			else
			{
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
			}
			#end
		}

		super.closeSubState();
	}

	override public function onFocus():Void
	{
		#if desktop
		if (health > 0 && !paused)
		{
			if (Conductor.songPosition > 0.0)
			{
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter(), true, songLength - Conductor.songPosition - ClientPrefs.noteOffset);
			}
			else
			{
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
			}
		}
		#end

		#if VIDEOS_ALLOWED
		if (stageVideoSprite != null)
		{
			// Some video backends may resume on focus changes; keep it consistent.
			if (paused || stageVideoPausedByGame)
			{
				pauseStageVideo();
			}
			else if (stageVideoPausedByFocus)
			{
				stageVideoPausedByFocus = false;
				resumeStageVideo();
			}
		}
		#end

		super.onFocus();
	}

	override public function onFocusLost():Void
	{
		#if desktop
		if (health > 0 && !paused)
		{
			DiscordClient.changePresence("Paused", SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		}
		#end

		#if VIDEOS_ALLOWED
		if (stageVideoSprite != null)
		{
			// Keep stage video paused when the window loses focus.
			if (!paused && !stageVideoPausedByGame)
			{
				stageVideoPausedByFocus = true;
			}
			pauseStageVideo();
		}
		#end

		super.onFocusLost();
	}

	function resyncVocals():Void
	{
		if(finishTimer != null) return;

		vocals.pause();

		FlxG.sound.music.play();
		FlxG.sound.music.pitch = playbackRate;
		Conductor.songPosition = FlxG.sound.music.time;
		if (Conductor.songPosition <= vocals.length)
		{
			vocals.time = Conductor.songPosition;
			vocals.pitch = playbackRate;
		}
		vocals.play();
	}

	public var paused:Bool = false;
	public var canReset:Bool = true;
	var startedCountdown:Bool = false;
	var canPause:Bool = true;
	var limoSpeed:Float = 0;

	override public function update(elapsed:Float)
	{
			if (damageFxCooldown > 0) {
				damageFxCooldown -= elapsed;
				if (damageFxCooldown < 0) damageFxCooldown = 0;
			}
			// Passive regen: removes "heal on hit" and instead heals very slowly over time.
			// Combo bonus: if combo >= 60, heal slightly faster.
			if (!paused && startedCountdown && !inCutscene && !endingSong && health > 0 && health < 2) {
				var healMult:Float = (combo >= iconComboWinThreshold) ? PASSIVE_HEAL_COMBO_MULT : 1.0;
				health = FlxMath.bound(health + (elapsed * PASSIVE_HEAL_PER_SECOND * healMult), 0, 2);
			}
			// Minecraft XP bar = potion/item usage meter
			updateMcUseMeter(elapsed);

			// Update Minecraft-style time bar text
			if (songTimeTxt != null && SONG != null && songLength > 0 && ClientPrefs.timeBarType != 'Disabled') {
				if (ClientPrefs.timeBarType == 'Song Name') {
					songTimeTxt.text = SONG.song;
				} else {
					var curTime:Float = Conductor.songPosition - ClientPrefs.noteOffset;
					if (curTime < 0) curTime = 0;
					var songCalc:Float = (songLength - curTime);
					if (ClientPrefs.timeBarType == 'Time Elapsed') songCalc = curTime;
					if (songCalc < 0) songCalc = 0;

					var secondsShown:Int = Math.floor(songCalc / 1000);
					if (secondsShown < 0) secondsShown = 0;
					var totalSeconds:Int = Math.floor(songLength / 1000);
					if (totalSeconds < 0) totalSeconds = 0;

					var shownStr:String = FlxStringUtil.formatTime(secondsShown, false);
					var totalStr:String = FlxStringUtil.formatTime(totalSeconds, false);
					songTimeTxt.text = SONG.song + "  " + shownStr + " / " + totalStr;
				}
			}
			if (mcTimeBar != null && songLength > 0 && ClientPrefs.timeBarType != 'Disabled')
			{
				var curTime:Float = Conductor.songPosition - ClientPrefs.noteOffset;
				if (curTime < 0) curTime = 0;
				var pct:Float = FlxMath.bound(curTime / songLength, 0, 1);
				var desiredW:Float = Math.round(mcTimeBar.frameWidth * pct);
				var cr = mcTimeBar.clipRect;
				if (cr == null || cr.width != desiredW) {
					mcTimeBar.clipRect = new FlxRect(0, 0, desiredW, mcTimeBar.frameHeight);
				}
				mcTimeBar.visible = !ClientPrefs.hideHud;
			}
			// Keep Minecraft HUD positioned correctly (hotbar stack reacts to up/downscroll; timebar stays fixed)
			updateMcMinecraftHudLayout();
			updateMcVignetteLayout();
			updateLowHealthVignette(elapsed);
			ensureVignettesOnTop();
			updateWindowTitleTick(false);

			// Minecraft hotbar controls + layout
			if (mcHotbarVert != null && mcHotbarSelectorVert != null)
			{
				var wheel:Int = FlxG.mouse.wheel;
				if (wheel != 0)
				{
					// With slot 1 at the TOP and 9 at the BOTTOM:
					// scroll UP should move toward slot 1 (index 0), scroll DOWN toward slot 9 (index 8).
					var step:Int = (wheel > 0) ? -1 : 1;
					mcHotbarSelected += step;
					mcHotbarSelected = mcHotbarSelected % MC_HOTBAR_SLOTS;
					if (mcHotbarSelected < 0) mcHotbarSelected += MC_HOTBAR_SLOTS;
				}
				if (FlxG.keys.justPressed.ONE) mcHotbarSelected = 0;
				else if (FlxG.keys.justPressed.TWO) mcHotbarSelected = 1;
				else if (FlxG.keys.justPressed.THREE) mcHotbarSelected = 2;
				else if (FlxG.keys.justPressed.FOUR) mcHotbarSelected = 3;
				else if (FlxG.keys.justPressed.FIVE) mcHotbarSelected = 4;
				else if (FlxG.keys.justPressed.SIX) mcHotbarSelected = 5;
				else if (FlxG.keys.justPressed.SEVEN) mcHotbarSelected = 6;
				else if (FlxG.keys.justPressed.EIGHT) mcHotbarSelected = 7;
				else if (FlxG.keys.justPressed.NINE) mcHotbarSelected = 8;
				mcHotbarPrevSelected = mcHotbarSelected;

				// Use item/potion
				if (FlxG.keys.justPressed.SPACE) {
					mcConsumeUseMeter(mcGetUseCostForSlot(mcHotbarSelected));
				}
			}
			       // --- Update Minecraft-style HP bar ---
				   if (mcHpSquares != null && mcHpSquares.length == MC_HP_SQUARES && mcHpSquaresBg != null && mcHpSquaresBg.length == MC_HP_SQUARES) {
					       mcHpShakeTime += elapsed;
					       var hp:Float = FlxMath.bound(health, 0, 2); // FNF health is 0-2
					       var hpHalves:Int = Math.round(hp * 10); // 0..20 halves

					       // Low HP shake (Minecraft-like jitter): <=3 hearts (6 halves), <=2 hearts (4 halves)
					       var shakeAmp:Float = 0;
					       var shakeFreq:Float = 0;
					       if (hpHalves <= 4) {
						       shakeAmp = 3.2;
						       shakeFreq = 28;
					       } else if (hpHalves <= 6) {
						       shakeAmp = 2.0;
						       shakeFreq = 22;
					       }

					       var fullW:Float = MC_HP_SQUARE_SIZE;
					       var halfW:Float = fullW / 2;
					       inline function applyHeartGraphic(spr:FlxSprite, g:FlxGraphic):Void {
						       if (spr == null || g == null) return;
						       if (spr.graphic != g) {
							       spr.loadGraphic(g);
							       spr.antialiasing = false;
							       spr.scale.set(MC_HP_SCALE, MC_HP_SCALE);
							       spr.updateHitbox();
						       }
					       }
					       var healedThisFrame:Bool = false;
					       var damagedThisFrame:Bool = false;
					       // Trigger full-bar flash based on raw half-heart changes (more reliable than per-heart transitions).
					       if (mcHpPrevHalves >= 0 && hpHalves != mcHpPrevHalves) {
					       	if (hpHalves > mcHpPrevHalves) healedThisFrame = true;
					       	else damagedThisFrame = true;
					       }
					       mcHpPrevHalves = hpHalves;
					       for (i in 0...MC_HP_SQUARES) {
						       var bg = mcHpSquaresBg[i];
						       var fill = mcHpSquares[i];
						       var blink = (mcHpSquaresBlink != null && i < mcHpSquaresBlink.length) ? mcHpSquaresBlink[i] : null;
						       if (bg == null || fill == null) continue;
						       if (blink != null) blink.visible = false;

						       var state = (i * 2 + 2 <= hpHalves) ? 2 : (i * 2 + 1 <= hpHalves ? 1 : 0);
						       if (MC_HP_USE_PIXEL_HEARTS) {
							       var desiredW:Float = (state == 2) ? fullW : ((state == 1) ? halfW : 0);
							       fill.visible = desiredW > 0;
							       if (desiredW > 0) {
								       var cur = fill.clipRect;
								       if (cur == null || cur.width != desiredW) {
									       fill.clipRect = new FlxRect(0, 0, desiredW, fullW);
								       }
							       }
						       } else {
							       // Sprite hearts: blink ONLY when healing (state increases).
							       var hasArrays:Bool = (mcHpHeartState != null && mcHpHeartState.length == MC_HP_SQUARES
								       && mcHpHeartBlinkTime != null && mcHpHeartBlinkTime.length == MC_HP_SQUARES
								       && mcHpHeartBlinkTarget != null && mcHpHeartBlinkTarget.length == MC_HP_SQUARES);
							       if (!hasArrays) {
								       // Fallback (shouldn't happen): just show half/full.
								       if (state <= 0) fill.visible = false;
								       else {
									       fill.visible = true;
									       applyHeartGraphic(fill, state == 1 ? mcHpHeartHalfGraphic : mcHpHeartFullGraphic);
								       }
							       } else {
								       var prevState:Int = mcHpHeartState[i];
								       if (prevState != state) {
									       mcHpHeartState[i] = state;
									       if (state <= 0) {
										       fill.visible = false;
								       			if (blink != null) blink.visible = false;
										       mcHpHeartBlinkTime[i] = -1;
									       } else {
									       		fill.visible = true;
									       		// Heal/damage flash is handled globally via hpHalves changes.
									       		// Global flash handles the blink effect; per-heart changes just set the correct graphic.
									       		mcHpHeartBlinkTime[i] = -1;
									       		if (blink != null) blink.visible = false;
									       		applyHeartGraphic(fill, state == 1 ? mcHpHeartHalfGraphic : mcHpHeartFullGraphic);
									       }
								       }

									// If blinking, advance frames and then restore to target.
									// For empty hearts we still blink (alpha pulse) so the whole row reacts.
									if (mcHpHeartBlinkTime[i] >= 0) {
										mcHpHeartBlinkTime[i] += elapsed;
										var t:Float = mcHpHeartBlinkTime[i];
										if (fill.visible) {
											if (blink != null) {
												blink.visible = true;
												if (t < 0.05) {
													applyHeartGraphic(blink, mcHpHeartBlink1Graphic);
												} else if (t < 0.10) {
													applyHeartGraphic(blink, mcHpHeartBlink2Graphic);
												} else if (t < 0.15) {
													applyHeartGraphic(blink, mcHpHeartBlink1Graphic);
												} else if (t < 0.20) {
													applyHeartGraphic(blink, mcHpHeartBlink2Graphic);
												} else {
													mcHpHeartBlinkTime[i] = -1;
													blink.visible = false;
												}
											}
										} else {
											// Empty heart: pulse alpha AND flash the overlay, then ensure it resets.
											var baseA:Float = ClientPrefs.healthBarAlpha;
											if (blink != null) {
												blink.visible = true;
												if (t < 0.05) {
													applyHeartGraphic(blink, mcHpHeartBlink1Graphic);
												} else if (t < 0.10) {
													applyHeartGraphic(blink, mcHpHeartBlink2Graphic);
												} else if (t < 0.15) {
													applyHeartGraphic(blink, mcHpHeartBlink1Graphic);
												} else if (t < 0.20) {
													applyHeartGraphic(blink, mcHpHeartBlink2Graphic);
												} else {
													blink.visible = false;
												}
											}
											if (t < 0.05) {
												bg.alpha = baseA * 0.55;
											} else if (t < 0.10) {
												bg.alpha = baseA;
											} else if (t < 0.15) {
												bg.alpha = baseA * 0.55;
											} else if (t < 0.20) {
												bg.alpha = baseA;
											} else {
												mcHpHeartBlinkTime[i] = -1;
												bg.alpha = baseA;
												if (blink != null) blink.visible = false;
											}
										}
									}
							       }
						       }

						       var dx:Float = 0;
						       var dy:Float = 0;
						       if (shakeAmp > 0) {
							       var step:Int = Std.int(mcHpShakeTime * shakeFreq);
							       dx = mcHpJitter(step * 1000 + i * 17) * shakeAmp;
							       dy = mcHpJitter(step * 2000 + i * 31) * (shakeAmp * 0.75);
						       }
						       var bx = mcHpBaseX[i];
						       var by = mcHpBaseY[i];
						       if (MC_HP_USE_PIXEL_HEARTS) {
							       bg.x = bx + dx + MC_HP_PIXEL_HEART_NUDGE_X;
							       bg.y = by + dy;
							       fill.x = bx + dx + MC_HP_PIXEL_HEART_NUDGE_X;
							       fill.y = by + dy;
						       } else {
							       bg.x = bx + dx;
							       bg.y = by + dy;
							       fill.x = bx + dx;
							       fill.y = by + dy;
						       		if (blink != null) {
						       			blink.x = bx + dx;
						       			blink.y = by + dy;
						       			blink.visible = blink.visible && !ClientPrefs.hideHud;
						       		}
						       }
						   }
						       if (healedThisFrame || damagedThisFrame)
						       {
						       	// Minecraft-like flash: heal OR damage makes the whole heart row blink.
						       	for (j in 0...MC_HP_SQUARES)
						       	{
						       		if (mcHpHeartBlinkTime != null && j < mcHpHeartBlinkTime.length) mcHpHeartBlinkTime[j] = 0;
						       		if (mcHpHeartBlinkTarget != null && j < mcHpHeartBlinkTarget.length)
						       		{
						       			var st:Int = (mcHpHeartState != null && j < mcHpHeartState.length) ? mcHpHeartState[j] : 0;
						       			mcHpHeartBlinkTarget[j] = st;
						       		}
						       		var b = (mcHpSquaresBlink != null && j < mcHpSquaresBlink.length) ? mcHpSquaresBlink[j] : null;
						       		if (b != null) {
						       			b.visible = !ClientPrefs.hideHud;
						       			applyHeartGraphic(b, mcHpHeartBlink1Graphic);
						       		}
						       	}
						       }
					   }
			       // --- End update Minecraft-style HP bar ---
			       // songPercent is handled by the engine's existing updateTime logic
		/*if (FlxG.keys.justPressed.NINE)
		{
			iconP1.swapOldIcon();
		}*/
		callOnLuas('onUpdate', [elapsed]);

		switch (curStage)
		{
			case 'tank':
				moveTank(elapsed);
			case 'schoolEvil':
				if(!ClientPrefs.lowQuality && bgGhouls.animation.curAnim.finished) {
					bgGhouls.visible = false;
				}
			case 'philly':
				if (trainMoving)
				{
					trainFrameTiming += elapsed;

					if (trainFrameTiming >= 1 / 24)
					{
						updateTrainPos();
						trainFrameTiming = 0;
					}
				}
				phillyWindow.alpha -= (Conductor.crochet / 1000) * FlxG.elapsed * 1.5;

				if(phillyGlowParticles != null)
				{
					var i:Int = phillyGlowParticles.members.length-1;
					while (i > 0)
					{
						var particle = phillyGlowParticles.members[i];
						if(particle.alpha < 0)
						{
							particle.kill();
							phillyGlowParticles.remove(particle, true);
							particle.destroy();
						}
						--i;
					}
				}
			case 'limo':
				if(!ClientPrefs.lowQuality) {
					grpLimoParticles.forEach(function(spr:BGSprite) {
						if(spr.animation.curAnim.finished) {
							spr.kill();
							grpLimoParticles.remove(spr, true);
							spr.destroy();
						}
					});

					switch(limoKillingState) {
						case 1:
							limoMetalPole.x += 5000 * elapsed;
							limoLight.x = limoMetalPole.x - 180;
							limoCorpse.x = limoLight.x - 50;
							limoCorpseTwo.x = limoLight.x + 35;

							var dancers:Array<BackgroundDancer> = grpLimoDancers.members;
							for (i in 0...dancers.length) {
								if(dancers[i].x < FlxG.width * 1.5 && limoLight.x > (370 * i) + 170) {
									switch(i) {
										case 0 | 3:
											if(i == 0) FlxG.sound.play(Paths.sound('dancerdeath'), 0.5);

											var diffStr:String = i == 3 ? ' 2 ' : ' ';
											var particle:BGSprite = new BGSprite('gore/noooooo', dancers[i].x + 200, dancers[i].y, 0.4, 0.4, ['hench leg spin' + diffStr + 'PINK'], false);
											grpLimoParticles.add(particle);
											var particle:BGSprite = new BGSprite('gore/noooooo', dancers[i].x + 160, dancers[i].y + 200, 0.4, 0.4, ['hench arm spin' + diffStr + 'PINK'], false);
											grpLimoParticles.add(particle);
											var particle:BGSprite = new BGSprite('gore/noooooo', dancers[i].x, dancers[i].y + 50, 0.4, 0.4, ['hench head spin' + diffStr + 'PINK'], false);
											grpLimoParticles.add(particle);

											var particle:BGSprite = new BGSprite('gore/stupidBlood', dancers[i].x - 110, dancers[i].y + 20, 0.4, 0.4, ['blood'], false);
											particle.flipX = true;
											particle.angle = -57.5;
											grpLimoParticles.add(particle);
										case 1:
											limoCorpse.visible = true;
										case 2:
											limoCorpseTwo.visible = true;
									} //Note: Nobody cares about the fifth dancer because he is mostly hidden offscreen :(
									dancers[i].x += FlxG.width * 2;
								}
							}

							if(limoMetalPole.x > FlxG.width * 2) {
								resetLimoKill();
								limoSpeed = 800;
								limoKillingState = 2;
							}

						case 2:
							limoSpeed -= 4000 * elapsed;
							bgLimo.x -= limoSpeed * elapsed;
							if(bgLimo.x > FlxG.width * 1.5) {
								limoSpeed = 3000;
								limoKillingState = 3;
							}

						case 3:
							limoSpeed -= 2000 * elapsed;
							if(limoSpeed < 1000) limoSpeed = 1000;

							bgLimo.x -= limoSpeed * elapsed;
							if(bgLimo.x < -275) {
								limoKillingState = 4;
								limoSpeed = 800;
							}

						case 4:
							bgLimo.x = FlxMath.lerp(bgLimo.x, -150, CoolUtil.boundTo(elapsed * 9, 0, 1));
							if(Math.round(bgLimo.x) == -150) {
								bgLimo.x = -150;
								limoKillingState = 0;
							}
					}

					if(limoKillingState > 2) {
						var dancers:Array<BackgroundDancer> = grpLimoDancers.members;
						for (i in 0...dancers.length) {
							dancers[i].x = (370 * i) + bgLimo.x + 280;
						}
					}
				}
			case 'mall':
				if(heyTimer > 0) {
					heyTimer -= elapsed;
					if(heyTimer <= 0) {
						bottomBoppers.dance(true);
						heyTimer = 0;
					}
				}
		}

		if(!inCutscene && !cobbleIntroRunning && !cobbleIntroPrepared && camFollowPos != null && camFollow != null && boyfriend != null && boyfriend.animation != null) {
			var useMechiCamera:Bool = mechiCamOverride && mechiCamEnableSystem;
			if (useMechiCamera)
			{
				applyMechiCameraMoveOnHit();
			}
			else
			{
				if (mechiCamAngleControlled) mechiCamTweenAngle(0);
				applyCameraMoveOnHit();
			}

			var followLerpBase:Float = useMechiCamera ? mechiCamFollowLerp : 2.4;
			if (Math.isNaN(followLerpBase) || followLerpBase < 0) followLerpBase = 2.4;
			var lerpVal:Float = CoolUtil.boundTo(elapsed * followLerpBase * cameraSpeed * playbackRate, 0, 1);
			camFollowPos.setPosition(FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal), FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal));
			if(!startingSong && !endingSong && boyfriend.animation.curAnim != null && boyfriend.animation.curAnim.name.startsWith('idle')) {
				boyfriendIdleTime += elapsed;
				if(boyfriendIdleTime >= 0.15) { // Kind of a mercy thing for making the achievement easier to get as it's apparently frustrating to some playerss
					boyfriendIdled = true;
				}
			} else {
				boyfriendIdleTime = 0;
			}
		}

		if (cpuControlled && FlxG.keys.justPressed.ONE) //XT: HUD toggle
			camHUD.visible = !camHUD.visible;

		super.update(elapsed);

		setOnLuas('curDecStep', curDecStep);
		setOnLuas('curDecBeat', curDecBeat);

		if(botplayTxt.visible) {
			botplaySine += 180 * elapsed;
			botplayTxt.alpha = 1 - Math.sin((Math.PI * botplaySine) / 180);
		}
		scoreTxt.visible = !ClientPrefs.hideHud && !cpuControlled; //XT: Botplay
		botplayTxt.visible = false; //XT: Botplay

		if (controls.PAUSE && startedCountdown && canPause)
		{
			var ret:Dynamic = callOnLuas('onPause', [], false);
			if(ret != FunkinLua.Function_Stop) {
				openPauseMenu();
			}
		}

		if ((FlxG.keys.anyJustPressed(debugKeysChart) || FlxG.keys.justPressed.C) && !endingSong && !inCutscene)
		{
			openChartEditor();
		}

		// FlxG.watch.addQuick('VOL', vocals.amplitudeLeft);
		// FlxG.watch.addQuick('VOLRight', vocals.amplitudeRight);

		var mult:Float = FlxMath.lerp(1, iconP1.scale.x, CoolUtil.boundTo(1 - (elapsed * 9 * playbackRate), 0, 1));
		iconP1.scale.set(mult, mult);
		iconP1.updateHitbox();

		var mult:Float = FlxMath.lerp(1, iconP2.scale.x, CoolUtil.boundTo(1 - (elapsed * 9 * playbackRate), 0, 1));
		iconP2.scale.set(mult, mult);
		iconP2.updateHitbox();

		var iconOffset:Int = 26;
		var hpAnchor:Float = healthBar.x + (healthBar.width * (FlxMath.remapToRange(healthBar.percent, 0, 100, 100, 0) * 0.01));
		var iconP1CenterX:Float = hpAnchor - iconOffset + 60 + 75;
		var iconP2CenterX:Float = hpAnchor - iconOffset * 2 + 60;
		var iconCenterY:Float = healthBar.y;

		iconP1.x = iconP1CenterX + iconP1.offset.x - iconP1.origin.x;
		iconP2.x = iconP2CenterX + iconP2.offset.x - iconP2.origin.x;
		iconP1.y = iconCenterY + iconP1.offset.y - iconP1.origin.y;
		iconP2.y = iconCenterY + iconP2.offset.y - iconP2.origin.y;

		// Lock icons to the Minecraft square HP bar (prevents shifting with healthBar.percent)
		if (mcHpIconsLocked) {
			// Origin is handled by HealthIcon (visual-center origin). Just position by origin*scale.
			iconP2.x = mcHpIconP2CenterX + iconP2.offset.x - iconP2.origin.x;
			iconP1.x = mcHpIconP1CenterX + iconP1.offset.x - iconP1.origin.x;
			iconP2.y = mcHpIconP2CenterY + iconP2.offset.y - iconP2.origin.y;
			iconP1.y = mcHpIconP1CenterY + iconP1.offset.y - iconP1.origin.y;
		}

		var iconAngleLerp:Float = CoolUtil.boundTo(1 - (elapsed * 9 * playbackRate), 0, 1);
		iconP1.angle = FlxMath.lerp(0, iconP1.angle, iconAngleLerp);
		iconP2.angle = FlxMath.lerp(0, iconP2.angle, iconAngleLerp);

		if (health > 2)
			health = 2;

		// Treat "3 HP" as 3 Minecraft hearts remaining (<= 6 half-hearts)
		var hpHalvesForIcon:Int = Math.round(FlxMath.bound(health, 0, 2) * 10); // 0..20 halves
		var iconLowHpOverride:Bool = (hpHalvesForIcon <= 6);

		// Combo-based icon override for P1:
		// - Reach combo 60 => winning icon
		// - Break combo => losing icon for ~2 seconds, then back to neutral
		if (combo < iconLastComboValue)
		{
			iconComboLoseTimer = iconComboLoseSeconds;
		}
		if (iconComboLoseTimer > 0)
		{
			iconComboLoseTimer -= elapsed;
		}
		if (iconLowHpOverride)
		{
			iconP1.setFrameSafe(0); // losing
		}
		else if (iconComboLoseTimer > 0)
		{
			iconP1.setFrameSafe(0); // losing
		}
		else if (combo >= iconComboWinThreshold)
		{
			iconP1.setFrameSafe(2); // winning
		}
		else
		{
			iconP1.setFrameSafe(1); // neutral
		}
		iconLastComboValue = combo;

		if (healthBar.percent > 80)
			iconP2.setFrameSafe(0); // losing
		else if (healthBar.percent < 20)
			iconP2.setFrameSafe(2); // winning
		else
			iconP2.setFrameSafe(1); // neutral

		var hotbarNumberPressed:Bool = (mcHotbarVert != null && mcHotbarSelectorVert != null) && (
			FlxG.keys.justPressed.ONE || FlxG.keys.justPressed.TWO || FlxG.keys.justPressed.THREE
			|| FlxG.keys.justPressed.FOUR || FlxG.keys.justPressed.FIVE || FlxG.keys.justPressed.SIX
			|| FlxG.keys.justPressed.SEVEN || FlxG.keys.justPressed.EIGHT || FlxG.keys.justPressed.NINE
		);
		if (!hotbarNumberPressed && (FlxG.keys.anyJustPressed(debugKeysCharacter) || FlxG.keys.justPressed.P) && !endingSong && !inCutscene) {
			persistentUpdate = false;
			paused = true;
			cancelMusicFadeTween();
			MusicBeatState.switchState(new CharacterEditorState(SONG.player2));
		}
		
		if (startedCountdown)
		{
			Conductor.songPosition += FlxG.elapsed * 1000 * playbackRate;
		}

		if (startingSong)
		{
			if (startedCountdown && Conductor.songPosition >= 0)
				startSong();
			else if(!startedCountdown)
				Conductor.songPosition = -Conductor.crochet * 5;
		}
		else
		{
			if (!paused)
			{
				// songTime += FlxG.game.ticks - previousFrameTime; // Unknown identifier removed
				// previousFrameTime = FlxG.game.ticks; // Unknown identifier removed

				// Interpolation type beat
				if (Conductor.lastSongPos != Conductor.songPosition)
				{
					   // songTime = (songTime + Conductor.songPosition) / 2; // Unknown identifier removed
					Conductor.lastSongPos = Conductor.songPosition;
					// Conductor.songPosition += FlxG.elapsed * 1000;
					// trace('MISSED FRAME');
				}

				if(updateTime) {
					var curTime:Float = Conductor.songPosition - ClientPrefs.noteOffset;
					if(curTime < 0) curTime = 0;
					songPercent = (curTime / songLength);

					var songCalc:Float = (songLength - curTime);
					if(ClientPrefs.timeBarType == 'Time Elapsed') songCalc = curTime;

					var secondsTotal:Int = Math.floor(songCalc / 1000);
					if(secondsTotal < 0) secondsTotal = 0;

					if(ClientPrefs.timeBarType != 'Song Name')
						timeTxt.text = FlxStringUtil.formatTime(secondsTotal, false);
				}
			}

			// Conductor.lastSongPos = FlxG.sound.music.time;
		}

		// Vanilla-ish Psych behavior: zoom additions snap in instantly, then return smoothly over time.
		// This must NOT depend on `camZooming`, since that flag is also used for beat/section zoom bumps.
		if (cobbleStepZoomForceTimer > 0) cobbleStepZoomForceTimer -= elapsed;
		if (ClientPrefs.camZooms || cobbleStepZoomForceTimer > 0)
		{
			if (Math.isNaN(camZoomingDecay) || camZoomingDecay <= 0) camZoomingDecay = 1;
			var lerpT:Float = CoolUtil.boundTo(1 - (elapsed * 3.125 * camZoomingDecay * playbackRate), 0, 1);
			FlxG.camera.zoom = FlxMath.lerp(defaultCamZoom, FlxG.camera.zoom, lerpT);
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, lerpT);
		}
		else
		{
			FlxG.camera.zoom = defaultCamZoom;
			camHUD.zoom = 1;
		}

		updateZoomCinematicBars(elapsed);

		FlxG.watch.addQuick("secShit", curSection);
		FlxG.watch.addQuick("beatShit", curBeat);
		FlxG.watch.addQuick("stepShit", curStep);

		// RESET = Quick Game Over Screen
		if (!ClientPrefs.noReset && controls.RESET && canReset && !inCutscene && startedCountdown && !endingSong)
		{
			health = 0;
			trace("RESET = True");
		}
		doDeathCheck();

		if (unspawnNotes[0] != null)
		{
			var time:Float = spawnTime;
			if(songSpeed < 1) time /= songSpeed;
			if(unspawnNotes[0].multSpeed < 1) time /= unspawnNotes[0].multSpeed;

			while (unspawnNotes.length > 0 && unspawnNotes[0].strumTime - Conductor.songPosition < time)
			{
				var dunceNote:Note = unspawnNotes[0];
				notes.insert(0, dunceNote);
				dunceNote.spawned=true;
				callOnLuas('onSpawnNote', [notes.members.indexOf(dunceNote), dunceNote.noteData, dunceNote.noteType, dunceNote.isSustainNote]);

				var index:Int = unspawnNotes.indexOf(dunceNote);
				unspawnNotes.splice(index, 1);
			}
		}

		if (generatedMusic)
		{
			if(!inCutscene)
			{
				if(!cpuControlled) {
					keyShit();
				} else if(boyfriend.animation.curAnim != null && boyfriend.holdTimer > Conductor.stepCrochet * (0.0011 / FlxG.sound.music.pitch) * boyfriend.singDuration && boyfriend.animation.curAnim.name.startsWith('sing') && !boyfriend.animation.curAnim.name.endsWith('miss')) {
					boyfriend.dance();
					//boyfriend.animation.curAnim.finish();
				}

				if(startedCountdown)
				{
					var fakeCrochet:Float = (60 / SONG.bpm) * 1000;
					notes.forEachAlive(function(daNote:Note)
					{
						var strumGroup:FlxTypedGroup<StrumNote> = playerStrums;
						if(!daNote.mustPress) strumGroup = opponentStrums;

						var strumX:Float = strumGroup.members[daNote.noteData].x;
						var strumY:Float = strumGroup.members[daNote.noteData].y;
						var strumAngle:Float = strumGroup.members[daNote.noteData].angle;
						var strumDirection:Float = strumGroup.members[daNote.noteData].direction;
						var strumAlpha:Float = strumGroup.members[daNote.noteData].alpha;
						var strumScroll:Bool = strumGroup.members[daNote.noteData].downScroll;

						strumX += daNote.offsetX;
						strumY += daNote.offsetY;
						strumAngle += daNote.offsetAngle;
						strumAlpha *= daNote.multAlpha;

						if (strumScroll) //Downscroll
						{
							//daNote.y = (strumY + 0.45 * (Conductor.songPosition - daNote.strumTime) * songSpeed);
							daNote.distance = (0.45 * (Conductor.songPosition - daNote.strumTime) * songSpeed * daNote.multSpeed);
						}
						else //Upscroll
						{
							//daNote.y = (strumY - 0.45 * (Conductor.songPosition - daNote.strumTime) * songSpeed);
							daNote.distance = (-0.45 * (Conductor.songPosition - daNote.strumTime) * songSpeed * daNote.multSpeed);
						}

						var angleDir = strumDirection * Math.PI / 180;
						if (daNote.copyAngle)
							daNote.angle = strumDirection - 90 + strumAngle;

						if(daNote.copyAlpha)
							daNote.alpha = strumAlpha;

						if(daNote.copyX)
							daNote.x = strumX + Math.cos(angleDir) * daNote.distance;

						if(daNote.copyY)
						{
							daNote.y = strumY + Math.sin(angleDir) * daNote.distance;

							//Jesus fuck this took me so much mother fucking time AAAAAAAAAA
							if(strumScroll && daNote.isSustainNote)
							{
								if (daNote.animation.curAnim.name.endsWith('end')) {
									daNote.y += 10.5 * (fakeCrochet / 400) * 1.5 * songSpeed + (46 * (songSpeed - 1));
									daNote.y -= 46 * (1 - (fakeCrochet / 600)) * songSpeed;
									if(PlayState.isPixelStage) {
										daNote.y += 8 + (6 - daNote.originalHeightForCalcs) * PlayState.daPixelZoom;
									} else if (daNote.usesArrowSkins) {
										// ArrowSkins sustains are sliced like pixel notes but may not use the same 6px-tall sustain tiles.
										// Avoid the height-based pixel formula (which can over-shift) and apply a small constant nudge.
										daNote.y += 8;
									} else {
										daNote.y -= 19;
									}
								}
								daNote.y += (Note.swagWidth / 2) - (60.5 * (songSpeed - 1));
								daNote.y += 27.5 * ((SONG.bpm / 100) - 1) * (songSpeed - 1);
							}
						}

						if (!daNote.mustPress && daNote.wasGoodHit && !daNote.hitByOpponent && !daNote.ignoreNote)
						{
							opponentNoteHit(daNote);
						}

						if(!daNote.blockHit && daNote.mustPress && cpuControlled && daNote.canBeHit) {
							if(daNote.isSustainNote) {
								if(daNote.canBeHit) {
									goodNoteHit(daNote);
								}
							} else if(daNote.strumTime <= Conductor.songPosition || daNote.isSustainNote) {
								goodNoteHit(daNote);
							}
						}

						var center:Float = strumY + Note.swagWidth / 2;
						if(strumGroup.members[daNote.noteData].sustainReduce && daNote.isSustainNote && (daNote.mustPress || !daNote.ignoreNote) &&
							(!daNote.mustPress || (daNote.wasGoodHit || (daNote.prevNote.wasGoodHit && !daNote.canBeHit))))
						{
							if (strumScroll)
							{
								if(daNote.y - daNote.offset.y * daNote.scale.y + daNote.height >= center)
								{
									var swagRect = new FlxRect(0, 0, daNote.frameWidth, daNote.frameHeight);
									swagRect.height = (center - daNote.y) / daNote.scale.y;
									swagRect.y = daNote.frameHeight - swagRect.height;

									daNote.clipRect = swagRect;
								}
							}
							else
							{
								if (daNote.y + daNote.offset.y * daNote.scale.y <= center)
								{
									var swagRect = new FlxRect(0, 0, daNote.width / daNote.scale.x, daNote.height / daNote.scale.y);
									swagRect.y = (center - daNote.y) / daNote.scale.y;
									swagRect.height -= swagRect.y;

									daNote.clipRect = swagRect;
								}
							}
						}

						// Kill extremely late notes and cause misses
						if (Conductor.songPosition > noteKillOffset + daNote.strumTime)
						{
							if (daNote.mustPress && !cpuControlled &&!daNote.ignoreNote && !endingSong && (daNote.tooLate || !daNote.wasGoodHit)) {
								noteMiss(daNote);
							}

							daNote.active = false;
							daNote.visible = false;

							daNote.kill();
							notes.remove(daNote, true);
							daNote.destroy();
						}
					});
				}
				else
				{
					notes.forEachAlive(function(daNote:Note)
					{
						daNote.canBeHit = false;
						daNote.wasGoodHit = false;
					});
				}
			}
			checkEventNote();
		}

		#if debug
		if(!endingSong && !startingSong) {
			if (FlxG.keys.justPressed.ONE) {
				KillNotes();
				FlxG.sound.music.onComplete();
			}
			if(FlxG.keys.justPressed.TWO) { //Go 10 seconds into the future :O
				// setSongTime(Conductor.songPosition + 10000); // Unknown identifier removed
				// clearNotesBefore(Conductor.songPosition); // Unknown identifier removed
			}
		}
		#end

		setOnLuas('cameraX', camFollowPos.x);
		setOnLuas('cameraY', camFollowPos.y);
		setOnLuas('botPlay', cpuControlled);
		sustainFreezeUpdate(elapsed);
		callOnLuas('onUpdatePost', [elapsed]);
	}

	function openPauseMenu()
	{
		persistentUpdate = false;
		persistentDraw = true;
		paused = true;

		// 1 / 1000 chance for Gitaroo Man easter egg
		/*if (FlxG.random.bool(0.1))
		{
			// gitaroo man easter egg
			cancelMusicFadeTween();
			MusicBeatState.switchState(new GitarooPause());
		}
		else {*/
		if(FlxG.sound.music != null) {
			FlxG.sound.music.pause();
			vocals.pause();
		}
		openSubState(new PauseSubState(boyfriend.getScreenPosition().x, boyfriend.getScreenPosition().y));
		//}

		#if desktop
		DiscordClient.changePresence("Paused", SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		#end
	}

	function openChartEditor()
	{
		persistentUpdate = false;
		paused = true;
		cancelMusicFadeTween();
		MusicBeatState.switchState(new ChartingState());
		chartingMode = true;

		#if desktop
		DiscordClient.changePresence("Chart Editor", null, null, true);
		#end
	}

	public var isDead:Bool = false; //Don't mess with this on Lua!!!
	function doDeathCheck(?skipHealthCheck:Bool = false) {
		if (((skipHealthCheck && instakillOnMiss) || health <= 0) && !practiceMode && !isDead)
		{
			var ret:Dynamic = callOnLuas('onGameOver', [], false);
			if(ret != FunkinLua.Function_Stop) {
				boyfriend.stunned = true;
				deathCounter++;

				paused = true;

				vocals.stop();
				FlxG.sound.music.stop();

				persistentUpdate = false;
				persistentDraw = false;
				for (tween in modchartTweens) {
					tween.unwrap().active = true; //XT
				}
				for (timer in modchartTimers) {
					timer.active = true;
				}
				openSubState(new GameOverSubstate(boyfriend.getScreenPosition().x, boyfriend.getScreenPosition().y, camFollowPos.x, camFollowPos.y));

				// MusicBeatState.switchState(new GameOverState(boyfriend.getScreenPosition().x, boyfriend.getScreenPosition().y));

				#if desktop
				// Game Over doesn't get his own variable because it's only used here
				DiscordClient.changePresence("Game Over - " + detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
				#end
				isDead = true;
				return true;
			}
		}
		return false;
	}

	public function checkEventNote() {
		while(eventNotes.length > 0) {
			var leStrumTime:Float = eventNotes[0].strumTime;
			if(Conductor.songPosition < leStrumTime) {
				return;
			}

			var value1:String = '';
			if(eventNotes[0].value1 != null)
				value1 = eventNotes[0].value1;

			var value2:String = '';
			if(eventNotes[0].value2 != null)
				value2 = eventNotes[0].value2;

			triggerEventNote(eventNotes[0].event, value1, value2);
			eventNotes.shift();
		}
	}

	public function triggerEventNote(eventName:String, value1:String, value2:String) {
		switch(eventName) {
			case 'Hey!':
				var value:Int = 2;
				switch(value1.toLowerCase().trim()) {
					case 'bf' | 'boyfriend' | '0':
						value = 0;
					case 'gf' | 'girlfriend' | '1':
						value = 1;
				}

				var time:Float = Std.parseFloat(value2);
				if(Math.isNaN(time) || time <= 0) time = 0.6;

				if(value != 0) {
				
					if(dad.curCharacter.startsWith('gf')) { //Tutorial GF is actually Dad! The GF is an imposter!! ding ding ding ding ding ding ding, dindinding, end my suffering
						dad.playAnim('cheer', true);
						dad.specialAnim = true;
						dad.heyTimer = time;
					} else if (gf != null) {
						gf.playAnim('cheer', true);
						gf.specialAnim = true;
						gf.heyTimer = time;
					}

					if(curStage == 'mall' && bottomBoppers != null) {
						bottomBoppers.animation.play('hey', true);
						heyTimer = time;
					}
				}
				if(value != 1) {
					boyfriend.playAnim('hey', true);
					boyfriend.specialAnim = true;
					boyfriend.heyTimer = time;
				}

			case 'Set GF Speed':
				var value:Int = Std.parseInt(value1);
				if(Math.isNaN(value) || value < 1) value = 1;
				gfSpeed = value;

			case 'Add Camera Zoom':
				var zoomCap:Float = (defaultCamZoom < 1.35) ? 1.35 : (defaultCamZoom + 0.35);
				if(ClientPrefs.camZooms && FlxG.camera.zoom < zoomCap) {
					var camZoom:Float = Std.parseFloat(value1);
					var hudZoom:Float = Std.parseFloat(value2);
					if(Math.isNaN(camZoom)) camZoom = 0.03;
					if(Math.isNaN(hudZoom)) hudZoom = 0.03;

					FlxG.camera.zoom += camZoom;
					camHUD.zoom += hudZoom;
				}

			case 'Zoom Cinematic Bars':
				var mode:String = (value1 == null) ? '' : value1.trim().toLowerCase();
				var value1Parts:Array<String> = (value1 == null) ? [] : value1.split(',');
				var zoomAmount:Float = Math.NaN;
				var zoomSpeed:Float = Math.NaN;
				var followSpeed:Float = Std.parseFloat(value2);

				if (value1Parts.length > 0) zoomAmount = Std.parseFloat(value1Parts[0].trim());
				if (value1Parts.length > 1) zoomSpeed = Std.parseFloat(value1Parts[1].trim());

				var disable:Bool = (mode == 'off' || mode == 'false' || mode == '0' || mode == 'disable');
				if (disable)
				{
					zoomCineBarsActive = false;
					if (zoomCineBarsZoomTween != null) zoomCineBarsZoomTween.cancel();
					if (cobbleBarsTween != null) cobbleBarsTween.cancel();
					if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();
					zoomCineBarsCurrentClose = 0;
					if (cobbleCineTopBar != null) cobbleCineTopBar.y = -cobbleCineTopBar.height;
					if (cobbleCineBottomBar != null) cobbleCineBottomBar.y = FlxG.height;
				}
				else
				{
					zoomCineBarsActive = true;
					zoomCineBarsBaseZoom = FlxG.camera.zoom;
					zoomCineBarsCurrentClose = 0;

					if (!Math.isNaN(zoomAmount)) zoomCineBarsZoomRange = Math.max(0.01, Math.abs(zoomAmount));
					else if (mode == 'on' || mode.length <= 0) zoomCineBarsZoomRange = 0.35;

					if (!Math.isNaN(followSpeed)) zoomCineBarsFollowSpeed = Math.max(0.01, followSpeed);
					else zoomCineBarsFollowSpeed = 6;

					if (cobbleCineTopBar != null) zoomCineBarsMaxClose = cobbleCineTopBar.height;

					if (zoomCineBarsZoomTween != null) zoomCineBarsZoomTween.cancel();
					if (cobbleBarsTween != null) cobbleBarsTween.cancel();
					if (cobbleBarsTweenBottom != null) cobbleBarsTweenBottom.cancel();

					if (!Math.isNaN(zoomAmount))
					{
						var targetZoom:Float = zoomCineBarsBaseZoom + zoomAmount;
						if (!Math.isNaN(zoomSpeed) && zoomSpeed > 0)
							zoomCineBarsZoomTween = FlxTween.tween(FlxG.camera, {zoom: targetZoom}, zoomSpeed, {ease: FlxEase.sineOut});
						else
							FlxG.camera.zoom = targetZoom;
					}

					updateZoomCinematicBars(0);
				}

			case 'Play Animation':
				//trace('Anim to play: ' + value1);
				var char:Character = dad;
				switch(value2.toLowerCase().trim()) {
					case 'bf' | 'boyfriend':
						char = boyfriend;
					case 'gf' | 'girlfriend':
						char = gf;
					default:
						var val2:Int = Std.parseInt(value2);
						if(Math.isNaN(val2)) val2 = 0;

						switch(val2) {
							case 1: char = boyfriend;
							case 2: char = gf;
						}
				}

				if (char != null)
				{
					char.playAnim(value1, true);
					char.specialAnim = true;
				}

			case 'Camera Follow Pos':
				if(camFollow != null)
				{
					var val1:Float = Std.parseFloat(value1);
					var val2:Float = Std.parseFloat(value2);
					if(Math.isNaN(val1)) val1 = 0;
					if(Math.isNaN(val2)) val2 = 0;

					isCameraOnForcedPos = false;
					if(!Math.isNaN(Std.parseFloat(value1)) || !Math.isNaN(Std.parseFloat(value2))) {
						camFollow.x = val1;
						camFollow.y = val2;
						isCameraOnForcedPos = true;
					}
				}

			case 'Alt Idle Animation':
				var char:Character = dad;
				switch(value1.toLowerCase().trim()) {
					case 'gf' | 'girlfriend':
						char = gf;
					case 'boyfriend' | 'bf':
						char = boyfriend;
					default:
						var val:Int = Std.parseInt(value1);
						if(Math.isNaN(val)) val = 0;

						switch(val) {
							case 1: char = boyfriend;
							case 2: char = gf;
						}
				}

				if (char != null)
				{
					char.idleSuffix = value2;
					char.recalculateDanceIdle();
				}

			case 'Screen Shake':
				var valuesArray:Array<String> = [value1, value2];
				var targetsArray:Array<FlxCamera> = [camGame, camHUD];
				for (i in 0...targetsArray.length) {
					var split:Array<String> = valuesArray[i].split(',');
					var duration:Float = 0;
					var intensity:Float = 0;
					if(split[0] != null) duration = Std.parseFloat(split[0].trim());
					if(split[1] != null) intensity = Std.parseFloat(split[1].trim());
					if(Math.isNaN(duration)) duration = 0;
					if(Math.isNaN(intensity)) intensity = 0;

					if(duration > 0 && intensity != 0) {
						targetsArray[i].shake(intensity, duration);
					}
				}


			case 'Change Character':
				var charType:Int = 0;
				switch(value1.toLowerCase().trim()) {
					case 'gf' | 'girlfriend':
						charType = 2;
					case 'dad' | 'opponent':
						charType = 1;
					default:
						charType = Std.parseInt(value1);
						if(Math.isNaN(charType)) charType = 0;
				}

				switch(charType) {
					case 0:
						if(boyfriend.curCharacter != value2) {
							if(!boyfriendMap.exists(value2)) {
								addCharacterToList(value2, charType);
							}

							var lastAlpha:Float = boyfriend.alpha;
							boyfriend.alpha = 0.00001;
							boyfriend = boyfriendMap.get(value2);
							boyfriend.alpha = lastAlpha;
							iconP1.changeIcon(boyfriend.healthIcon);
						}
						setOnLuas('boyfriendName', boyfriend.curCharacter);

					case 1:
						if(dad.curCharacter != value2) {
							if(!dadMap.exists(value2)) {
								addCharacterToList(value2, charType);
							}

							var wasGf:Bool = dad.curCharacter.startsWith('gf');
							var lastAlpha:Float = dad.alpha;
							dad.alpha = 0.00001;
							dad = dadMap.get(value2);
							if(!dad.curCharacter.startsWith('gf')) {
								if(wasGf && gf != null) {
									gf.visible = true;
								}
							} else if(gf != null) {
								gf.visible = false;
							}
							dad.alpha = lastAlpha;
							iconP2.changeIcon(dad.healthIcon);
						}
						setOnLuas('dadName', dad.curCharacter);

					case 2:
						if(gf != null)
						{
							if(gf.curCharacter != value2)
							{
								if(!gfMap.exists(value2))
								{
									addCharacterToList(value2, charType);
								}

								var lastAlpha:Float = gf.alpha;
								gf.alpha = 0.00001;
								gf = gfMap.get(value2);
								gf.alpha = lastAlpha;
							}
							setOnLuas('gfName', gf.curCharacter);
						}
				}
				reloadHealthBarColors();

			case 'Change Scroll Speed':
				if (songSpeedType == "constant")
					return;
				var val1:Float = Std.parseFloat(value1);
				var val2:Float = Std.parseFloat(value2);
				if(Math.isNaN(val1)) val1 = 1;
				if(Math.isNaN(val2)) val2 = 0;

				var newValue:Float = SONG.speed * ClientPrefs.getGameplaySetting('scrollspeed', 1) * val1;

				if(val2 <= 0)
				{
					songSpeed = newValue;
				}
				else
				{
					songSpeedTween = FlxTween.tween(this, {songSpeed: newValue}, val2 / playbackRate, {ease: FlxEase.linear, onComplete:
						function (twn:FlxTween)
						{
							songSpeedTween = null;
						}
					});
				}

			case 'Set Property':
				var killMe:Array<String> = value1.split('.');
				if(killMe.length > 1) {
					FunkinLua.setVarInArray(FunkinLua.getPropertyLoopThingWhatever(killMe, true, true), killMe[killMe.length-1], value2);
				} else {
					FunkinLua.setVarInArray(this, value1, value2);
				}

			default:
				// Hardcoded/custom events live here so you don't have to keep expanding this switch.
				CustomSongEvents.trigger(eventName, [value1, value2], this);
		}
		callOnLuas('onEvent', [eventName, value1, value2]);
	}

	function moveCameraSection():Void {
		if(SONG.notes[curSection] == null) return;

		if (gf != null && SONG.notes[curSection].gfSection)
		{
			camFollow.set(gf.getMidpoint().x, gf.getMidpoint().y);
			camFollow.x += gf.cameraPosition[0] + girlfriendCameraOffset[0];
			camFollow.y += gf.cameraPosition[1] + girlfriendCameraOffset[1];
			tweenCamIn();
			callOnLuas('onMoveCamera', ['gf']);
			return;
		}

		if (!SONG.notes[curSection].mustHitSection)
		{
			moveCamera(true);
			callOnLuas('onMoveCamera', ['dad']);
		}
		else
		{
			moveCamera(false);
			callOnLuas('onMoveCamera', ['boyfriend']);
		}
	}

	function initMechiCamBasePositions():Void
	{
		if (dad != null)
		{
			mechiCamDadX = dad.getMidpoint().x + 150 + dad.cameraPosition[0] + opponentCameraOffset[0];
			mechiCamDadY = dad.getMidpoint().y - 100 + dad.cameraPosition[1] + opponentCameraOffset[1];
		}
		if (boyfriend != null)
		{
			mechiCamBfX = boyfriend.getMidpoint().x - 100;
			mechiCamBfY = boyfriend.getMidpoint().y - 100;
			mechiCamBfX -= boyfriend.cameraPosition[0] - boyfriendCameraOffset[0];
			mechiCamBfY += boyfriend.cameraPosition[1] + boyfriendCameraOffset[1];
		}
		if (gf != null)
		{
			mechiCamGfX = gf.getMidpoint().x + gf.cameraPosition[0] + girlfriendCameraOffset[0];
			mechiCamGfY = gf.getMidpoint().y + gf.cameraPosition[1] + girlfriendCameraOffset[1];
		}
	}

	function mechiCamTweenAngle(targetAngle:Float):Void
	{
		if (camGame == null) return;
		if (Math.isNaN(targetAngle)) targetAngle = 0;

		var sameTarget:Bool = (Math.abs(targetAngle - mechiCamAngleTarget) <= 0.001);
		if (sameTarget && mechiCamAngleTween == null && Math.abs(camGame.angle - targetAngle) <= 0.001) return;
		if (sameTarget && mechiCamAngleTween != null) return;

		mechiCamAngleTarget = targetAngle;
		mechiCamAngleControlled = true;

		if (mechiCamAngleTween != null)
		{
			mechiCamAngleTween.cancel();
			mechiCamAngleTween = null;
		}

		var dur:Float = 0.2 / playbackRate;
		if (Math.isNaN(dur) || dur < 0) dur = 0;
		if (dur <= 0)
		{
			camGame.angle = targetAngle;
			return;
		}

		mechiCamAngleTween = FlxTween.tween(camGame, {angle: targetAngle}, dur, {ease: FlxEase.linear, onComplete: function(twn:FlxTween)
		{
			if (twn == mechiCamAngleTween) mechiCamAngleTween = null;
		}});
	}

	function applyMechiCameraMoveOnHit():Void
	{
		// Respect forced camera follow (Camera Follow Pos, Cam Target Switch, cutscenes, etc.)
		if (isCameraOnForcedPos)
		{
			if (mechiCamAngleControlled) mechiCamTweenAngle(0);
			return;
		}
		if (SONG == null || SONG.notes == null || SONG.notes[curSection] == null) return;

		var section = SONG.notes[curSection];
		var baseX:Float = camFollow.x;
		var baseY:Float = camFollow.y;
		var ofs:Float = 0;
		var rotStrength:Float = 0;
		var anim:String = '';

		if (section.gfSection && gf != null)
		{
			baseX = mechiCamGfX;
			baseY = mechiCamGfY;
			ofs = mechiCamGfOfs;
			rotStrength = mechiCamBfRotation;
			anim = (gf.animation != null && gf.animation.curAnim != null) ? gf.animation.curAnim.name : '';
		}
		else if (!section.mustHitSection)
		{
			if (dad == null) return;
			baseX = mechiCamDadX;
			baseY = mechiCamDadY;
			ofs = mechiCamDadOfs;
			rotStrength = mechiCamDadRotation;
			anim = (dad.animation != null && dad.animation.curAnim != null) ? dad.animation.curAnim.name : '';
		}
		else
		{
			if (boyfriend == null) return;
			baseX = mechiCamBfX;
			baseY = mechiCamBfY;
			ofs = mechiCamBfOfs;
			rotStrength = mechiCamBfRotation;
			anim = (boyfriend.animation != null && boyfriend.animation.curAnim != null) ? boyfriend.animation.curAnim.name : '';
		}

		var moveX:Float = 0;
		var moveY:Float = 0;
		var desiredAngle:Float = 0;

		if (mechiCamEnableSystem)
		{
			if (anim.indexOf('singLEFT') != -1)
			{
				moveX = -ofs;
				desiredAngle = rotStrength;
			}
			else if (anim.indexOf('singRIGHT') != -1)
			{
				moveX = ofs;
				desiredAngle = -rotStrength;
			}
			else if (anim.indexOf('singUP') != -1)
			{
				moveY = -ofs;
				desiredAngle = 0;
			}
			else if (anim.indexOf('singDOWN') != -1)
			{
				moveY = ofs;
				desiredAngle = 0;
			}
			else
			{
				desiredAngle = 0;
			}
		}
		else
		{
			desiredAngle = 0;
		}

		camFollow.set(baseX + moveX, baseY + moveY);

		if (mechiCamRotate)
		{
			mechiCamTweenAngle(desiredAngle);
		}
		else if (mechiCamAngleControlled)
		{
			mechiCamTweenAngle(0);
		}
	}

	function applyCameraMoveOnHit():Void
	{
		if (!camMoveEnabled) return;
		if (isCameraOnForcedPos) return;
		if (camMoveCurrentSection == null) return;
		if (SONG == null || SONG.notes == null || SONG.notes[curSection] == null) return;

		var section = SONG.notes[curSection];
		var targetX:Float = camFollow.x;
		var targetY:Float = camFollow.y;
		var targetXMove:Float = 0;
		var targetYMove:Float = 0;

		if (section.gfSection && gf != null)
		{
			camMoveCurrentTarget = 'gf';
			camMoveCurrentSection = 'gf';

			var gfAnim:String = (gf.animation != null && gf.animation.curAnim != null) ? gf.animation.curAnim.name : '';
			targetX = gf.getMidpoint().x + gf.cameraPosition[0] + girlfriendCameraOffset[0] + camMoveGfOfsX;
			targetY = gf.getMidpoint().y + gf.cameraPosition[1] + girlfriendCameraOffset[1] + camMoveGfOfsY;

			if (gfAnim.indexOf('singLEFT') != -1) targetXMove = -camMoveGfOfs;
			else if (gfAnim.indexOf('singDOWN') != -1) targetYMove = camMoveGfOfs;
			else if (gfAnim.indexOf('singUP') != -1) targetYMove = -camMoveGfOfs;
			else if (gfAnim.indexOf('singRIGHT') != -1) targetXMove = camMoveGfOfs;
		}
		else if (!section.mustHitSection)
		{
			if (dad == null) return;
			camMoveCurrentTarget = 'dad';
			camMoveCurrentSection = 'dad';

			var dadAnim:String = (dad.animation != null && dad.animation.curAnim != null) ? dad.animation.curAnim.name : '';
			targetX = dad.getMidpoint().x + 150 + dad.cameraPosition[0] + opponentCameraOffset[0] + camMoveDadOfsX;
			targetY = dad.getMidpoint().y - 100 + dad.cameraPosition[1] + opponentCameraOffset[1] + camMoveDadOfsY;

			if (dadAnim.indexOf('singLEFT') != -1) targetXMove = -camMoveDadOfs;
			else if (dadAnim.indexOf('singDOWN') != -1) targetYMove = camMoveDadOfs;
			else if (dadAnim.indexOf('singUP') != -1) targetYMove = -camMoveDadOfs;
			else if (dadAnim.indexOf('singRIGHT') != -1) targetXMove = camMoveDadOfs;
		}
		else
		{
			if (boyfriend == null) return;
			camMoveCurrentTarget = 'boyfriend';
			camMoveCurrentSection = 'boyfriend';

			var bfAnim:String = (boyfriend.animation != null && boyfriend.animation.curAnim != null) ? boyfriend.animation.curAnim.name : '';
			// Match base camera target with moveCamera(false)
			targetX = boyfriend.getMidpoint().x - 100;
			targetY = boyfriend.getMidpoint().y - 100;
			targetX -= boyfriend.cameraPosition[0] - boyfriendCameraOffset[0];
			targetY += boyfriend.cameraPosition[1] + boyfriendCameraOffset[1];
			targetX += camMoveBfOfsX;
			targetY += camMoveBfOfsY;

			if (bfAnim.indexOf('singLEFT') != -1) targetXMove = -camMoveBfOfs;
			else if (bfAnim.indexOf('singDOWN') != -1) targetYMove = camMoveBfOfs;
			else if (bfAnim.indexOf('singRIGHT') != -1) targetXMove = camMoveBfOfs;
			else if (bfAnim.indexOf('singUP') != -1) targetYMove = -camMoveBfOfs;
		}

		camFollow.set(targetX + targetXMove, targetY + targetYMove);
	}

	var cameraTwn:FlxTween;
	public function moveCamera(isDad:Bool)
	{
		if(isDad)
		{
			camFollow.set(dad.getMidpoint().x + 150, dad.getMidpoint().y - 100);
			camFollow.x += dad.cameraPosition[0] + opponentCameraOffset[0];
			camFollow.y += dad.cameraPosition[1] + opponentCameraOffset[1];
			tweenCamIn();
		}
		else
		{
			camFollow.set(boyfriend.getMidpoint().x - 100, boyfriend.getMidpoint().y - 100);
			camFollow.x -= boyfriend.cameraPosition[0] - boyfriendCameraOffset[0];
			camFollow.y += boyfriend.cameraPosition[1] + boyfriendCameraOffset[1];

			if (Paths.formatToSongPath(SONG.song) == 'tutorial' && cameraTwn == null && FlxG.camera.zoom != 1)
			{
				cameraTwn = FlxTween.tween(FlxG.camera, {zoom: 1}, (Conductor.stepCrochet * 4 / 1000), {ease: FlxEase.elasticInOut, onComplete:
					function (twn:FlxTween)
					{
						cameraTwn = null;
					}
				});
			}
		}
	}

	// Custom helper for song events.
	// - target: bf/gf/opponent (also accepts dad/boyfriend/girlfriend or 0/1/2)
	// - duration: tween time in seconds (0 = instant)
	public function switchCameraTarget(target:String, duration:Float = 0):Void
	{
		if (target == null) target = '';
		var t:String = target.trim().toLowerCase();
		if (Math.isNaN(duration) || duration < 0) duration = 0;
		if (duration > 10) duration = 10;

		// Reset back to normal section camera behavior.
		if (t.length <= 0 || t == 'reset' || t == 'default' || t == 'normal' || t == 'section')
		{
			isCameraOnForcedPos = false;
			moveCameraSection();
			return;
		}

		isCameraOnForcedPos = true;
		var targetX:Null<Float> = null;
		var targetY:Null<Float> = null;
		switch (t)
		{
			case 'bf', 'boyfriend', '0':
				camFollow.set(boyfriend.getMidpoint().x - 100, boyfriend.getMidpoint().y - 100);
				camFollow.x -= boyfriend.cameraPosition[0] - boyfriendCameraOffset[0];
				camFollow.y += boyfriend.cameraPosition[1] + boyfriendCameraOffset[1];
				tweenCamIn();
				targetX = camFollow.x;
				targetY = camFollow.y;
				callOnLuas('onMoveCamera', ['boyfriend']);
			case 'dad', 'opponent', '1':
				camFollow.set(dad.getMidpoint().x + 150, dad.getMidpoint().y - 100);
				camFollow.x += dad.cameraPosition[0] + opponentCameraOffset[0];
				camFollow.y += dad.cameraPosition[1] + opponentCameraOffset[1];
				tweenCamIn();
				targetX = camFollow.x;
				targetY = camFollow.y;
				callOnLuas('onMoveCamera', ['dad']);
			case 'gf', 'girlfriend', '2':
				if (gf != null)
				{
					camFollow.set(gf.getMidpoint().x, gf.getMidpoint().y);
					camFollow.x += gf.cameraPosition[0] + girlfriendCameraOffset[0];
					camFollow.y += gf.cameraPosition[1] + girlfriendCameraOffset[1];
					tweenCamIn();
					targetX = camFollow.x;
					targetY = camFollow.y;
					callOnLuas('onMoveCamera', ['gf']);
				}
			default:
				// Unknown target string: don't change anything.
		}

		if (targetX != null && targetY != null)
		{
			if (duration > 0)
			{
				// Tween the target point itself; the camera follow will naturally ease along with it.
				FlxTween.tween(camFollow, {x: targetX, y: targetY}, duration / playbackRate, {ease: FlxEase.sineOut});
			}
			else
			{
				camFollow.set(targetX, targetY);
			}
		}
	}

	function tweenCamIn() {
		if (Paths.formatToSongPath(SONG.song) == 'tutorial' && cameraTwn == null && FlxG.camera.zoom != 1.3) {
			cameraTwn = FlxTween.tween(FlxG.camera, {zoom: 1.3}, (Conductor.stepCrochet * 4 / 1000), {ease: FlxEase.elasticInOut, onComplete:
				function (twn:FlxTween) {
					cameraTwn = null;
				}
			});
		}
	}

	function snapCamFollowToPos(x:Float, y:Float) {
		camFollow.set(x, y);
		camFollowPos.setPosition(x, y);
	}

	public function finishSong(?ignoreNoteOffset:Bool = false):Void
	{
		var finishCallback:Void->Void = endSong; //In case you want to change it in a specific song.

		updateTime = false;
		FlxG.sound.music.volume = 0;
		vocals.volume = 0;
		vocals.pause();
		if(ClientPrefs.noteOffset <= 0 || ignoreNoteOffset) {
			finishCallback();
		} else {
			finishTimer = new FlxTimer().start(ClientPrefs.noteOffset / 1000, function(tmr:FlxTimer) {
				finishCallback();
			});
		}
	}


	public var transitioning = false;
	public function endSong():Void
	{
		//Should kill you if you tried to cheat
		if(!startingSong) {
			notes.forEach(function(daNote:Note) {
				if(daNote.strumTime < songLength - Conductor.safeZoneOffset) {
					health -= 0.05 * healthLoss;
				}
			});
			for (daNote in unspawnNotes) {
				if(daNote.strumTime < songLength - Conductor.safeZoneOffset) {
					health -= 0.05 * healthLoss;
				}
			}

			if(doDeathCheck()) {
				return;
			}
		}

		timeBarBG.visible = false;
		timeBar.visible = false;
		timeTxt.visible = false;
		if (mcTimeBarOutline != null) mcTimeBarOutline.visible = false;
		if (mcTimeBarBG != null) mcTimeBarBG.visible = false;
		if (mcTimeBar != null) mcTimeBar.visible = false;
		if (songTimeTxt != null) songTimeTxt.visible = false;
		canPause = false;
		endingSong = true;
		camZooming = false;
		inCutscene = false;
		updateTime = false;

		deathCounter = 0;
		seenCutscene = false;

		#if ACHIEVEMENTS_ALLOWED
		if(achievementObj != null) {
			return;
		} else {
			var achieve:String = checkForAchievement(['week1_nomiss', 'week2_nomiss', 'week3_nomiss', 'week4_nomiss',
				'week5_nomiss', 'week6_nomiss', 'week7_nomiss', 'ur_bad',
				'ur_good', 'hype', 'two_keys', 'toastie', 'debugger']);

			if(achieve != null) {
				startAchievement(achieve);
				return;
			}
		}
		#end

		var ret:Dynamic = callOnLuas('onEndSong', [], false);
		//XT: Dialogue autoload
		if (ret != FunkinLua.Function_Stop && isStoryMode && dialogueEndJson != null) {
			canPause = false;
			endingSong = true;
			camZooming = false;
			inCutscene = true;
			startDialogue(dialogueEndJson);
			return;
		} else {
			dialogueEndJson = null;
		}
		//
		if(ret != FunkinLua.Function_Stop && !transitioning) {
			if (SONG.validScore)
			{
				#if !switch
				var percent:Float = ratingPercent;
				if(Math.isNaN(percent)) percent = 0;
				Highscore.saveScore(SONG.song, songScore, storyDifficulty, percent);
				#end
			}
			playbackRate = 1;

			if (chartingMode)
			{
				openChartEditor();
				return;
			}

			if (isStoryMode)
			{
				campaignScore += songScore;
				campaignMisses += songMisses;

				storyPlaylist.remove(storyPlaylist[0]);

				if (storyPlaylist.length <= 0)
				{
					WeekData.loadTheFirstEnabledMod();
					FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
					var menuVol:Float = ClientPrefs.musicVolume;
					if (menuVol < 0) menuVol = 0;
					if (menuVol > 1) menuVol = 1;
					if (FlxG.sound.music != null) FlxG.sound.music.fadeIn(0.5, 0, menuVol);

					cancelMusicFadeTween();
					if(FlxTransitionableState.skipNextTransIn) {
						CustomFadeTransition.nextCamera = null;
					}
					MusicBeatState.switchState(MusicBeatState.STORYMODE_STATE); //XT: Scripted states

					// if ()
					if(!ClientPrefs.getGameplaySetting('practice', false) && !ClientPrefs.getGameplaySetting('botplay', false)) {
						StoryMenuState.weekCompleted.set(WeekData.weeksList[storyWeek], true);

						if (SONG.validScore)
						{
							Highscore.saveWeekScore(WeekData.getWeekFileName(), campaignScore, storyDifficulty);
						}

						FlxG.save.data.weekCompleted = StoryMenuState.weekCompleted;
						FlxG.save.flush();
					}
					changedDifficulty = false;
				}
				else
				{
					var difficulty:String = CoolUtil.getDifficultyFilePath();

					trace('LOADING NEXT SONG');
					trace(Paths.formatToSongPath(PlayState.storyPlaylist[0]) + difficulty);

					var winterHorrorlandNext = (Paths.formatToSongPath(SONG.song) == "eggnog");
					if (winterHorrorlandNext)
					{
						var blackShit:FlxSprite = new FlxSprite(-FlxG.width * FlxG.camera.zoom,
							-FlxG.height * FlxG.camera.zoom).makeGraphic(FlxG.width * 3, FlxG.height * 3, FlxColor.BLACK);
						blackShit.scrollFactor.set();
						add(blackShit);
						camHUD.visible = false;

						FlxG.sound.play(Paths.sound('Lights_Shut_off'));
					}

					FlxTransitionableState.skipNextTransIn = true;
					FlxTransitionableState.skipNextTransOut = true;

					prevCamFollow = camFollow;
					prevCamFollowPos = camFollowPos;

					PlayState.curFolder = Paths.formatToSongPath(PlayState.storyPlaylist[0]); //XT: Data folder
					PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0] + difficulty, PlayState.storyPlaylist[0]);
					if (PlayState.SONG == null) {
						cancelMusicFadeTween();
						var msg = 'Missing/invalid chart!\n\n' + (Song.lastLoadError != null ? Song.lastLoadError : 'Song data could not be loaded.');
						MusicBeatState.switchState(new ErrorState(msg, MusicBeatState.STORYMODE_STATE));
						transitioning = true;
						return;
					}
					FlxG.sound.music.stop();

					if(winterHorrorlandNext) {
						new FlxTimer().start(1.5, function(tmr:FlxTimer) {
							cancelMusicFadeTween();
							LoadingState.loadAndSwitchState(new PlayState());
						});
					} else {
						cancelMusicFadeTween();
						LoadingState.loadAndSwitchState(new PlayState());
					}
				}
			}
			else
			{
				trace('WENT BACK TO FREEPLAY??');
				WeekData.loadTheFirstEnabledMod();
				cancelMusicFadeTween();
				if(FlxTransitionableState.skipNextTransIn) {
					CustomFadeTransition.nextCamera = null;
				}
				MusicBeatState.switchState(MusicBeatState.FREEPLAY_STATE); //XT: Scripted states
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				var menuVol:Float = ClientPrefs.musicVolume;
				if (menuVol < 0) menuVol = 0;
				if (menuVol > 1) menuVol = 1;
				if (FlxG.sound.music != null) FlxG.sound.music.fadeIn(0.5, 0, menuVol);
				changedDifficulty = false;
			}
			transitioning = true;
		}
	}

	#if ACHIEVEMENTS_ALLOWED
	var achievementObj:AchievementObject = null;
	function startAchievement(achieve:String) {
		achievementObj = new AchievementObject(achieve, camOther);
		achievementObj.onFinish = achievementEnd;
		add(achievementObj);
		trace('Giving achievement ' + achieve);
	}
	function achievementEnd():Void
	{
		achievementObj = null;
		if(endingSong && !inCutscene) {
			endSong();
		}
	}
	#end

	public function KillNotes() {
		while(notes.length > 0) {
			var daNote:Note = notes.members[0];
			daNote.active = false;
			daNote.visible = false;

			daNote.kill();
			notes.remove(daNote, true);
			daNote.destroy();
		}
		unspawnNotes = [];
		eventNotes = [];
	}

	public var totalPlayed:Int = 0;
	public var totalNotesHit:Float = 0.0;

	public var showCombo:Bool = false;
	public var showComboNum:Bool = true;
	public var showRating:Bool = true;

	private function cachePopUpScore()
	{
		var pixelShitPart1:String = '';
		var pixelShitPart2:String = '';
		if (isPixelStage)
		{
			pixelShitPart1 = 'pixelUI/';
			pixelShitPart2 = '-pixel';
		}

		Paths.image(pixelShitPart1 + "sick" + pixelShitPart2);
		Paths.image(pixelShitPart1 + "good" + pixelShitPart2);
		Paths.image(pixelShitPart1 + "bad" + pixelShitPart2);
		Paths.image(pixelShitPart1 + "shit" + pixelShitPart2);
		Paths.image(pixelShitPart1 + "combo" + pixelShitPart2);
		
		for (i in 0...10) {
			Paths.image(pixelShitPart1 + 'num' + i + pixelShitPart2);
		}
	}

	private function popUpScore(note:Note = null):Void
	{
		var noteDiff:Float = Math.abs(note.strumTime - Conductor.songPosition + ClientPrefs.ratingOffset);
		//trace(noteDiff, ' ' + Math.abs(note.strumTime - Conductor.songPosition));

		// boyfriend.playAnim('hey');
		vocals.volume = ClientPrefs.getGameplayMusicVolume();

		var placement:String = Std.string(combo);

		var coolText:FlxText = new FlxText(0, 0, 0, placement, 32);
		coolText.screenCenter();
		coolText.x = FlxG.width * 0.35;
		//

		var rating:FlxSprite = new FlxSprite();
		var score:Int = 350;

		//tryna do MS based judgment due to popular demand
		var daRating:Rating = Conductor.judgeNote(note, noteDiff / playbackRate);

		totalNotesHit += daRating.ratingMod;
		note.ratingMod = daRating.ratingMod;
		if(!note.ratingDisabled) daRating.increase();
		note.rating = daRating.name;
		score = daRating.score;

		if(daRating.noteSplash && !note.noteSplashDisabled)
		{
			spawnNoteSplashOnNote(note);
		}

		if(!practiceMode && !cpuControlled) {
			songScore += score;
			if(!note.ratingDisabled)
			{
				songHits++;
				totalPlayed++;
				RecalculateRating(false);
			}
		}

		var pixelShitPart1:String = "";
		var pixelShitPart2:String = '';

		if (PlayState.isPixelStage)
		{
			pixelShitPart1 = 'pixelUI/';
			pixelShitPart2 = '-pixel';
		}

		rating.loadGraphic(Paths.image(pixelShitPart1 + daRating.image + pixelShitPart2));
		rating.cameras = [camHUD];
		rating.screenCenter();
		rating.x = coolText.x - 40;
		rating.y -= 60;
		rating.acceleration.y = 550 * playbackRate * playbackRate;
		rating.velocity.y -= FlxG.random.int(140, 175) * playbackRate;
		rating.velocity.x -= FlxG.random.int(0, 10) * playbackRate;
		rating.visible = (!ClientPrefs.hideHud && showRating) && !cpuControlled; //XT: Botplay
		rating.x += ClientPrefs.comboOffset[0];
		rating.y -= ClientPrefs.comboOffset[1];

		var comboSpr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(pixelShitPart1 + 'combo' + pixelShitPart2));
		comboSpr.cameras = [camHUD];
		comboSpr.screenCenter();
		comboSpr.x = coolText.x;
		comboSpr.acceleration.y = FlxG.random.int(200, 300) * playbackRate * playbackRate;
		comboSpr.velocity.y -= FlxG.random.int(140, 160) * playbackRate;
		comboSpr.visible = (!ClientPrefs.hideHud && showCombo) && !cpuControlled; //XT: Botplay
		comboSpr.x += ClientPrefs.comboOffset[0];
		comboSpr.y -= ClientPrefs.comboOffset[1];
		comboSpr.y += 60;
		comboSpr.velocity.x += FlxG.random.int(1, 10) * playbackRate;

		insert(members.indexOf(strumLineNotes), rating);
		
		if (!ClientPrefs.comboStacking)
		{
			if (lastRating != null) lastRating.kill();
			lastRating = rating;
		}

		if (!PlayState.isPixelStage)
		{
			rating.setGraphicSize(Std.int(rating.width * 0.7));
			rating.antialiasing = ClientPrefs.globalAntialiasing;
			comboSpr.setGraphicSize(Std.int(comboSpr.width * 0.7));
			comboSpr.antialiasing = ClientPrefs.globalAntialiasing;
		}
		else
		{
			rating.setGraphicSize(Std.int(rating.width * daPixelZoom * 0.85));
			comboSpr.setGraphicSize(Std.int(comboSpr.width * daPixelZoom * 0.85));
		}

		comboSpr.updateHitbox();
		rating.updateHitbox();

		var seperatedScore:Array<Int> = [];

		if(combo >= 1000) {
			seperatedScore.push(Math.floor(combo / 1000) % 10);
		}
		seperatedScore.push(Math.floor(combo / 100) % 10);
		seperatedScore.push(Math.floor(combo / 10) % 10);
		seperatedScore.push(combo % 10);

		var daLoop:Int = 0;
		var xThing:Float = 0;
		if (showCombo)
		{
			insert(members.indexOf(strumLineNotes), comboSpr);
		}
		if (!ClientPrefs.comboStacking)
		{
			if (lastCombo != null) lastCombo.kill();
			lastCombo = comboSpr;
		}
		if (lastScore != null)
		{
			while (lastScore.length > 0)
			{
				lastScore[0].kill();
				lastScore.remove(lastScore[0]);
			}
		}
		for (i in seperatedScore)
		{
			var numScore:FlxSprite = new FlxSprite().loadGraphic(Paths.image(pixelShitPart1 + 'num' + Std.int(i) + pixelShitPart2));
			numScore.cameras = [camHUD];
			numScore.screenCenter();
			numScore.x = coolText.x + (43 * daLoop) - 90;
			numScore.y += 80;

			numScore.x += ClientPrefs.comboOffset[2];
			numScore.y -= ClientPrefs.comboOffset[3];
			
			if (!ClientPrefs.comboStacking)
				lastScore.push(numScore);

			if (!PlayState.isPixelStage)
			{
				numScore.antialiasing = ClientPrefs.globalAntialiasing;
				numScore.setGraphicSize(Std.int(numScore.width * 0.5));
			}
			else
			{
				numScore.setGraphicSize(Std.int(numScore.width * daPixelZoom));
			}
			numScore.updateHitbox();

			numScore.acceleration.y = FlxG.random.int(200, 300) * playbackRate * playbackRate;
			numScore.velocity.y -= FlxG.random.int(140, 160) * playbackRate;
			numScore.velocity.x = FlxG.random.float(-5, 5) * playbackRate;
			numScore.visible = !ClientPrefs.hideHud && !cpuControlled; //XT: Botplay

			//if (combo >= 10 || combo == 0)
			if(showComboNum)
				insert(members.indexOf(strumLineNotes), numScore);

			FlxTween.tween(numScore, {alpha: 0}, 0.2 / playbackRate, {
				onComplete: function(tween:FlxTween)
				{
					numScore.destroy();
				},
				startDelay: Conductor.crochet * 0.001 / playbackRate
			});

			daLoop++;
			if(numScore.x > xThing) xThing = numScore.x;
		}
		comboSpr.x = xThing + 50;
		/*
			trace(combo);
			trace(seperatedScore);
		 */

		coolText.text = Std.string(seperatedScore);
		// add(coolText);

		FlxTween.tween(rating, {alpha: 0}, 0.2 / playbackRate, {
			startDelay: Conductor.crochet * 0.001 / playbackRate
		});

		FlxTween.tween(comboSpr, {alpha: 0}, 0.2 / playbackRate, {
			onComplete: function(tween:FlxTween)
			{
				coolText.destroy();
				comboSpr.destroy();

				rating.destroy();
			},
			startDelay: Conductor.crochet * 0.002 / playbackRate
		});
	}

	public var strumsBlocked:Array<Bool> = [];
	private function onKeyPress(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(eventKey);
		//trace('Pressed: ' + eventKey);

		if (!cpuControlled && startedCountdown && !paused && key > -1 && (FlxG.keys.checkStatus(eventKey, JUST_PRESSED) || ClientPrefs.controllerMode))
		{
			if(!boyfriend.stunned && generatedMusic && !endingSong)
			{
				//more accurate hit time for the ratings?
				var lastTime:Float = Conductor.songPosition;
				Conductor.songPosition = FlxG.sound.music.time;

				var canMiss:Bool = !ClientPrefs.ghostTapping;

				// heavily based on my own code LOL if it aint broke dont fix it
				var pressNotes:Array<Note> = [];
				//var notesDatas:Array<Int> = [];
				var notesStopped:Bool = false;

				var sortedNotesList:Array<Note> = [];
				notes.forEachAlive(function(daNote:Note)
				{
					if (strumsBlocked[daNote.noteData] != true && daNote.canBeHit && daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit && !daNote.isSustainNote && !daNote.blockHit)
					{
						if(daNote.noteData == key)
						{
							sortedNotesList.push(daNote);
							//notesDatas.push(daNote.noteData);
						}
						canMiss = true;
					}
				});
				sortedNotesList.sort(sortHitNotes);

				if (sortedNotesList.length > 0) {
					for (epicNote in sortedNotesList)
					{
						for (doubleNote in pressNotes) {
							if (Math.abs(doubleNote.strumTime - epicNote.strumTime) < 1) {
								doubleNote.kill();
								notes.remove(doubleNote, true);
								doubleNote.destroy();
							} else
								notesStopped = true;
						}

						// eee jack detection before was not super good
						if (!notesStopped) {
							goodNoteHit(epicNote);
							pressNotes.push(epicNote);
						}

					}
				}

				// I dunno what you need this for but here you go
				//									- Shubs

				// Shubs, this is for the "Just the Two of Us" achievement lol
				//									- Shadow Mario
				keysPressed[key] = true;

				//more accurate hit time for the ratings? part 2 (Now that the calculations are done, go back to the time it was before for not causing a note stutter)
				Conductor.songPosition = lastTime;
			}

			var spr:StrumNote = playerStrums.members[key];
			if(strumsBlocked[key] != true && spr != null && spr.animation.curAnim.name != 'confirm')
			{
				spr.playAnim('pressed');
				spr.resetAnim = 0;
			}
			callOnLuas('onKeyPress', [key]);
		}
		//trace('pressed: ' + controlArray);
	}

	function sortHitNotes(a:Note, b:Note):Int
	{
		if (a.lowPriority && !b.lowPriority)
			return 1;
		else if (!a.lowPriority && b.lowPriority)
			return -1;

		return FlxSort.byValues(FlxSort.ASCENDING, a.strumTime, b.strumTime);
	}

	private function onKeyRelease(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(eventKey);
		if(!cpuControlled && startedCountdown && !paused && key > -1)
		{
			var spr:StrumNote = playerStrums.members[key];
			if(spr != null)
			{
				spr.playAnim('static');
				spr.resetAnim = 0;
			}
			callOnLuas('onKeyRelease', [key]);
		}
		//trace('released: ' + controlArray);
	}

	private function getKeyFromEvent(key:FlxKey):Int
	{
		if(key != NONE)
		{
			for (i in 0...keysArray.length)
			{
				for (j in 0...keysArray[i].length)
				{
					if(key == keysArray[i][j])
					{
						return i;
					}
				}
			}
		}
		return -1;
	}

	// Hold notes
	private function keyShit():Void
	{
		// HOLDING
		var parsedHoldArray:Array<Bool> = parseKeys();

		// TO DO: Find a better way to handle controller inputs, this should work for now
		if(ClientPrefs.controllerMode)
		{
			var parsedArray:Array<Bool> = parseKeys('_P');
			if(parsedArray.contains(true))
			{
				for (i in 0...parsedArray.length)
				{
					if(parsedArray[i] && strumsBlocked[i] != true)
						onKeyPress(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, true, -1, keysArray[i][0]));
				}
			}
		}

		// FlxG.watch.addQuick('asdfa', upP);
		if (startedCountdown && !boyfriend.stunned && generatedMusic)
		{
			// rewritten inputs??? 
			notes.forEachAlive(function(daNote:Note)
			{
				// hold note functions
				if (strumsBlocked[daNote.noteData] != true && daNote.isSustainNote && parsedHoldArray[daNote.noteData] && daNote.canBeHit
				&& daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit && !daNote.blockHit) {
					goodNoteHit(daNote);
				}
			});

			if (parsedHoldArray.contains(true) && !endingSong) {
				#if ACHIEVEMENTS_ALLOWED
				var achieve:String = checkForAchievement(['oversinging']);
				if (achieve != null) {
					startAchievement(achieve);
				}
				#end
			}
			else if (boyfriend.animation.curAnim != null && boyfriend.holdTimer > Conductor.stepCrochet * (0.0011 / FlxG.sound.music.pitch) * boyfriend.singDuration && boyfriend.animation.curAnim.name.startsWith('sing') && !boyfriend.animation.curAnim.name.endsWith('miss'))
			{
				boyfriend.dance();
				//boyfriend.animation.curAnim.finish();
			}
		}

		// TO DO: Find a better way to handle controller inputs, this should work for now
		if(ClientPrefs.controllerMode || strumsBlocked.contains(true))
		{
			var parsedArray:Array<Bool> = parseKeys('_R');
			if(parsedArray.contains(true))
			{
				for (i in 0...parsedArray.length)
				{
					if(parsedArray[i] || strumsBlocked[i] == true)
						onKeyRelease(new KeyboardEvent(KeyboardEvent.KEY_UP, true, true, -1, keysArray[i][0]));
				}
			}
		}
	}

	private function parseKeys(?suffix:String = ''):Array<Bool>
	{
		var ret:Array<Bool> = [];
		for (i in 0...controlArray.length)
		{
			ret[i] = Reflect.getProperty(controls, controlArray[i] + suffix);
		}
		return ret;
	}

	function noteMiss(daNote:Note):Void { //You didn't hit the key and let it go offscreen, also used by Hurt Notes
		//Dupe note remove
		notes.forEachAlive(function(note:Note) {
			if (daNote != note && daNote.mustPress && daNote.noteData == note.noteData && daNote.isSustainNote == note.isSustainNote && Math.abs(daNote.strumTime - note.strumTime) < 1) {
				note.kill();
				notes.remove(note, true);
				note.destroy();
			}
		});
		combo = 0;
		var dmg:Float = daNote.missHealth * healthLoss;
		health -= dmg;
		triggerPlayerDamageFx(dmg);
		
		if(instakillOnMiss)
		{
			vocals.volume = 0;
			doDeathCheck(true);
		}

		//For testing purposes
		//trace(daNote.missHealth);
		songMisses++;
		vocals.volume = 0;
		if(!practiceMode) songScore -= 10;

		totalPlayed++;
		RecalculateRating(true);

		var char:Character = boyfriend;
		if(daNote.gfNote) {
			char = gf;
		}

		if(char != null && !daNote.noMissAnimation && char.hasMissAnimations)
		{
			var animToPlay:String = singAnimations[Std.int(Math.abs(daNote.noteData))] + 'miss' + daNote.animSuffix;
			char.playAnim(animToPlay, true);
		}

		callOnLuas('noteMiss', [notes.members.indexOf(daNote), daNote.noteData, daNote.noteType, daNote.isSustainNote]);
	}

	function noteMissPress(direction:Int = 1):Void //You pressed a key when there was no notes to press for this key
	{
		if(ClientPrefs.ghostTapping) return; //fuck it

		if (!boyfriend.stunned)
		{
			var dmg:Float = 0.05 * healthLoss;
			health -= dmg;
			triggerPlayerDamageFx(dmg);
			if(instakillOnMiss)
			{
				vocals.volume = 0;
				doDeathCheck(true);
			}

			if (combo > 5 && gf != null && gf.animOffsets.exists('sad'))
			{
				gf.playAnim('sad');
			}
			combo = 0;

			if(!practiceMode) songScore -= 10;
			if(!endingSong) {
				songMisses++;
			}
			totalPlayed++;
			RecalculateRating(true);

			FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), FlxG.random.float(0.1, 0.2));
			// FlxG.sound.play(Paths.sound('missnote1'), 1, false);
			// FlxG.log.add('played imss note');

			/*boyfriend.stunned = true;

			// get stunned for 1/60 of a second, makes you able to
			new FlxTimer().start(1 / 60, function(tmr:FlxTimer)
			{
				boyfriend.stunned = false;
			});*/

			if(boyfriend.hasMissAnimations) {
				boyfriend.playAnim(singAnimations[Std.int(Math.abs(direction))] + 'miss', true);
			}
			vocals.volume = 0;
		}
		callOnLuas('noteMissPress', [direction]);
	}

	private inline function sustainFreezeBufferMs():Float
	{
		// Lua script uses 52ms; scale up for wider safe windows so it stays stable on slower charts.
		return Math.max(SUSTAIN_FREEZE_MIN_BUFFER_MS, Conductor.safeZoneOffset * 0.5);
	}

	private inline function clampAnimFrame(anim:FlxAnimation, desiredFrame:Int):Int
	{
		if (anim == null || anim.frames == null || anim.frames.length <= 0) return 0;
		if (desiredFrame < 0) return 0;
		if (desiredFrame >= anim.frames.length) return anim.frames.length - 1;
		return desiredFrame;
	}

	private inline function sustainFreezeRegister(charIndex:Int, note:Note):Void
	{
		if (note == null) return;
		var now:Float = Conductor.songPosition;
		if (note.isSustainNote)
		{
			var isTail:Bool = (note.nextNote == null || !note.nextNote.isSustainNote);
			sustainLastHit[charIndex] = isTail ? (now - SUSTAIN_FREEZE_TAIL_SHIFT_MS) : now;
			sustainIsLongNote[charIndex] = true;
		}
		else
		{
			if (note.sustainLength > 0)
			{
				sustainIsLongNote[charIndex] = true;
				sustainLastHit[charIndex] = now;
			}
			else
			{
				sustainIsLongNote[charIndex] = false;
				sustainLastHit[charIndex] = -1000;
			}
		}
	}

	private inline function sustainFreezeUpdateChar(charIndex:Int, char:Character):Void
	{
		if (char == null || char.animation == null || char.animation.curAnim == null) return;

		var animName:String = char.animation.curAnim.name;
		if (animName == null) animName = '';
		var isSinging:Bool = animName.toLowerCase().indexOf('sing') != -1;
		if (!isSinging)
		{
			sustainIsLongNote[charIndex] = false;
			return;
		}

		var time:Float = Conductor.songPosition;
		var bufferTime:Float = sustainFreezeBufferMs();
		if (sustainIsLongNote[charIndex] && (time - sustainLastHit[charIndex]) < bufferTime)
		{
			// While the sustain is being held, lock the sing animation to the first frame.
			char.animation.curAnim.curFrame = clampAnimFrame(char.animation.curAnim, SUSTAIN_FREEZE_LOCK_FRAME);
			char.animation.curAnim.paused = true;
			char.holdTimer = 0;
		}
		else
		{
			// When the sustain is released (or no longer considered held), let the animation play normally.
			char.animation.curAnim.paused = false;
		}
	}

	private inline function sustainFreezeUpdate(elapsed:Float):Void
	{
		if (!generatedMusic || paused || inCutscene) return;
		sustainFreezeUpdateChar(SUSTAIN_CHAR_BF, boyfriend);
		sustainFreezeUpdateChar(SUSTAIN_CHAR_DAD, dad);
		sustainFreezeUpdateChar(SUSTAIN_CHAR_GF, gf);
	}

	function opponentNoteHit(note:Note):Void
	{
		if (Paths.formatToSongPath(SONG.song) != 'tutorial')
			camZooming = true;

		sustainFreezeRegister(note.gfNote ? SUSTAIN_CHAR_GF : SUSTAIN_CHAR_DAD, note);

		if(note.noteType == 'Hey!' && dad.animOffsets.exists('hey')) {
			dad.playAnim('hey', true);
			dad.specialAnim = true;
			dad.heyTimer = 0.6;
		} else if(!note.noAnimation) {
			var altAnim:String = note.animSuffix;

			if (SONG.notes[curSection] != null)
			{
				if (SONG.notes[curSection].altAnim && !SONG.notes[curSection].gfSection) {
					altAnim = '-alt';
				}
			}

			var char:Character = dad;
			var animToPlay:String = singAnimations[Std.int(Math.abs(note.noteData))] + altAnim;
			if(note.gfNote) {
				char = gf;
			}

			if(char != null)
			{
				var shouldRestart:Bool = true;
				if (note.isSustainNote && char.animation != null && char.animation.curAnim != null)
				{
					var curName:String = char.animation.curAnim.name;
					if (curName == animToPlay || curName == animToPlay + '-loop')
						shouldRestart = false;
				}
				if (shouldRestart)
					char.playAnim(animToPlay, true);
				char.holdTimer = 0;
			}
		}

		if (SONG.needsVoices)
			vocals.volume = ClientPrefs.getGameplayMusicVolume();

		var time:Float = 0.15;
		if(note.isSustainNote && !note.animation.curAnim.name.endsWith('end')) {
			time += 0.15;
		}
		StrumPlayAnim(true, Std.int(Math.abs(note.noteData)), time);
		note.hitByOpponent = true;

		callOnLuas('opponentNoteHit', [notes.members.indexOf(note), Math.abs(note.noteData), note.noteType, note.isSustainNote]);

		if (!note.isSustainNote)
		{
			note.kill();
			notes.remove(note, true);
			note.destroy();
		}
	}

	function goodNoteHit(note:Note):Void
	{
		if (!note.wasGoodHit)
		{
			if(cpuControlled && (note.ignoreNote || note.hitCausesMiss)) return;

			if (ClientPrefs.hitsoundEnabled && ClientPrefs.hitsoundVolume > 0 && !note.hitsoundDisabled)
			{
				try
				{
					FlxG.sound.play(Paths.sound('hitsound'), ClientPrefs.hitsoundVolume);
				}
				catch (e:Dynamic) {}
			}

			if(note.hitCausesMiss) {
				noteMiss(note);
				if(!note.noteSplashDisabled && !note.isSustainNote) {
					spawnNoteSplashOnNote(note);
				}

				if(!note.noMissAnimation)
				{
					switch(note.noteType) {
						case 'Hurt Note': //Hurt note
							if(boyfriend.animation.getByName('hurt') != null) {
								boyfriend.playAnim('hurt', true);
								boyfriend.specialAnim = true;
							}
					}
				}

				note.wasGoodHit = true;
				if (!note.isSustainNote)
				{
					note.kill();
					notes.remove(note, true);
					note.destroy();
				}
				return;
			}

			sustainFreezeRegister(note.gfNote ? SUSTAIN_CHAR_GF : SUSTAIN_CHAR_BF, note);

			if (!note.isSustainNote)
			{
				   combo += 1;
				   if(combo > 9999) combo = 9999;
				   if (combo > maxCombo) maxCombo = combo;
				   popUpScore(note);
			}
			// No healing on successful note hits (health is managed by passive regen instead)

			if(!note.noAnimation) {
				var baseAnim:String = singAnimations[Std.int(Math.abs(note.noteData))];
				var fullAnim:String = baseAnim + note.animSuffix;
				var targetChar:Character = boyfriend;
				if (note.gfNote) targetChar = gf;

				if (targetChar != null)
				{
					var shouldRestart:Bool = true;
					if (note.isSustainNote && targetChar.animation != null && targetChar.animation.curAnim != null)
					{
						var curName:String = targetChar.animation.curAnim.name;
						if (curName == fullAnim || curName == fullAnim + '-loop')
							shouldRestart = false;
					}
					if (shouldRestart)
						targetChar.playAnim(fullAnim, true);
					targetChar.holdTimer = 0;
				}

				if(note.noteType == 'Hey!') {
					if(boyfriend.animOffsets.exists('hey')) {
						boyfriend.playAnim('hey', true);
						boyfriend.specialAnim = true;
						boyfriend.heyTimer = 0.6;
					}

					if(gf != null && gf.animOffsets.exists('cheer')) {
						gf.playAnim('cheer', true);
						gf.specialAnim = true;
						gf.heyTimer = 0.6;
					}
				}
			}

			if(cpuControlled) {
				var time:Float = 0.15;
				if(note.isSustainNote && !note.animation.curAnim.name.endsWith('end')) {
					time += 0.15;
				}
				StrumPlayAnim(false, Std.int(Math.abs(note.noteData)), time);
			} else {
				var spr = playerStrums.members[note.noteData];
				if(spr != null)
				{
					spr.playAnim('confirm', true);
				}
			}
			note.wasGoodHit = true;
			vocals.volume = ClientPrefs.getGameplayMusicVolume();

			var isSus:Bool = note.isSustainNote; //GET OUT OF MY HEAD, GET OUT OF MY HEAD, GET OUT OF MY HEAD
			var leData:Int = Math.round(Math.abs(note.noteData));
			var leType:String = note.noteType;
			callOnLuas('goodNoteHit', [notes.members.indexOf(note), leData, leType, isSus]);

			if (!note.isSustainNote)
			{
				note.kill();
				notes.remove(note, true);
				note.destroy();
			}
		}
	}

	public function spawnNoteSplashOnNote(note:Note) {
		if(ClientPrefs.noteSplashes && note != null) {
			var strum:StrumNote = playerStrums.members[note.noteData];
			if(strum != null) {
				spawnNoteSplash(strum.x, strum.y, note.noteData, note);
			}
		}
	}

	public function spawnNoteSplash(x:Float, y:Float, data:Int, ?note:Note = null) {
		var skin:String = 'noteSplashes';
		if(PlayState.SONG.splashSkin != null && PlayState.SONG.splashSkin.length > 0) skin = PlayState.SONG.splashSkin;

		var hue:Float = 0;
		var sat:Float = 0;
		var brt:Float = 0;
		if (data > -1 && data < ClientPrefs.arrowHSV.length)
		{
			hue = ClientPrefs.arrowHSV[data][0] / 360;
			sat = ClientPrefs.arrowHSV[data][1] / 100;
			brt = ClientPrefs.arrowHSV[data][2] / 100;
			if(note != null) {
				skin = note.noteSplashTexture;
				hue = note.noteSplashHue;
				sat = note.noteSplashSat;
				brt = note.noteSplashBrt;
			}
		}

		var splash:NoteSplash = grpNoteSplashes.recycle(NoteSplash);
		splash.setupNoteSplash(x, y, data, skin, hue, sat, brt);
		grpNoteSplashes.add(splash);
	}

	var fastCarCanDrive:Bool = true;

	function resetFastCar():Void
	{
		fastCar.x = -12600;
		fastCar.y = FlxG.random.int(140, 250);
		fastCar.velocity.x = 0;
		fastCarCanDrive = true;
	}

	var carTimer:FlxTimer;
	function fastCarDrive()
	{
		//trace('Car drive');
		FlxG.sound.play(Paths.soundRandom('carPass', 0, 1), 0.7);

		fastCar.velocity.x = (FlxG.random.int(170, 220) / FlxG.elapsed) * 3;
		fastCarCanDrive = false;
		carTimer = new FlxTimer().start(2, function(tmr:FlxTimer)
		{
			resetFastCar();
			carTimer = null;
		});
	}

	var trainMoving:Bool = false;
	var trainFrameTiming:Float = 0;

	var trainCars:Int = 8;
	var trainFinishing:Bool = false;
	var trainCooldown:Int = 0;

	function trainStart():Void
	{
		trainMoving = true;
		if (!trainSound.playing)
			trainSound.play(true);
	}

	var startedMoving:Bool = false;

	function updateTrainPos():Void
	{
		if (trainSound.time >= 4700)
		{
			startedMoving = true;
			if (gf != null)
			{
				gf.playAnim('hairBlow');
				gf.specialAnim = true;
			}
		}

		if (startedMoving)
		{
			phillyTrain.x -= 400;

			if (phillyTrain.x < -2000 && !trainFinishing)
			{
				phillyTrain.x = -1150;
				trainCars -= 1;

				if (trainCars <= 0)
					trainFinishing = true;
			}

			if (phillyTrain.x < -4000 && trainFinishing)
				trainReset();
		}
	}

	function trainReset():Void
	{
		if(gf != null)
		{
			gf.danced = false; //Sets head to the correct position once the animation ends
			gf.playAnim('hairFall');
			gf.specialAnim = true;
		}
		phillyTrain.x = FlxG.width + 200;
		trainMoving = false;
		// trainSound.stop();
		// trainSound.time = 0;
		trainCars = 8;
		trainFinishing = false;
		startedMoving = false;
	}

	function lightningStrikeShit():Void
	{
		FlxG.sound.play(Paths.soundRandom('thunder_', 1, 2));
		if(!ClientPrefs.lowQuality) halloweenBG.animation.play('halloweem bg lightning strike');

		lightningStrikeBeat = curBeat;
		lightningOffset = FlxG.random.int(8, 24);

		if(boyfriend.animOffsets.exists('scared')) {
			boyfriend.playAnim('scared', true);
		}

		if(gf != null && gf.animOffsets.exists('scared')) {
			gf.playAnim('scared', true);
		}

		if(ClientPrefs.camZooms) {
			FlxG.camera.zoom += 0.015;
			camHUD.zoom += 0.03;

			if(!camZooming) { //Just a way for preventing it to be permanently zoomed until Skid & Pump hits a note
				FlxTween.tween(FlxG.camera, {zoom: defaultCamZoom}, 0.5);
				FlxTween.tween(camHUD, {zoom: 1}, 0.5);
			}
		}

		if(ClientPrefs.flashing) {
			halloweenWhite.alpha = 0.4;
			FlxTween.tween(halloweenWhite, {alpha: 0.5}, 0.075);
			FlxTween.tween(halloweenWhite, {alpha: 0}, 0.25, {startDelay: 0.15});
		}
	}

	function killHenchmen():Void
	{
		if(!ClientPrefs.lowQuality && ClientPrefs.violence && curStage == 'limo') {
			if(limoKillingState < 1) {
				limoMetalPole.x = -400;
				limoMetalPole.visible = true;
				limoLight.visible = true;
				limoCorpse.visible = false;
				limoCorpseTwo.visible = false;
				limoKillingState = 1;

				#if ACHIEVEMENTS_ALLOWED
				Achievements.henchmenDeath++;
				FlxG.save.data.henchmenDeath = Achievements.henchmenDeath;
				var achieve:String = checkForAchievement(['roadkill_enthusiast']);
				if (achieve != null) {
					startAchievement(achieve);
				} else {
					FlxG.save.flush();
				}
				FlxG.log.add('Deaths: ' + Achievements.henchmenDeath);
				#end
			}
		}
	}

	function resetLimoKill():Void
	{
		if(curStage == 'limo') {
			limoMetalPole.x = -500;
			limoMetalPole.visible = false;
			limoLight.x = -500;
			limoLight.visible = false;
			limoCorpse.x = -500;
			limoCorpse.visible = false;
			limoCorpseTwo.x = -500;
			limoCorpseTwo.visible = false;
		}
	}

	var tankX:Float = 400;
	var tankSpeed:Float = FlxG.random.float(5, 7);
	var tankAngle:Float = FlxG.random.int(-90, 45);

	function moveTank(?elapsed:Float = 0):Void
	{
		if(!inCutscene)
		{
			tankAngle += elapsed * tankSpeed;
			tankGround.angle = tankAngle - 90 + 15;
			tankGround.x = tankX + 1500 * Math.cos(Math.PI / 180 * (1 * tankAngle + 180));
			tankGround.y = 1300 + 1100 * Math.sin(Math.PI / 180 * (1 * tankAngle + 180));
		}
	}

	override function destroy() {
		#if desktop
		try {
			windowTitleSong = null;
			windowTitleCreator = null;
			windowTitleLastSecond = -1;
			if (baseWindowTitle != null && baseWindowTitle.length > 0)
				Application.current.window.title = baseWindowTitle;
		} catch(e:Dynamic) {
			// ignore
		}
		#end
		#if (hxCodec >= "2.6.0")
		stopStageVideo();
		#end
		for (lua in luaArray) {
			lua.call('onDestroy', []);
			lua.stop();
		}
		luaArray = [];

		#if hscript
		if(FunkinLua.hscript != null) FunkinLua.hscript = null;
		#end

		if(!ClientPrefs.controllerMode)
		{
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}
		FlxAnimationController.globalSpeed = 1;
		FlxG.sound.music.pitch = 1;
		super.destroy();
	}

	public static function cancelMusicFadeTween() {
		if(FlxG.sound.music.fadeTween != null) {
			FlxG.sound.music.fadeTween.cancel();
		}
		FlxG.sound.music.fadeTween = null;
	}

	var lastStepHit:Int = -1;
	override function stepHit()
	{
		super.stepHit();
		if (Math.abs(FlxG.sound.music.time - (Conductor.songPosition - Conductor.offset)) > (20 * playbackRate)
			|| (SONG.needsVoices && Math.abs(vocals.time - (Conductor.songPosition - Conductor.offset)) > (20 * playbackRate)))
		{
			resyncVocals();
		}

		if(curStep == lastStepHit) {
			return;
		}

		lastStepHit = curStep;
		setOnLuas('curStep', curStep);
		callOnLuas('onStepHit', []);
	}

	var lightningStrikeBeat:Int = 0;
	var lightningOffset:Int = 8;

	var lastBeatHit:Int = -1;

	override function beatHit()
	{
		super.beatHit();

		if(lastBeatHit >= curBeat) {
			//trace('BEAT HIT: ' + curBeat + ', LAST HIT: ' + lastBeatHit);
			return;
		}

		if (generatedMusic)
		{
			notes.sort(sortByRenderOrder, ClientPrefs.downScroll ? FlxSort.ASCENDING : FlxSort.DESCENDING);
		}

		// Ported Lua behavior: initialize camera move system on the first 4-beat tick.
		if (camMoveEnabled && curBeat % 4 == 0 && camMoveCurrentSection == null)
		{
			camMoveCurrentSection = '';
		}

		// Both icons bop together on beat (angle + hop + scale).
		bopIconAnglesByTick(curBeat);

		if (gf != null && curBeat % Math.round(gfSpeed * gf.danceEveryNumBeats) == 0 && gf.animation.curAnim != null && !gf.animation.curAnim.name.startsWith("sing") && !gf.stunned)
		{
			gf.dance();
		}
		if (curBeat % boyfriend.danceEveryNumBeats == 0 && boyfriend.animation.curAnim != null && !boyfriend.animation.curAnim.name.startsWith('sing') && !boyfriend.stunned)
		{
			boyfriend.dance();
		}
		if (curBeat % dad.danceEveryNumBeats == 0 && dad.animation.curAnim != null && !dad.animation.curAnim.name.startsWith('sing') && !dad.stunned)
		{
			dad.dance();
		}

		switch (curStage)
		{
			case 'cobble-creek':
				syncCobbleBackgroundToBpm();
				if (curBeat % 2 == 0)
				{
					if (cobbleBackground != null && cobbleBackground.animation != null && cobbleBackground.animation.curAnim != null)
						cobbleBackground.animation.play(cobbleBackground.animation.curAnim.name, true);
					if (cobbleMidground != null && cobbleMidground.animation != null && cobbleMidground.animation.curAnim != null)
						cobbleMidground.animation.play(cobbleMidground.animation.curAnim.name, true);
					if (cobbleForeground != null && cobbleForeground.animation != null && cobbleForeground.animation.curAnim != null)
						cobbleForeground.animation.play(cobbleForeground.animation.curAnim.name, true);
				}

			case 'tank':
				if(!ClientPrefs.lowQuality) tankWatchtower.dance();
				foregroundSprites.forEach(function(spr:BGSprite)
				{
					spr.dance();
				});

			case 'school':
				if(!ClientPrefs.lowQuality) {
					bgGirls.dance();
				}

			case 'mall':
				if(!ClientPrefs.lowQuality && upperBoppers != null) {
					upperBoppers.dance(true);
				}

				if(heyTimer <= 0 && bottomBoppers != null) bottomBoppers.dance(true);
				if(santa != null) santa.dance(true);

			case 'limo':
				if(!ClientPrefs.lowQuality) {
					grpLimoDancers.forEach(function(dancer:BackgroundDancer)
					{
						dancer.dance();
					});
				}

				if (FlxG.random.bool(10) && fastCarCanDrive)
					fastCarDrive();
			case "philly":
				if (!trainMoving)
					trainCooldown += 1;

				if (curBeat % 4 == 0)
				{
					curLight = FlxG.random.int(0, phillyLightsColors.length - 1, [curLight]);
					phillyWindow.color = phillyLightsColors[curLight];
					phillyWindow.alpha = 1;
				}

				if (curBeat % 8 == 4 && FlxG.random.bool(30) && !trainMoving && trainCooldown > 8)
				{
					trainCooldown = FlxG.random.int(-4, 0);
					trainStart();
				}
		}

		// Hardcoded Lua-style toggle bump (Cam Boom Speed)
		if (camBopOn)
		{
			if (ClientPrefs.camZooms)
			{
				var camAdd:Float = camBopCam * camZoomingMult;
				var hudAdd:Float = camBopHud * camZoomingMult;
				if (Math.isNaN(camAdd)) camAdd = 0.025;
				if (Math.isNaN(hudAdd)) hudAdd = 0.025;
				if (camAdd < 0) camAdd = 0;
				if (hudAdd < 0) hudAdd = 0;
				if (camAdd > 0.5) camAdd = 0.5;
				if (hudAdd > 0.5) hudAdd = 0.5;
				FlxG.camera.zoom += camAdd;
				camHUD.zoom += hudAdd;
				camZooming = true;
			}
		}

		// Vanilla Psych-style camera bump (OG behavior)
		// Note: Some stages use a very high defaultCamZoom (e.g. 1.5), so a hard 1.35 cutoff would
		// prevent bumps entirely. Cap relative to defaultCamZoom instead.
		var zoomCap:Float = (defaultCamZoom < 1.35) ? 1.35 : (defaultCamZoom + 0.35);
		if (camZooming && FlxG.camera.zoom < zoomCap && ClientPrefs.camZooms && curBeat % 4 == 0)
		{
			FlxG.camera.zoom += 0.03;
			camHUD.zoom += 0.03;
		}

		// Custom event: cam rotate (rotate camera every beat)
		if (camRotateOn)
		{
			var strength:Float = camRotateStrength;
			if (Math.isNaN(strength)) strength = 0;
			if (strength != 0)
			{
				camRotateDir *= -1;
				var beatSec:Float = Conductor.crochet / 1000;
				if (Math.isNaN(beatSec) || beatSec <= 0) beatSec = 0.5;
				var backDur:Float = FlxMath.bound(beatSec * 0.65, 0.05, 0.80);

				if (camRotateTweenOut != null) { camRotateTweenOut.cancel(); camRotateTweenOut = null; }
				if (camRotateTweenBack != null) { camRotateTweenBack.cancel(); camRotateTweenBack = null; }
				if (camRotateHudTweenBack != null) { camRotateHudTweenBack.cancel(); camRotateHudTweenBack = null; }

				var targetAngle:Float = camRotateDir * strength;
				// Snap to the angle immediately, then ease back.
				FlxG.camera.angle = targetAngle;
				camHUD.angle = targetAngle;
				camRotateTweenBack = FlxTween.tween(FlxG.camera, {angle: 0}, backDur, {ease: FlxEase.sineOut, onComplete: function(t2:FlxTween) {
					camRotateTweenBack = null;
				}});
				camRotateHudTweenBack = FlxTween.tween(camHUD, {angle: 0}, backDur, {ease: FlxEase.sineOut, onComplete: function(t3:FlxTween) {
					camRotateHudTweenBack = null;
				}});
			}
		}

		if (curStage == 'spooky' && FlxG.random.bool(10) && curBeat > lightningStrikeBeat + lightningOffset)
		{
			lightningStrikeShit();
		}
		lastBeatHit = curBeat;

		setOnLuas('curBeat', curBeat); //DAWGG?????
		callOnLuas('onBeatHit', []);
	}

	override function sectionHit()
	{
		super.sectionHit();

		if (SONG.notes[curSection] != null)
		{
			if (generatedMusic && !endingSong && !isCameraOnForcedPos)
			{
				moveCameraSection();
			}

			if (SONG.notes[curSection].changeBPM)
			{
				Conductor.changeBPM(SONG.notes[curSection].bpm);
				setOnLuas('curBpm', Conductor.bpm);
				setOnLuas('crochet', Conductor.crochet);
				setOnLuas('stepCrochet', Conductor.stepCrochet);
			}
			setOnLuas('mustHitSection', SONG.notes[curSection].mustHitSection);
			setOnLuas('altAnim', SONG.notes[curSection].altAnim);
			setOnLuas('gfSection', SONG.notes[curSection].gfSection);
		}
		
		setOnLuas('curSection', curSection);
		callOnLuas('onSectionHit', []);
	}

	#if LUA_ALLOWED
	public function startLuasOnFolder(luaFile:String)
	{
		for (script in luaArray)
		{
			if(script.scriptName == luaFile) return false;
		}

		#if MODS_ALLOWED
		var luaToLoad:String = Paths.modFolders(luaFile);
		if(FileSystem.exists(luaToLoad))
		{
			luaArray.push(new FunkinLua(luaToLoad));
			return true;
		}
		else
		{
			luaToLoad = Paths.getPreloadPath(luaFile);
			if(FileSystem.exists(luaToLoad))
			{
				luaArray.push(new FunkinLua(luaToLoad));
				return true;
			}
		}
		#elseif sys
		var luaToLoad:String = Paths.getPreloadPath(luaFile);
		if(OpenFlAssets.exists(luaToLoad))
		{
			luaArray.push(new FunkinLua(luaToLoad));
			return true;
		}
		#end
		return false;
	}
	#end

	public function callOnLuas(event:String, args:Array<Dynamic>, ignoreStops = true, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {
		var returnVal = FunkinLua.Function_Continue;
		#if LUA_ALLOWED
		if(exclusions == null) exclusions = [];
		if(excludeValues == null) excludeValues = [];

		for (script in luaArray) {
			if(exclusions.contains(script.scriptName))
				continue;

			var myValue = script.call(event, args);
			if(myValue == FunkinLua.Function_StopLua && !ignoreStops)
				break;
			
			if(myValue != null && myValue != FunkinLua.Function_Continue) {
				returnVal = myValue;
			}
		}
		#end
		return returnVal;
	}

	public function setOnLuas(variable:String, arg:Dynamic) {
		#if LUA_ALLOWED
		for (i in 0...luaArray.length) {
			luaArray[i].set(variable, arg);
		}
		#end
	}

	function StrumPlayAnim(isDad:Bool, id:Int, time:Float) {
		// Kade-style: don't play opponent receptor hit animations.
		if(isDad) return;
		var spr:StrumNote = playerStrums.members[id];

		if(spr != null) {
			spr.playAnim('confirm', true);
			spr.resetAnim = time;
		}
	}

	public var ratingName:String = '?';
	public var ratingPercent:Float;
	public var ratingFC:String;
	public function RecalculateRating(badHit:Bool = false) {
		setOnLuas('score', songScore);
		setOnLuas('misses', songMisses);
		setOnLuas('hits', songHits);

		var ret:Dynamic = callOnLuas('onRecalculateRating', [], false);
		if(ret != FunkinLua.Function_Stop)
		{
			if(totalPlayed < 1) //Prevent divide by 0
				ratingName = '?';
			else
			{
				// Rating Percent
				ratingPercent = Math.min(1, Math.max(0, totalNotesHit / totalPlayed));
				//trace((totalNotesHit / totalPlayed) + ', Total: ' + totalPlayed + ', notes hit: ' + totalNotesHit);

				// Rating Name
				if(ratingPercent >= 1)
				{
					ratingName = ratingStuff[ratingStuff.length-1][0]; //Uses last string
				}
				else
				{
					for (i in 0...ratingStuff.length-1)
					{
						if(ratingPercent < ratingStuff[i][1])
						{
							ratingName = ratingStuff[i][0];
							break;
						}
					}
				}
			}

			// Rating FC
			ratingFC = "";
			if (sicks > 0) ratingFC = "SFC";
			if (goods > 0) ratingFC = "GFC";
			if (bads > 0 || shits > 0) ratingFC = "FC";
			if (songMisses > 0 && songMisses < 10) ratingFC = "SDCB";
			else if (songMisses >= 10) ratingFC = "Clear";
		}
			   // updateScore(badHit); // Unknown identifier removed

			   // Update the score breakdown UI
			   if (scoreBreakdownValues != null && scoreBreakdownValues.length == 4) {
				   var fcText = (songMisses == 0) ? "FC" : Std.string(songMisses);
				   scoreBreakdownValues[0].text = Std.string(songScore);
				   scoreBreakdownValues[1].text = Std.string(combo);
				   scoreBreakdownValues[2].text = Std.string(maxCombo);
				   scoreBreakdownValues[3].text = fcText;
			   }
		setOnLuas('rating', ratingPercent);
		setOnLuas('ratingName', ratingName);
		setOnLuas('ratingFC', ratingFC);
	}

	#if ACHIEVEMENTS_ALLOWED
	private function checkForAchievement(achievesToCheck:Array<String> = null):String
	{
		if(chartingMode) return null;

		var usedPractice:Bool = (ClientPrefs.getGameplaySetting('practice', false) || ClientPrefs.getGameplaySetting('botplay', false));
		for (i in 0...achievesToCheck.length) {
			var achievementName:String = achievesToCheck[i];
			if(!Achievements.isAchievementUnlocked(achievementName) && !cpuControlled) {
				var unlock:Bool = false;
				
				if (achievementName.contains(WeekData.getWeekFileName()) && achievementName.endsWith('nomiss')) // any FC achievements, name should be "weekFileName_nomiss", e.g: "weekd_nomiss";
				{
					if(isStoryMode && campaignMisses + songMisses < 1 && CoolUtil.difficultyString() == 'HARD'
						&& storyPlaylist.length <= 1 && !changedDifficulty && !usedPractice)
						unlock = true;
				}
				switch(achievementName)
				{
					case 'ur_bad':
						if(ratingPercent < 0.2 && !practiceMode) {
							unlock = true;
						}
					case 'ur_good':
						if(ratingPercent >= 1 && !usedPractice) {
							unlock = true;
						}
					case 'roadkill_enthusiast':
						if(Achievements.henchmenDeath >= 100) {
							unlock = true;
						}
					case 'oversinging':
						if(boyfriend.holdTimer >= 10 && !usedPractice) {
							unlock = true;
						}
					case 'hype':
						if(!boyfriendIdled && !usedPractice) {
							unlock = true;
						}
					case 'two_keys':
						if(!usedPractice) {
							var howManyPresses:Int = 0;
							for (j in 0...keysPressed.length) {
								if(keysPressed[j]) howManyPresses++;
							}

							if(howManyPresses <= 2) {
								unlock = true;
							}
						}
					case 'toastie':
						if(/*ClientPrefs.framerate <= 60 &&*/ !ClientPrefs.shaders && ClientPrefs.lowQuality && !ClientPrefs.globalAntialiasing) {
							unlock = true;
						}
					case 'debugger':
						if(Paths.formatToSongPath(SONG.song) == 'test' && !usedPractice) {
							unlock = true;
						}
				}

				if(unlock) {
					Achievements.unlockAchievement(achievementName);
					return achievementName;
				}
			}
		}
		return null;
	}
	#end

	var curLight:Int = -1;
	var curLightEvent:Int = -1;
}


