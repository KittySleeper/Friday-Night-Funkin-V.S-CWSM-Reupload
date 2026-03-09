package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.util.FlxTimer;
import flixel.addons.transition.FlxTransitionableState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.addons.display.FlxRuntimeShader;
import lime.app.Application;
import openfl.display.BitmapData;
import Achievements;
import editors.MasterEditorMenu;
import flixel.input.keyboard.FlxKey;
import WiggleEffect;
import GlitchEffect;
#if sys
import sys.FileSystem;
#end

using StringTools;

@:access(flixel.FlxSprite) // allows easy access to private fields in FlxSprite (e.g _frame)
class MainMenuState extends MusicBeatState
{
		public static var psychEngineVersion:String = 'Minecraft 1.20.1'; //This is also used for Discord RPC
	public static var joltEngineVersion:String = '0.0.1'; //This is also used for Discord RPC
	public static var curSelected:Int = 0;

	var menuItems:FlxTypedGroup<FlxSprite>;
	private var camGame:FlxCamera;
	private var camAchievement:FlxCamera;
	// Subtle background shader toggle/effect
	private var enableBgWiggle:Bool = true;
	private var bgWiggle:WiggleEffect;
	private var panoramaShader:FlxRuntimeShader;
	private var panoramaTime:Float = 0;
	// Title logo
	private var titleLogo:FlxSprite;
	// Random glitch effect for title logo
	private var titleGlitch:GlitchEffect;
	private var titleGlitchActive:Bool = false;
	// Splash text (Minecraft-style)
	private var splashText:FlxText;
	// Camera movement for BG
	private var animatedBg:FlxSprite;
	private var bgOffsetTimer:Float = 0;
	private var bgTargetX:Float = 0;
	private var bgTargetY:Float = 0;
	private var bgTargetAngle:Float = 0;
	
	var optionShit:Array<String> = [
		'story_mode',
		'freeplay',
		//#if ACHIEVEMENTS_ALLOWED 'awards', #end
		'credits',
		//'donate',
		'options',
		'quit_game'
	];

	var magenta:FlxSprite;
	var camFollow:FlxObject;
	var camFollowPos:FlxObject;
	var debugKeys:Array<FlxKey>;
	private static var quickNoteTestEnabled:Bool = true;
	private static inline var QUICK_NOTE_TEST_FOLDER:String = 'tutorial';
	private static inline var QUICK_NOTE_TEST_CHART:String = 'note-test';
	private static inline var QUICK_NOTE_TEST_DIFFICULTY:Int = 1;

	private var isButtonPressed:Bool = false;
	private var lastHoverId:Int = -1;
	private var menuItemLabels:Array<FlxText> = [];
	private var menuButtonScale:Float = 1.9;
	private var menuLabelYOffset:Float = 1;
	// Use ClientPrefs.mouseOnlySelection (persisted setting) to control input mode

	private inline function optionToButtonText(option:String):String
	{
		switch (option)
		{
			case 'story_mode': return 'Story Mode';
			case 'freeplay': return 'Freeplay';
			case 'credits': return 'Credits';
			case 'options': return 'Options';
			case 'quit_game': return 'Quit Game';
			default:
				var txt:String = option.replace('_', ' ');
				return txt.substr(0, 1).toUpperCase() + txt.substr(1);
		}
	}

	private inline function optionToButtonGraphic(option:String):String
	{
		switch (option)
		{
			case 'story_mode' | 'freeplay' | 'credits': return 'mcButton/button_large';
			case 'options' | 'quit_game': return 'mcButton/button_small';
			default: return 'mcButton/button_large';
		}
	}

	private function setupMenuButtonFrames(spr:FlxSprite, imageKey:String):Void
	{
		var gfx:FlxGraphic = loadMenuButtonGraphic(imageKey);
		if (gfx == null)
		{
			trace('MainMenu button image missing: ' + imageKey);
			spr.makeGraphic(220, 28, FlxColor.fromRGB(90, 90, 90));
			return;
		}

		var widthDiv3:Bool = (gfx.width % 3 == 0);
		var heightDiv3:Bool = (gfx.height % 3 == 0);

		var isHorizontal:Bool = false;
		var isVertical:Bool = false;

		if (widthDiv3 && !heightDiv3)
			isHorizontal = true;
		else if (!widthDiv3 && heightDiv3)
			isVertical = true;
		else if (widthDiv3 && heightDiv3)
		{
			var horizFrameW:Float = gfx.width / 3;
			var vertFrameH:Float = gfx.height / 3;
			var horizWideScore:Float = horizFrameW / gfx.height;
			var vertWideScore:Float = gfx.width / vertFrameH;
			isVertical = (vertWideScore >= horizWideScore);
			isHorizontal = !isVertical;
		}

		if (isHorizontal)
		{
			var frameW:Int = Std.int(gfx.width / 3);
			spr.loadGraphic(gfx, true, frameW, gfx.height);
			spr.animation.add('idle', [0], 0, false);
			spr.animation.add('selected', [1], 0, false);
			spr.animation.add('pressed', [2], 0, false);
			spr.animation.play('idle');
		}
		else if (isVertical)
		{
			var frameH:Int = Std.int(gfx.height / 3);
			spr.loadGraphic(gfx, true, gfx.width, frameH);
			spr.animation.add('idle', [0], 0, false);
			spr.animation.add('selected', [1], 0, false);
			spr.animation.add('pressed', [2], 0, false);
			spr.animation.play('idle');
		}
		else
		{
			spr.loadGraphic(gfx);
		}
	}

