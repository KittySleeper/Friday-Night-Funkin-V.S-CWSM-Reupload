package;

import flixel.FlxG;
import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.graphics.FlxGraphic;
import Controls;
#if desktop
import lime.app.Application;
#end

using StringTools;

class ClientPrefs {
	public static var downScroll:Bool = false;
	public static var middleScroll:Bool = false;
	public static var opponentStrums:Bool = true;
	public static var showFPS:Bool = true;
	public static var flashing:Bool = true;
	// Combined setting that drives both lowQuality and globalAntialiasing.
	public static var graphicsQuality:String = 'Fancy';
	public static var globalAntialiasing:Bool = true;
	public static var noteSplashes:Bool = true;
	public static var lowQuality:Bool = false;
	public static var shaders:Bool = true;
	public static var framerate:Int = 60;
	public static var vsync:Bool = false;
	public static var cursing:Bool = true;
	public static var violence:Bool = true;
	public static var camZooms:Bool = true;
	public static var hideHud:Bool = false;
	public static var noteOffset:Int = 0;
	public static var arrowHSV:Array<Array<Int>> = [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]];
	public static var ghostTapping:Bool = true;
	public static var timeBarType:String = 'Time Left';
	public static var scoreZoom:Bool = true;
	public static var noReset:Bool = false;
	public static var healthBarAlpha:Float = 1;
	public static var controllerMode:Bool = false;
	public static var musicVolume:Float = 0.25;
	public static var gameMusicVolume:Float = 1.0;
	public static var soundVolume:Float = 0.5;
	public static var sfxVolume:Float = 0.12;
	public static var hitsoundVolume:Float = 0;
	public static var hitsoundEnabled:Bool = false;
	public static var checkForUpdates:Bool = true;
	public static var comboStacking = true;
	// Developer tool: require enabling this before F5 can toggle the Debug Overlay
	public static var enableDebugOverlayHotkey:Bool = false;
	// If true, menu navigation on the main menu is mouse-only (hover/select)
	public static var mouseOnlySelection:Bool = true;
    // Saved UI layout overrides (per-screen). Currently used for Freeplay positions.
    public static var freeplayLayout:Dynamic = null;
	// Global map of layouts by state name to a map of element path => {x, y}
	public static var layoutByState:Dynamic = null;
	public static var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative', 
		// anyone reading this, amod is multiplicative speed mod, cmod is constant speed mod, and xmod is bpm based speed mod.
		// an amod example would be chartSpeed * multiplier
		// cmod would just be constantSpeed = chartSpeed
		// and xmod basically works by basing the speed on the bpm.
		// iirc (beatsPerSecond * (conductorToNoteDifference / 1000)) * noteSize (110 or something like that depending on it, prolly just use note.height)
		// bps is calculated by bpm / 60
		// oh yeah and you'd have to actually convert the difference to seconds which I already do, because this is based on beats and stuff. but it should work
		// just fine. but I wont implement it because I don't know how you handle sustains and other stuff like that.
		// oh yeah when you calculate the bps divide it by the songSpeed or rate because it wont scroll correctly when speeds exist.
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

	public static var comboOffset:Array<Int> = [0, 0, 0, 0];
	public static var ratingOffset:Int = 0;
	public static var sickWindow:Int = 45;
	public static var goodWindow:Int = 75; //90
	public static var badWindow:Int = 100; //135
	public static var safeFrames:Float = 8; //10

	//Every key has two binds, add your key bind down here and then add your control on options/ControlsSubState.hx and Controls.hx
	public static var keyBinds:Map<String, Array<FlxKey>> = [
		//Key Bind, Name for ControlsSubState
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_up'		=> [W, UP],
		'note_right'	=> [D, RIGHT],
		
		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_up'			=> [W, UP],
		'ui_right'		=> [D, RIGHT],
		
		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [R, NONE],
		
		'volume_mute'	=> [ZERO, NONE],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],
		
		'debug_1'		=> [C, NONE],
		'debug_2'		=> [P, NONE]
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;

	public static function loadDefaultKeys() {
		defaultKeys = keyBinds.copy();
		//trace(defaultKeys);
	}

	public static function saveSettings() {
		FlxG.save.data.downScroll = downScroll;
		FlxG.save.data.middleScroll = middleScroll;
		FlxG.save.data.opponentStrums = opponentStrums;
		FlxG.save.data.showFPS = showFPS;
		FlxG.save.data.flashing = flashing;
		FlxG.save.data.graphicsQuality = graphicsQuality;
		FlxG.save.data.globalAntialiasing = globalAntialiasing;
		FlxG.save.data.noteSplashes = noteSplashes;
		FlxG.save.data.lowQuality = lowQuality;
		FlxG.save.data.shaders = shaders;
		FlxG.save.data.framerate = framerate;
		FlxG.save.data.vsync = vsync;
		//FlxG.save.data.cursing = cursing;
		//FlxG.save.data.violence = violence;
		FlxG.save.data.camZooms = camZooms;
		FlxG.save.data.noteOffset = noteOffset;
		FlxG.save.data.arrowHSV = arrowHSV;
		FlxG.save.data.ghostTapping = ghostTapping;
		FlxG.save.data.scoreZoom = scoreZoom;
		FlxG.save.data.noReset = noReset;
		FlxG.save.data.comboOffset = comboOffset;
		FlxG.save.data.achievementsMap = Achievements.achievementsMap;
		FlxG.save.data.henchmenDeath = Achievements.henchmenDeath;

		FlxG.save.data.ratingOffset = ratingOffset;
		FlxG.save.data.sickWindow = sickWindow;
		FlxG.save.data.goodWindow = goodWindow;
		FlxG.save.data.badWindow = badWindow;
		FlxG.save.data.safeFrames = safeFrames;
		FlxG.save.data.gameplaySettings = gameplaySettings;
		FlxG.save.data.controllerMode = controllerMode;
		FlxG.save.data.musicVolume = musicVolume;
		FlxG.save.data.gameMusicVolume = gameMusicVolume;
		FlxG.save.data.soundVolume = soundVolume;
		FlxG.save.data.sfxVolume = sfxVolume;
		FlxG.save.data.hitsoundVolume = hitsoundVolume;
		FlxG.save.data.hitsoundEnabled = hitsoundEnabled;
		FlxG.save.data.checkForUpdates = checkForUpdates;
		FlxG.save.data.comboStacking = comboStacking;
		FlxG.save.data.mouseOnlySelection = mouseOnlySelection;
        FlxG.save.data.freeplayLayout = freeplayLayout;
		FlxG.save.data.layoutByState = layoutByState;
	
		FlxG.save.flush();

		var save:FlxSave = new FlxSave();
		save.bind('controls_v2', CoolUtil.getSavePath()); //Placing this in a separate save so that it can be manually deleted without removing your Score and stuff
		save.data.customControls = keyBinds;
		save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function loadPrefs() {
		// Removed options: keep them locked to safe defaults.
		hideHud = false;
		healthBarAlpha = 1;
		enableDebugOverlayHotkey = false;
		timeBarType = 'Time Left';

		var hasMusicVolume:Bool = false;
		var hasSoundVolume:Bool = false;
		var hasSfxVolume:Bool = false;
		var hasHitsoundEnabled:Bool = false;
		var hasHitsoundVolume:Bool = false;
		if(FlxG.save.data.downScroll != null) {
			downScroll = FlxG.save.data.downScroll;
		}
		if(FlxG.save.data.middleScroll != null) {
			middleScroll = FlxG.save.data.middleScroll;
		}
		if(FlxG.save.data.opponentStrums != null) {
			opponentStrums = FlxG.save.data.opponentStrums;
		}
		if(FlxG.save.data.showFPS != null) {
			showFPS = FlxG.save.data.showFPS;
			if(Main.fpsVar != null) {
				Main.fpsVar.visible = showFPS;
			}
		}
		if(FlxG.save.data.flashing != null) {
			flashing = FlxG.save.data.flashing;
		}
		if(FlxG.save.data.graphicsQuality != null) {
			graphicsQuality = FlxG.save.data.graphicsQuality;
		}
		if(FlxG.save.data.globalAntialiasing != null) {
			globalAntialiasing = FlxG.save.data.globalAntialiasing;
		}
		if(FlxG.save.data.noteSplashes != null) {
			noteSplashes = FlxG.save.data.noteSplashes;
		}
		if(FlxG.save.data.lowQuality != null) {
			lowQuality = FlxG.save.data.lowQuality;
		}
		// Backward compatibility: if the combined setting wasn't saved, infer it from old prefs.
		if (FlxG.save.data.graphicsQuality == null)
		{
			graphicsQuality = (lowQuality || !globalAntialiasing) ? 'Fast' : 'Fancy';
		}
		applyGraphicsQuality();
		if(FlxG.save.data.shaders != null) {
			shaders = FlxG.save.data.shaders;
		}
		if(FlxG.save.data.framerate != null) {
			framerate = FlxG.save.data.framerate;
		}
		if(FlxG.save.data.vsync != null) {
			vsync = FlxG.save.data.vsync;
		}
		applyFrameRateSettings();
		/*if(FlxG.save.data.cursing != null) {
			cursing = FlxG.save.data.cursing;
		}
		if(FlxG.save.data.violence != null) {
			violence = FlxG.save.data.violence;
		}*/
		if(FlxG.save.data.camZooms != null) {
			camZooms = FlxG.save.data.camZooms;
		}
		if(FlxG.save.data.noteOffset != null) {
			noteOffset = FlxG.save.data.noteOffset;
		}
		if(FlxG.save.data.arrowHSV != null) {
			arrowHSV = FlxG.save.data.arrowHSV;
		}
		if(FlxG.save.data.ghostTapping != null) {
			ghostTapping = FlxG.save.data.ghostTapping;
		}
		if(FlxG.save.data.scoreZoom != null) {
			scoreZoom = FlxG.save.data.scoreZoom;
		}
		if(FlxG.save.data.noReset != null) {
			noReset = FlxG.save.data.noReset;
		}
		if(FlxG.save.data.comboOffset != null) {
			comboOffset = FlxG.save.data.comboOffset;
		}
		
		if(FlxG.save.data.ratingOffset != null) {
			ratingOffset = FlxG.save.data.ratingOffset;
		}
		if(FlxG.save.data.sickWindow != null) {
			sickWindow = FlxG.save.data.sickWindow;
		}
		if(FlxG.save.data.goodWindow != null) {
			goodWindow = FlxG.save.data.goodWindow;
		}
		if(FlxG.save.data.badWindow != null) {
			badWindow = FlxG.save.data.badWindow;
		}
		if(FlxG.save.data.safeFrames != null) {
			safeFrames = FlxG.save.data.safeFrames;
		}
		if(FlxG.save.data.controllerMode != null) {
			controllerMode = FlxG.save.data.controllerMode;
		}
		if(FlxG.save.data.musicVolume != null) {
			musicVolume = FlxG.save.data.musicVolume;
			hasMusicVolume = true;
		}
		if(FlxG.save.data.gameMusicVolume != null) {
			gameMusicVolume = FlxG.save.data.gameMusicVolume;
		}
		if(FlxG.save.data.soundVolume != null) {
			soundVolume = FlxG.save.data.soundVolume;
			hasSoundVolume = true;
		}
		if(FlxG.save.data.sfxVolume != null) {
			sfxVolume = FlxG.save.data.sfxVolume;
			hasSfxVolume = true;
		}
		if(FlxG.save.data.hitsoundVolume != null) {
			hitsoundVolume = FlxG.save.data.hitsoundVolume;
			hasHitsoundVolume = true;
		}
		if(FlxG.save.data.hitsoundEnabled != null) {
			hitsoundEnabled = FlxG.save.data.hitsoundEnabled;
			hasHitsoundEnabled = true;
		}
		if(FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
			{
				gameplaySettings.set(name, value);
			}
		}
		
		// flixel automatically saves your volume!
		// We intentionally ignore FlxG.save.data.volume and instead use ClientPrefs.soundVolume
		// so our defaults (and our settings menu) are the source of truth.
		if (FlxG.save.data.mute != null)
		{
			FlxG.sound.muted = FlxG.save.data.mute;
		}

		applyAudioSettings();
		if (FlxG.save.data.checkForUpdates != null)
		{
			checkForUpdates = FlxG.save.data.checkForUpdates;
		}
		if (FlxG.save.data.comboStacking != null)
			comboStacking = FlxG.save.data.comboStacking;

		if (FlxG.save.data.mouseOnlySelection != null)
			mouseOnlySelection = FlxG.save.data.mouseOnlySelection;

        if (FlxG.save.data.freeplayLayout != null)
            freeplayLayout = FlxG.save.data.freeplayLayout;
		if (FlxG.save.data.layoutByState != null)
			layoutByState = FlxG.save.data.layoutByState;

		var save:FlxSave = new FlxSave();
		save.bind('controls_v2', CoolUtil.getSavePath());
		if(save != null && save.data.customControls != null) {
			var loadedControls:Map<String, Array<FlxKey>> = save.data.customControls;
			for (control => keys in loadedControls) {
				keyBinds.set(control, keys);
			}
		}
		reloadControls();
	}

	public static function applyGraphicsQuality():Void
	{
		var q:String = (graphicsQuality != null) ? graphicsQuality.toLowerCase().trim() : 'fancy';
		switch (q)
		{
			case 'fast':
				lowQuality = true;
				globalAntialiasing = false;
				graphicsQuality = 'Fast';
			default:
				lowQuality = false;
				globalAntialiasing = true;
				graphicsQuality = 'Fancy';
		}
	}

	public static function applyAudioSettings():Void
	{
		if (musicVolume < 0) musicVolume = 0;
		if (musicVolume > 1) musicVolume = 1;
		if (gameMusicVolume < 0) gameMusicVolume = 0;
		if (gameMusicVolume > 1) gameMusicVolume = 1;
		if (soundVolume < 0) soundVolume = 0;
		if (soundVolume > 1) soundVolume = 1;
		if (sfxVolume < 0) sfxVolume = 0;
		if (sfxVolume > 1) sfxVolume = 1;
		if (hitsoundVolume < 0) hitsoundVolume = 0;
		if (hitsoundVolume > 1) hitsoundVolume = 1;

		// Treat soundVolume as master volume.
		try
		{
			FlxG.sound.volume = soundVolume;
			if (FlxG.sound.defaultSoundGroup != null)
			{
				FlxG.sound.defaultSoundGroup.volume = sfxVolume;
			}
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.volume = musicVolume;
			}
		}
		catch (e:Dynamic) {}
	}

	public static function getGameplayMusicVolume():Float
	{
		var v:Float = musicVolume * gameMusicVolume;
		if (v < 0) v = 0;
		if (v > 1) v = 1;
		return v;
	}

	public static function applyFrameRateSettings():Void
	{
		// Keep Flixel and the window in sync.
		if(framerate < 1) framerate = 60;
		if(framerate > 240) framerate = 240;
		if(framerate > FlxG.drawFramerate) {
			FlxG.updateFramerate = framerate;
			FlxG.drawFramerate = framerate;
		} else {
			FlxG.drawFramerate = framerate;
			FlxG.updateFramerate = framerate;
		}

		#if desktop
		try
		{
			if (Application.current != null && Application.current.window != null)
			{
				// Use reflection for compatibility across Lime/OpenFL versions.
				Reflect.setProperty(Application.current.window, 'vsync', vsync);
			}
		}
		catch (e:Dynamic) {}
		#end
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic):Dynamic {
		return /*PlayState.isStoryMode ? defaultValue : */ (gameplaySettings.exists(name) ? gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadControls() {
		PlayerSettings.player1.controls.setKeyboardScheme(KeyboardScheme.Solo);

		TitleState.muteKeys = copyKey(keyBinds.get('volume_mute'));
		TitleState.volumeDownKeys = copyKey(keyBinds.get('volume_down'));
		TitleState.volumeUpKeys = copyKey(keyBinds.get('volume_up'));
		// Let Flixel handle volume hotkeys + sound tray.
		FlxG.sound.muteKeys = TitleState.muteKeys;
		FlxG.sound.volumeDownKeys = TitleState.volumeDownKeys;
		FlxG.sound.volumeUpKeys = TitleState.volumeUpKeys;
	}
	public static function copyKey(arrayToCopy:Array<FlxKey>):Array<FlxKey> {
		var copiedArray:Array<FlxKey> = arrayToCopy.copy();
		var i:Int = 0;
		var len:Int = copiedArray.length;

		while (i < len) {
			if(copiedArray[i] == NONE) {
				copiedArray.remove(NONE);
				--i;
			}
			i++;
			len = copiedArray.length;
		}
		return copiedArray;
	}
}