	private function loadMenuButtonGraphic(imageKey:String):FlxGraphic
	{
		var gfx:FlxGraphic = Paths.image(imageKey, 'shared');
		if (gfx != null) return gfx;

		gfx = Paths.image(imageKey);
		if (gfx != null) return gfx;

		#if sys
		var candidates:Array<String> = [
			'./assets/shared/images/' + imageKey + '.png',
			'./assets/images/' + imageKey + '.png',
			'./assets/preload/images/' + imageKey + '.png'
		];
		for (diskPath in candidates)
		{
			if (FileSystem.exists(diskPath))
			{
				try
				{
					var bmp:BitmapData = BitmapData.fromFile(diskPath);
					var diskGraphic:FlxGraphic = FlxGraphic.fromBitmapData(bmp, false, diskPath);
					diskGraphic.persist = true;
					return diskGraphic;
				}
				catch (e:Dynamic)
				{
					trace('Failed to load menu button image from disk: ' + diskPath + ' | ' + e);
				}
			}
		}
		#end

		return null;
	}

	private inline function getMenuItemLabel(id:Int):FlxText
	{
		if (id < 0 || id >= menuItemLabels.length) return null;
		return menuItemLabels[id];
	}

	private function updateMenuItemLabel(spr:FlxSprite):Void
	{
		if (spr == null) return;
		var lbl:FlxText = getMenuItemLabel(spr.ID);
		if (lbl == null) return;
		lbl.fieldWidth = Std.int(spr.width);
		lbl.alignment = CENTER;
		lbl.x = Math.round(spr.x);
		lbl.y = Math.round(spr.y + (spr.height - lbl.height) * 0.5 + menuLabelYOffset);
		lbl.alpha = spr.alpha;
		lbl.visible = spr.alive && spr.exists;
	}

	private function setMenuButtonState(spr:FlxSprite, state:String):Void
	{
		if (spr == null) return;
		if (spr.animation != null && spr.animation.getByName('idle') != null)
		{
			var animName:String = switch (state)
			{
				case 'selected': 'selected';
				case 'pressed': 'pressed';
				default: 'idle';
			};
			spr.animation.play(animName, true);
			spr.alpha = 1;
			updateMenuItemLabel(spr);
			return;
		}

		switch (state)
		{
			case 'selected':
				spr.alpha = 1;
			case 'pressed':
				spr.alpha = 1;
			default:
				spr.alpha = 1;
		}
		updateMenuItemLabel(spr);
	}

	private inline function playMenuButtonSound(key:String, volume:Float = 1):Void
	{
		Paths.menuSfx(key, volume);
	}

	private function layoutMenuButtonsLikeMinecraft():Void
	{
		var storyIndex:Int = optionShit.indexOf('story_mode');
		var freeplayIndex:Int = optionShit.indexOf('freeplay');
		var creditsIndex:Int = optionShit.indexOf('credits');
		var optionsIndex:Int = optionShit.indexOf('options');
		var quitIndex:Int = optionShit.indexOf('quit_game');

		var storyBtn:FlxSprite = (storyIndex >= 0 && storyIndex < menuItems.length) ? menuItems.members[storyIndex] : null;
		var freeplayBtn:FlxSprite = (freeplayIndex >= 0 && freeplayIndex < menuItems.length) ? menuItems.members[freeplayIndex] : null;
		var creditsBtn:FlxSprite = (creditsIndex >= 0 && creditsIndex < menuItems.length) ? menuItems.members[creditsIndex] : null;
		var optionsBtn:FlxSprite = (optionsIndex >= 0 && optionsIndex < menuItems.length) ? menuItems.members[optionsIndex] : null;
		var quitBtn:FlxSprite = (quitIndex >= 0 && quitIndex < menuItems.length) ? menuItems.members[quitIndex] : null;

		if (storyBtn != null)
		{
			storyBtn.screenCenter(X);
			storyBtn.y = 330;
			storyBtn.x = Math.round(storyBtn.x);
			storyBtn.y = Math.round(storyBtn.y);
		}

		if (freeplayBtn != null && storyBtn != null)
		{
			freeplayBtn.x = storyBtn.x;
			freeplayBtn.y = storyBtn.y + storyBtn.height + 12;
			freeplayBtn.x = Math.round(freeplayBtn.x);
			freeplayBtn.y = Math.round(freeplayBtn.y);
		}

		if (creditsBtn != null && freeplayBtn != null)
		{
			creditsBtn.x = freeplayBtn.x;
			creditsBtn.y = freeplayBtn.y + freeplayBtn.height + 12;
			creditsBtn.x = Math.round(creditsBtn.x);
			creditsBtn.y = Math.round(creditsBtn.y);
		}

		if (optionsBtn != null && quitBtn != null && creditsBtn != null)
		{
			var bottomY:Float = creditsBtn.y + creditsBtn.height + 30;
			optionsBtn.y = bottomY;
			quitBtn.y = bottomY;

			var gap:Float = 14;
			var totalWidth:Float = optionsBtn.width + gap + quitBtn.width;
			var startX:Float = (FlxG.width - totalWidth) * 0.5;
			optionsBtn.x = startX;
			quitBtn.x = optionsBtn.x + optionsBtn.width + gap;
			optionsBtn.x = Math.round(optionsBtn.x);
			optionsBtn.y = Math.round(optionsBtn.y);
			quitBtn.x = Math.round(quitBtn.x);
			quitBtn.y = Math.round(quitBtn.y);
		}

		menuItems.forEach(function(spr:FlxSprite)
		{
			if (spr != null) updateMenuItemLabel(spr);
		});
	}

	function applyPanoramaSkyboxShader():Void
	{
		var frag:String =
			"#pragma header\n"
			+ "uniform float uTime;\n"
			+ "uniform float uScrollSpeed;\n"
			+ "uniform float uAspect;\n"
			+ "mat3 getCamera(vec3 z) {\n"
			+ "\tvec3 up = vec3(0.0, 1.0, 0.0);\n"
			+ "\tvec3 x = normalize(cross(up, z));\n"
			+ "\treturn mat3(x, cross(z, x), z);\n"
			+ "}\n"
			+ "vec2 atlasUVFromDir(vec3 dir) {\n"
			+ "\tvec3 ad = abs(dir);\n"
			+ "\tvec2 uv;\n"
			+ "\tvec2 tile;\n"
			+ "\tif (ad.z >= ad.x && ad.z >= ad.y) {\n"
			+ "\t\tif (dir.z > 0.0) {\n"
			+ "\t\t\tuv = vec2(dir.x, -dir.y) / ad.z;\n"
			+ "\t\t\ttile = vec2(0.0, 1.0);\n"
			+ "\t\t} else {\n"
			+ "\t\t\tuv = vec2(-dir.x, -dir.y) / ad.z;\n"
			+ "\t\t\ttile = vec2(0.0, 0.0);\n"
			+ "\t\t}\n"
			+ "\t} else if (ad.x >= ad.y) {\n"
			+ "\t\tif (dir.x > 0.0) {\n"
			+ "\t\t\tuv = vec2(-dir.z, -dir.y) / ad.x;\n"
			+ "\t\t\ttile = vec2(2.0, 0.0);\n"
			+ "\t\t} else {\n"
			+ "\t\t\tuv = vec2(dir.z, -dir.y) / ad.x;\n"
			+ "\t\t\ttile = vec2(1.0, 0.0);\n"
			+ "\t\t}\n"
			+ "\t} else {\n"
			+ "\t\tif (dir.y > 0.0) {\n"
			+ "\t\t\tuv = vec2(dir.x, dir.z) / ad.y;\n"
			+ "\t\t\ttile = vec2(1.0, 1.0);\n"
			+ "\t\t} else {\n"
			+ "\t\t\tuv = vec2(dir.x, -dir.z) / ad.y;\n"
			+ "\t\t\ttile = vec2(2.0, 1.0);\n"
			+ "\t\t}\n"
			+ "\t}\n"
			+ "\tuv = uv * 0.5 + 0.5;\n"
			+ "\tuv = clamp(uv, vec2(0.001), vec2(0.999));\n"
			+ "\treturn (tile + uv) / vec2(3.0, 2.0);\n"
			+ "}\n"
			+ "void main() {\n"
			+ "\tvec2 uv = openfl_TextureCoordv * 2.0 - 1.0;\n"
			+ "\tuv.y = -uv.y;\n"
			+ "\tuv.x *= uAspect;\n"
			+ "\tfloat yaw = uTime * uScrollSpeed;\n"
			+ "\tvec3 ro = vec3(sin(yaw), 0.0, cos(yaw));\n"
			+ "\tvec3 rd = getCamera(normalize(ro)) * normalize(vec3(uv, -1.0));\n"
			+ "\tvec2 atlasUV = atlasUVFromDir(normalize(rd));\n"
			+ "\tgl_FragColor = flixel_texture2D(bitmap, atlasUV);\n"
			+ "}\n";

		panoramaShader = new FlxRuntimeShader(frag, null);
		if (panoramaShader != null)
		{
			if (panoramaShader.data.uTime != null) panoramaShader.data.uTime.value = [0.0];
			if (panoramaShader.data.uScrollSpeed != null) panoramaShader.data.uScrollSpeed.value = [-0.03];
			if (panoramaShader.data.uAspect != null) panoramaShader.data.uAspect.value = [FlxG.width / FlxG.height];
			animatedBg.shader = panoramaShader;
		}
	}

	override function create()
	{
		if (TitleState.startingThemeSound != null)
		{
			TitleState.startingThemeSound.stop();
			TitleState.startingThemeSound = null;
		}
		#if MODS_ALLOWED
		Paths.pushGlobalMods();
		#end
		WeekData.loadTheFirstEnabledMod();

		#if desktop
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end
		debugKeys = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
		// Hard-disable 7 for debug_1.
		if (debugKeys != null) debugKeys.remove(SEVEN);

		camGame = new FlxCamera();
		camAchievement = new FlxCamera();
		camAchievement.bgColor.alpha = 0;

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camAchievement, false);
		FlxG.cameras.setDefaultDrawTarget(camGame, true);

		transIn = FlxTransitionableState.defaultTransIn;
		transOut = FlxTransitionableState.defaultTransOut;

		persistentUpdate = persistentDraw = true;

		// Main menu panorama: one long image duplicated and scrolling left.
		var yScroll:Float = Math.max(0 - (0.05 * (optionShit.length - 4)), 0);
		animatedBg = new FlxSprite();
		animatedBg.loadGraphic(Paths.image('panorama/panorama_witherstorm'));
		animatedBg.scrollFactor.set(0, yScroll);
		animatedBg.antialiasing = ClientPrefs.globalAntialiasing;
		animatedBg.setGraphicSize(FlxG.width, FlxG.height);
		animatedBg.updateHitbox();
		animatedBg.screenCenter();
		add(animatedBg);
		applyPanoramaSkyboxShader();

		// Optional subtle wiggle effect to bring static BG to life
		if (panoramaShader == null && enableBgWiggle)
		{
			bgWiggle = new WiggleEffect();
			bgWiggle.effectType = WiggleEffectType.DREAMY;
			bgWiggle.waveSpeed = 0.5; // slow
			bgWiggle.waveFrequency = 2.0; // gentle
			bgWiggle.waveAmplitude = 0.01; // subtle
			animatedBg.shader = bgWiggle.shader;
		}

		camFollow = new FlxObject(0, 0, 1, 1);
		camFollowPos = new FlxObject(0, 0, 1, 1);
		add(camFollow);
		add(camFollowPos);
		//Joltia Engine: Alt background
		magenta = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
		//
		magenta.scrollFactor.set(0, yScroll);
		magenta.setGraphicSize(Std.int(magenta.width * 1.175));
		magenta.updateHitbox();
		magenta.screenCenter();
		magenta.visible = false;
		magenta.antialiasing = ClientPrefs.globalAntialiasing;
		magenta.color = 0xFFfd719b;
		add(magenta);
		magenta.scrollFactor.set();

		// Minecraft-style title at the top
		titleLogo = new FlxSprite(0, 70);
		titleLogo.loadGraphic(Paths.image('mainmenu/menu_elements/MenuTitle'));
		titleLogo.scale.set(0.9, 0.9);
		titleLogo.updateHitbox();
		titleLogo.screenCenter(X);
		titleLogo.antialiasing = ClientPrefs.globalAntialiasing;
		titleLogo.scrollFactor.set();
		add(titleLogo);

		// Prepare glitch effect (disabled by default). We'll trigger it randomly.
		titleGlitch = new GlitchEffect();
		titleGlitch.intensity = 0.9; // subtle-ish
		titleGlitch.timeScale = 2.0; // animation speed during glitch
		titleGlitch.tintStrength = 0.0; // default no tint until triggered
		titleGlitch.setTintColor(1.0, 1.0, 1.0);
		scheduleNextTitleGlitch();

		// Add splash text (Minecraft-style)
		var splashLines:Array<String> = [];
		#if sys
		try {
			var splashContent:String = sys.io.File.getContent(Paths.txt('splashes'));
			splashLines = splashContent.split('\n');
			// Clean up lines
			for (i in 0...splashLines.length) {
				splashLines[i] = StringTools.trim(splashLines[i]);
			}
			splashLines = splashLines.filter(function(line:String) return line.length > 0);
		} catch (e:Dynamic) {
			trace('Failed to load splashes.txt: ' + e);
			splashLines = ['Vs CWSM!', 'Also try Terraria!', 'Funkin\' Friday!'];
		}
		#else
		splashLines = ['Vs CWSM!', 'Also try Terraria!', 'Funkin\' Friday!'];
		#end

		if (splashLines.length > 0) {
			var randomSplash:String = FlxG.random.getObject(splashLines);
			splashText = new FlxText(0, 0, 0, randomSplash, 24);
			splashText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.YELLOW, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			splashText.borderSize = 2;
			splashText.angle = -20; // Minecraft-style tilt
			splashText.antialiasing = false;
			splashText.scrollFactor.set();
			
			// Position next to logo (top right, moved down a bit)
			splashText.x = titleLogo.x + titleLogo.width - 100;
			splashText.y = titleLogo.y + 65; // Moved down from 20 to 65
			
			add(splashText);
		}

		menuItems = new FlxTypedGroup<FlxSprite>();
		add(menuItems);

		menuItemLabels = [];

		for (i in 0...optionShit.length)
		{
			FlxG.mouse.visible = true;
			var yPos:Float = 240 + (i * 72);
			
			var menuItem:FlxSprite = new FlxSprite(0, yPos);
			setupMenuButtonFrames(menuItem, optionToButtonGraphic(optionShit[i]));
			menuItem.scale.set(menuButtonScale, menuButtonScale);
			
			menuItem.ID = i;
			menuItem.screenCenter(X);
			menuItem.x = Math.round(menuItem.x);
			
			menuItems.add(menuItem);
			menuItem.scrollFactor.set(0, yScroll);
			menuItem.antialiasing = false;
			menuItem.updateHitbox();

			var label:FlxText = new FlxText(0, 0, Std.int(menuItem.width), optionToButtonText(optionShit[i]), 20);
			label.setFormat(Paths.font("Minecraftia.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.SHADOW, FlxColor.BLACK);
			label.borderSize = 1;
			label.antialiasing = true;
			label.scrollFactor.set(0, yScroll);
			label.wordWrap = false;
			if (label.textField != null)
			{
				label.textField.wordWrap = false;
				label.textField.multiline = false;
			}
			label.pixelPerfectPosition = true;
			label.pixelPerfectRender = true;
			menuItemLabels.push(label);
			add(label);
			setMenuButtonState(menuItem, 'idle');
		}

		layoutMenuButtonsLikeMinecraft();

			// Ensure mouse is visible in main menu
			FlxG.mouse.visible = true;

		FlxG.camera.follow(camFollowPos, null, 1);

		var versionShit:FlxText = new FlxText(12, FlxG.height - 64, 0, "Vs CWSM " + joltEngineVersion, 12);
		versionShit.scrollFactor.set();
		versionShit.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		versionShit.antialiasing = true;
		add(versionShit);
		var versionShit:FlxText = new FlxText(12, FlxG.height - 44, 0, psychEngineVersion, 12);
		versionShit.scrollFactor.set();
		versionShit.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		versionShit.antialiasing = true;
		add(versionShit);
		var versionShit:FlxText = new FlxText(12, FlxG.height - 24, 0, "Friday Night Funkin' v" + Application.current.meta.get('version'), 12);
		versionShit.scrollFactor.set();
		versionShit.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		versionShit.antialiasing = true;
		add(versionShit);

		changeItem();

		#if ACHIEVEMENTS_ALLOWED
		Achievements.loadAchievements();
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18) {
			var achieveID:Int = Achievements.getAchievementIndex('friday_night_play');
			if(!Achievements.isAchievementUnlocked(Achievements.achievementsStuff[achieveID][2])) { //It's a friday night. WEEEEEEEEEEEEEEEEEE
				Achievements.achievementsMap.set(Achievements.achievementsStuff[achieveID][2], true);
				giveAchievement();
				ClientPrefs.saveSettings();
			}
		}
		#end

		super.create();
	}

	#if ACHIEVEMENTS_ALLOWED
	// Unlocks "Freaky on a Friday Night" achievement
	function giveAchievement() {
		add(new AchievementObject('friday_night_play', camAchievement));
		playMenuButtonSound('scrollMenu', 0.7);
		trace('Giving achievement "friday_night_play"');
	}
	#end

	var selectedSomethin:Bool = false;

	override function update(elapsed:Float)
	{
		if (panoramaShader != null && panoramaShader.data.uTime != null)
		{
			panoramaTime += elapsed;
			panoramaShader.data.uTime.value = [panoramaTime];
		}

		// Tick background shader effect (fallback wiggle if skybox shader is unavailable)
		if (panoramaShader == null && enableBgWiggle && bgWiggle != null)
			bgWiggle.update(elapsed);

			// If glitch is active, tick its time
			if (titleGlitchActive && titleGlitch != null)
				titleGlitch.update(elapsed);

		// Pulse splash text (Minecraft-style)
		if (splashText != null) {
			var pulseScale:Float = 1.0 + Math.sin(Conductor.songPosition / 300) * 0.07; // Gentle pulse
			splashText.scale.set(pulseScale, pulseScale);
		}

		var targetMusicVol:Float = ClientPrefs.musicVolume;
		if (targetMusicVol < 0) targetMusicVol = 0;
		if (targetMusicVol > 1) targetMusicVol = 1;
		if (FlxG.sound.music != null && FlxG.sound.music.fadeTween == null)
		{
			var curMusicVol:Float = FlxG.sound.music.volume;
			if (curMusicVol < targetMusicVol)
				FlxG.sound.music.volume = Math.min(targetMusicVol, curMusicVol + 0.5 * elapsed);
			else if (curMusicVol > targetMusicVol)
				FlxG.sound.music.volume = Math.max(targetMusicVol, curMusicVol - 0.5 * elapsed);

			if (FreeplayState.vocals != null && FreeplayState.vocals.fadeTween == null)
			{
				var curVocVol:Float = FreeplayState.vocals.volume;
				if (curVocVol < targetMusicVol)
					FreeplayState.vocals.volume = Math.min(targetMusicVol, curVocVol + 0.5 * elapsed);
				else if (curVocVol > targetMusicVol)
					FreeplayState.vocals.volume = Math.max(targetMusicVol, curVocVol - 0.5 * elapsed);
			}
		}

		Conductor.songPosition = FlxG.sound.music.time;


		var lerpVal:Float = CoolUtil.boundTo(elapsed * 7.5, 0, 1);
		camFollowPos.setPosition(FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal), FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal));
		FlxG.camera.zoom = FlxMath.lerp(1, FlxG.camera.zoom, CoolUtil.boundTo(1 - (elapsed * 3.125), 0, 1));
		menuItems.forEach(function(spr:FlxSprite) {
			if (spr != null) updateMenuItemLabel(spr);
		});

		if (!selectedSomethin)
		{
			// Mouse hover handling: compute hovered item and apply visuals.
			if (!isButtonPressed) {
				var hoveredId:Int = -1;
				menuItems.forEach(function(spr:FlxSprite) {
					if (spr != null && spr.alive && spr.exists) {
						if (FlxG.mouse.overlaps(spr)) {
							hoveredId = spr.ID;
						}
					}
				});

				if (ClientPrefs.mouseOnlySelection) {
					// In mouse-only mode, hovering selects the item and moves the camera
					if (hoveredId != -1 && curSelected != hoveredId) {
						curSelected = hoveredId;
						playMenuButtonSound('hoverMenu', 1);
						menuItems.forEach(function(s2:FlxSprite) { if (s2 != null) setMenuButtonState(s2, s2.ID == curSelected ? 'selected' : 'idle'); });
						// update camera follow to the selected item
						var sel:FlxSprite = null;
						menuItems.forEach(function(s3:FlxSprite) { if (s3.ID == curSelected) sel = s3; });
						if (sel != null) camFollow.setPosition(sel.getGraphicMidpoint().x, sel.getGraphicMidpoint().y);
					}
					else if (hoveredId == -1) {
						// Not touching any button: revert all to idle for visual clarity in mouse-only mode
						menuItems.forEach(function(sIdl:FlxSprite) {
							if (sIdl != null) {
								setMenuButtonState(sIdl, 'idle');
							}
						});
					}
					// clear any transient hover visuals
					if (lastHoverId != -1 && lastHoverId != curSelected) {
						menuItems.forEach(function(s4:FlxSprite) {
							if (s4.ID == lastHoverId) {
								setMenuButtonState(s4, s4.ID == curSelected ? 'selected' : 'idle');
							}
						});
						lastHoverId = -1;
					}
				} else {
					// Non mouse-only: keyboard controls selection, no hover visuals to avoid re-selection or scaling
					// Just clear any leftover hover state
					if (lastHoverId != -1) {
						menuItems.forEach(function(s5:FlxSprite) {
							if (s5.ID == lastHoverId) {
								setMenuButtonState(s5, 'idle');
							}
						});
						lastHoverId = -1;
					}
				}
			}

			// If mouse-only selection is enabled, disable keyboard/gamepad navigation
			if (!ClientPrefs.mouseOnlySelection) {
			if (FlxG.mouse.wheel >= 1)
				{
					playMenuButtonSound('scrollMenu', 1);
					changeItem(-1);
				}

				if (FlxG.mouse.wheel <= -1)
					{
						playMenuButtonSound('scrollMenu', 1);
						changeItem(1);
					}

			if (controls.UI_UP_P)
			{
				playMenuButtonSound('scrollMenu', 1);
				changeItem(-1);
			}

			if (controls.UI_DOWN_P)
			{
				playMenuButtonSound('scrollMenu', 1);
				changeItem(1);
			}
			if(FlxG.mouse.pressedRight)
				{
					selectedSomethin = true;
					playMenuButtonSound('cancelMenu', 1);
						MusicBeatState.switchState(new TitleState());
				}
			}

			// Always allow ESC/BACK to return to the title screen (even in mouse-only mode)
			if (controls.BACK || FlxG.keys.justPressed.ESCAPE)
			{
				selectedSomethin = true;
				playMenuButtonSound('cancelMenu', 1);
				MusicBeatState.switchState(new TitleState());
			}

			#if desktop
			if (FlxG.keys.justPressed.F8)
			{
				quickNoteTestEnabled = !quickNoteTestEnabled;
				playMenuButtonSound(quickNoteTestEnabled ? 'scrollMenu' : 'cancelMenu', 1);
				trace('Quick Note Test: ' + (quickNoteTestEnabled ? 'ENABLED' : 'DISABLED'));
			}

			if (quickNoteTestEnabled && FlxG.keys.justPressed.F7)
			{
				startQuickNoteTest();
				return;
			}
			#end

			if (FlxG.mouse.justPressed)
				{
					// If not in mouse-only mode, allow clicking a hovered item without changing selection on mere hover
					if (!ClientPrefs.mouseOnlySelection)
					{
						var hoveredId:Int = -1;
						menuItems.forEach(function(spr:FlxSprite) {
							if (spr != null && spr.alive && spr.exists) {
								if (FlxG.mouse.overlaps(spr)) {
									hoveredId = spr.ID;
								}
							}
						});
						if (hoveredId != -1) curSelected = hoveredId;
					}
					if (optionShit[curSelected] == 'donate')
						{
							CoolUtil.browserLoad('https://ninja-muffin24.itch.io/funkin');
						}
						else
						{
							if (!isButtonPressed) {
								selectedSomethin = true;
								isButtonPressed = true;
								playMenuButtonSound('confirmMenu', 1);
			
								menuItems.forEach(function(spr:FlxSprite)
								{
									if (curSelected != spr.ID)
									{
										FlxTween.tween(spr, {alpha: 0}, 0.4, {
											ease: FlxEase.quadOut,
											onComplete: function(twn:FlxTween)
											{
												spr.kill();
											}
										});
									}
									else
									{
										// Play pressed animation briefly, then revert to selected
										var pressedSpr:FlxSprite = spr;
										setMenuButtonState(pressedSpr, 'pressed');
										// quick revert to selected (gives a short press flash)
										new FlxTimer().start(0.08, function(_tmr:FlxTimer) {
											if (pressedSpr.alive) {
												setMenuButtonState(pressedSpr, 'idle');
											}
										});
											// After a short delay, execute the menu choice
											new FlxTimer().start(0.15, function(tmr:FlxTimer) {
											var daChoice:String = optionShit[curSelected];
		
										switch (daChoice)
										{
											case 'story_mode':
												LanguageSupport.refreshLangs(); //Joltia Engine: Language support
												MusicBeatState.switchState(MusicBeatState.STORYMODE_STATE); //Joltia Engine: Scripted states
											case 'freeplay':
												LanguageSupport.refreshLangs(); //Joltia Engine: Language support
												MusicBeatState.switchState(MusicBeatState.FREEPLAY_STATE); //Joltia Engine: Scripted states
											#if MODS_ALLOWED
											case 'mods':
												   // ModsMenuState removed
											#end
											case 'awards':
												MusicBeatState.switchState(MusicBeatState.AWARDS_STATE); //Joltia Engine: Scripted states
											case 'credits':
												MusicBeatState.switchState(MusicBeatState.CREDITS_STATE); //Joltia Engine: Scripted states
											case 'options':
												LanguageSupport.refreshLangs(); //Joltia Engine: Language support
												MusicBeatState.switchState(new options.OptionsState());
											case 'quit_game':
												#if desktop
												// Fade to black and fade out music before closing
												FlxG.sound.music.fadeOut(0.8, 0);
												FlxG.camera.fade(FlxColor.BLACK, 0.5, false, function() {
													// Hold on black screen for 1 second before closing
													new FlxTimer().start(1.0, function(tmr:FlxTimer) {
														Application.current.window.close();
													});
												});
												#end
										}
									});
										}
									});
								}
								}
							}

			if (!ClientPrefs.mouseOnlySelection && controls.ACCEPT)
			{
				if (optionShit[curSelected] == 'donate')
				{
					CoolUtil.browserLoad('https://ninja-muffin24.itch.io/funkin');
				}
				else
				{
					selectedSomethin = true;
					playMenuButtonSound('confirmMenu', 1);

					menuItems.forEach(function(spr:FlxSprite)
					{
						if (curSelected != spr.ID)
						{
							FlxTween.tween(spr, {alpha: 0}, 0.4, {
								ease: FlxEase.quadOut,
								onComplete: function(twn:FlxTween)
								{
									spr.kill();
								}
							});
						}
						else
						{
								// Play pressed animation briefly, then revert to selected
								var pressedSpr2:FlxSprite = spr;
								setMenuButtonState(pressedSpr2, 'pressed');
								new FlxTimer().start(0.08, function(_tmr:FlxTimer) {
									if (pressedSpr2.alive) {
										setMenuButtonState(pressedSpr2, 'idle');
									}
								});
								// After a short delay, handle the menu choice
								new FlxTimer().start(0.15, function(tmr:FlxTimer) {
									var daChoice:String = optionShit[curSelected];
									switch (daChoice) {
									case 'story_mode':
										LanguageSupport.refreshLangs(); //Joltia Engine: Language support
										MusicBeatState.switchState(MusicBeatState.STORYMODE_STATE); //Joltia Engine: Scripted states
									case 'freeplay':
										LanguageSupport.refreshLangs(); //Joltia Engine: Language support
										MusicBeatState.switchState(MusicBeatState.FREEPLAY_STATE); //Joltia Engine: Scripted states
									#if MODS_ALLOWED
									case 'mods':
										   // ModsMenuState removed
									#end
									case 'awards':
										MusicBeatState.switchState(MusicBeatState.AWARDS_STATE); //Joltia Engine: Scripted states
									case 'credits':
										MusicBeatState.switchState(MusicBeatState.CREDITS_STATE); //Joltia Engine: Scripted states
									case 'quit_game':
										#if desktop
										// Fade to black and fade out music before closing
										FlxG.sound.music.fadeOut(0.8, 0);
										FlxG.camera.fade(FlxColor.BLACK, 0.5, false, function() {
											// Hold on black screen for 1 second before closing
											new FlxTimer().start(1.0, function(tmr:FlxTimer) {
												Application.current.window.close();
											});
										});
										#end
									case 'options':
										LanguageSupport.refreshLangs(); //Joltia Engine: Language support
										MusicBeatState.switchState(new options.OptionsState());
								}
							});
						}
					});
				}
			}
			#if desktop
			else if (FlxG.keys.anyJustPressed(debugKeys))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		super.update(elapsed);

		menuItems.forEach(function(spr:FlxSprite)
		{
			//spr.screenCenter(X);
			//spr.x = spr.ID + -20;
		});
	}

	private function startQuickNoteTest():Void
	{
		selectedSomethin = true;
		playMenuButtonSound('confirmMenu', 1);

		PlayState.curFolder = QUICK_NOTE_TEST_FOLDER;
		PlayState.SONG = Song.loadFromJson(QUICK_NOTE_TEST_CHART, QUICK_NOTE_TEST_FOLDER);
		if (PlayState.SONG == null)
		{
			selectedSomethin = false;
			playMenuButtonSound('cancelMenu', 1);
			trace('Quick Note Test chart missing/invalid: ' + QUICK_NOTE_TEST_FOLDER + '/' + QUICK_NOTE_TEST_CHART + ' | ' + Song.lastLoadError);
			return;
		}

		PlayState.isStoryMode = false;
		PlayState.storyDifficulty = QUICK_NOTE_TEST_DIFFICULTY;
		LoadingState.loadAndSwitchState(new PlayState());
	}

	// Randomly schedule next glitch event with a delay range
	private function scheduleNextTitleGlitch():Void
	{
		var delay:Float = FlxG.random.float(3.0, 8.0); // every 3-8 seconds
		new FlxTimer().start(delay, function(_):Void {
			triggerTitleGlitch();
		});
	}

	// Activate glitch briefly, then disable and reschedule
	private function triggerTitleGlitch():Void
	{
		if (titleLogo == null) { scheduleNextTitleGlitch(); return; }
		// Random chance to skip to avoid predictable cadence
		if (!FlxG.random.bool(80)) { scheduleNextTitleGlitch(); return; }

		// Enable glitch
		titleGlitchActive = true;
		// Mix features from both styles
		// Randomize whether to use segmented glitches
		titleGlitch.useSegments = FlxG.random.bool(60);
		// Randomize static chance (sometimes none)
		titleGlitch.staticChance = FlxG.random.float(0.0, 0.12);
		// Pick a random tint for this glitch event (sometimes none)
		var applyTint:Bool = FlxG.random.bool(70);
		if (applyTint) {
			// Random vivid color
			var r:Float = FlxG.random.float(0.6, 1.2);
			var g:Float = FlxG.random.float(0.6, 1.2);
			var b:Float = FlxG.random.float(0.6, 1.2);
			// Normalize to [0,1]
			r = Math.max(0, Math.min(1, r));
			g = Math.max(0, Math.min(1, g));
			b = Math.max(0, Math.min(1, b));
			titleGlitch.setTintColor(r, g, b);
			titleGlitch.tintStrength = FlxG.random.float(0.15, 0.35);
		} else {
			titleGlitch.setTintColor(1.0, 1.0, 1.0);
			titleGlitch.tintStrength = 0.0;
		}
		titleLogo.shader = titleGlitch.shader;

		// Optional tiny position jitter
		var originalX:Float = titleLogo.x;
		var originalY:Float = titleLogo.y;
		titleLogo.x = originalX + FlxG.random.float(-1.5, 1.5);
		titleLogo.y = originalY + FlxG.random.float(-1.0, 1.0);

		// Keep it short
		var duration:Float = FlxG.random.float(0.12, 0.28);
		new FlxTimer().start(duration, function(_):Void {
			// Disable glitch and restore
			titleLogo.shader = null;
			titleGlitchActive = false;
			titleLogo.x = originalX;
			titleLogo.y = originalY;
			// Schedule next one
			scheduleNextTitleGlitch();
		});
	}

	function changeItem(huh:Int = 0)
	{
		curSelected += huh;

		if (curSelected >= menuItems.length)
			curSelected = 0;
		if (curSelected < 0)
			curSelected = menuItems.length - 1;

		menuItems.forEach(function(spr:FlxSprite)
		{
			if (!isButtonPressed) {
				setMenuButtonState(spr, 'idle');

				if (spr.ID == curSelected)
				{
					setMenuButtonState(spr, 'selected');
					var add:Float = 0;
					if(menuItems.length > 4) {
						add = menuItems.length * 8;
					}
					camFollow.setPosition(spr.getGraphicMidpoint().x, spr.getGraphicMidpoint().y - add);
					updateMenuItemLabel(spr);
				}
			}
		});
	}

	override function destroy() {
		// Hide mouse when leaving the main menu so it only shows here
		FlxG.mouse.visible = false;
		super.destroy();
	}
}


