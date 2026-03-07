package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.FlxSubState;
import flixel.addons.transition.FlxTransitionableState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.util.FlxGradient;
import lime.net.curl.CURLCode;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.geom.Point;
import WeekData;

using StringTools;

class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();

	var scoreText:FlxText;

	private static var lastDifficultyName:String = '';
	var curDifficulty:Int = 1;

	var txtWeekTitle:FlxText;
	var bgSprite:FlxSprite;
	var difficultyBadge:FlxSprite; // image overlay on preview depending on difficulty
	var bgCreditsText:FlxText; // credits for the selected week background (from txt file)
	var dirtBG:FlxSprite; // minecraft-style tiled background (parallax)
	var previewW:Int;
	var previewH:Int;
	var bgOutline:FlxSprite; // vignette overlay over background
	var uiCamera:FlxCamera;   // overlay camera to force UI above week items (but not transitions)
	// Top bars
	var titleBoxBGSolid:FlxSprite; // solid black bar
	var titleBoxBG:FlxSprite;      // semi-transparent bar
	// Week list scrolling (MC world selector style)
	var weekStartY:Float;        // top of viewport for the week list
	var weekSpacing:Float = 90;  // distance between items
	var weekViewHeight:Float;    // visible height for the list
	var weekScroll:Float = 0;    // current scroll offset
	var maxWeekScroll:Float = 0; // clamp scroll
	// Base scale for week selector items (left column)
	var weekItemBaseScale:Float = 0.5;

	private static var curWeek:Int = 0;

	var txtTracklist:FlxText;
	var grpWeekText:FlxTypedGroup<MenuItem>;
	var grpWeekCharacters:FlxTypedGroup<MenuCharacter>;
	var grpLocks:FlxTypedGroup<FlxSprite>;

	var difficultySelectors:FlxGroup;
	var sprDifficulty:FlxSprite; // legacy graphic (no longer used)
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;
	var difficultyText:FlxText; // textual presentation of difficulty
	var diffTabs:Array<FlxText> = [];
	var diffAnchorX:Float = 0; // center x for difficulty presentation
	var difficultyStatic:FlxSprite; // static burst effect when changing difficulty
	var titleStatic:FlxSprite; // static burst effect for title when changing difficulty

	// Right-side panel header (we'll use this for the tracklist title)
	var txtCreditsTitle:FlxText;

	var loadedWeeks:Array<WeekData> = [];

	// UI scrolling (scroll page contents while keeping background fixed)
	var uiScroll:Float = 0;      // current vertical scroll of the UI
	var uiMaxScroll:Float = 0;   // max vertical scroll based on content height

	// Selection-driven camera scroll
	var selectionScrollY:Float = 0; // computed from curWeek to simulate going down the screen

	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();
		this.prevModDir = Paths.currentModDirectory; //Joltia Engine: Scripted states

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
	if(curWeek >= WeekData.weeksList.length) curWeek = 0;
		persistentUpdate = persistentDraw = true;

		// Optional: Minecraft-style dirt background (tiles a small texture to fill the screen)
		// Place your tile at: assets/preload/images/mainmenu/menu_elements/minecraft_dirt.png
		var dirtKeyCandidates = [
			'mainmenu/menu_elements/minecraft_dirt',
			'mainmenu/menu_elements/menu_dirt',
			'mainmenu/menu_elements/dirt'
		];
		var dirtGraphic:FlxGraphic = null;
		for (k in dirtKeyCandidates) {
			trace('Trying to load dirt bg: ' + k);
			var g = Paths.image(k);
			if (g != null) { 
				trace('Found dirt bg: ' + k);
				dirtGraphic = g; 
				break; 
			}
		}
		if (dirtGraphic != null && dirtGraphic.bitmap != null) {
			trace('Tiling dirt background...');
			var tileBD:BitmapData = dirtGraphic.bitmap;
			// Scale down the tile size (half size for smaller tiling)
			var tw = Std.int(tileBD.width * 0.5);
			var th = Std.int(tileBD.height * 0.5);
			// Make output larger than the screen to allow small parallax without exposing edges
			var marginX = 100;
			var marginY = 300;
			var outBD = new BitmapData(Std.int(FlxG.width + marginX * 2), Std.int(FlxG.height + marginY * 2), false, 0xFF000000);
			var p = new Point();
			var scaledTile = new BitmapData(tw, th, true, 0x00000000);
			var scaleMatrix = new openfl.geom.Matrix();
			scaleMatrix.scale(0.5, 0.5);
			scaledTile.draw(tileBD, scaleMatrix, null, null, null, false);
			var y = 0;
			while (y < outBD.height) {
				var x = 0;
				while (x < outBD.width) {
					p.x = x; p.y = y;
					outBD.copyPixels(scaledTile, scaledTile.rect, p, null, null, false);
					x += tw;
				}
				y += th;
			}
			// Create oversized background and center it so we have margins on all sides
			dirtBG = new FlxSprite(-marginX, -marginY);
			dirtBG.loadGraphic(FlxGraphic.fromBitmapData(outBD));
			dirtBG.antialiasing = false; // keep it crispy like Minecraft
			dirtBG.color = 0x808080; // Darken by 50% (gray overlay)
			// Parallax: move slower than the rest of the screen
			dirtBG.scrollFactor.set(0.2, 0.2);
			add(dirtBG);
		trace('Dirt background added to scene');
	} else {
		trace('No dirt background found - make sure minecraft_dirt.png is in assets/preload/images/mainmenu/menu_elements/');
	}

	// Try to load optional vignette overlay (BG_outline) regardless of dirt background presence
	var outlineKeys = [
		'mainmenu/menu_elements/BG_outline',
		'BG_outline'
	];
	var outlineGraphic:FlxGraphic = null;
	for (k in outlineKeys)
	{
		var g2 = Paths.image(k);
		if (g2 != null) { outlineGraphic = g2; break; }
	}
	if (outlineGraphic != null)
	{
		// If dirtBG exists, align and size to it (including margins). Otherwise, cover the screen.
		var startX:Float = (dirtBG != null) ? dirtBG.x : 0;
		var startY:Float = (dirtBG != null) ? dirtBG.y : 0;
		var targetW:Int = (dirtBG != null) ? Std.int(dirtBG.width) : FlxG.width;
		var targetH:Int = (dirtBG != null) ? Std.int(dirtBG.height) : FlxG.height;

		bgOutline = new FlxSprite(startX, startY);
		bgOutline.loadGraphic(outlineGraphic);
		bgOutline.antialiasing = ClientPrefs.globalAntialiasing;
		bgOutline.setGraphicSize(targetW, targetH);
		bgOutline.updateHitbox();
		bgOutline.scrollFactor.set(0.2, 0.2); // match background parallax/slowness
		add(bgOutline);
		trace('Loaded BG_outline overlay and stretched to ' + targetW + 'x' + targetH + '.');
	} else {
		trace('BG_outline not found in images/mainmenu/menu_elements or root images.');
	}

	// Reset camera scroll for this state
	FlxG.camera.scroll.set(0, 0);

	// Create an overlay camera for UI so it always renders above week items
	uiCamera = new FlxCamera();
	uiCamera.bgColor = 0x00000000; // transparent
	FlxG.cameras.add(uiCamera, false);

	// Non-transparent black box at the top that stays fixed on the screen (doesn't move with camera or bg)
	titleBoxBGSolid = new FlxSprite(0, 0);
	titleBoxBGSolid.makeGraphic(FlxG.width, 100, FlxColor.BLACK);
	titleBoxBGSolid.alpha = 1.0; // fully opaque
	titleBoxBGSolid.scrollFactor.set(0, 0); // fixed to screen
	add(titleBoxBGSolid);
	// Draw on UI camera
	titleBoxBGSolid.cameras = [uiCamera];

	// Semi-transparent black box for titles (also fixed to screen)
	titleBoxBG = new FlxSprite(0, 10);
	titleBoxBG.makeGraphic(FlxG.width, 80, FlxColor.BLACK);
	titleBoxBG.alpha = 0.7;
	titleBoxBG.scrollFactor.set(0, 0); // fixed to screen
	add(titleBoxBG);
	// Draw on UI camera
	titleBoxBG.cameras = [uiCamera];

	// Black box for week selector area (left side)
	// Moved creation below after weekStartY/spacing are known so we can size it to ~10 items

	// Top center title
	txtWeekTitle = new FlxText(0, 30, 0, "WEEK", 36); // Use 0 width for auto-sizing, add default text
	// Use MinecraftTen font for the title
	txtWeekTitle.setFormat(Paths.font("MinecraftTen.ttf"), 36, FlxColor.YELLOW, CENTER);
		txtWeekTitle.borderStyle = OUTLINE;
		txtWeekTitle.borderColor = FlxColor.BLACK;
		txtWeekTitle.borderSize = 2;
		txtWeekTitle.scrollFactor.set(0, 0); // title stays fixed on screen
		txtWeekTitle.alpha = 1.0;
		txtWeekTitle.visible = true;
		add(txtWeekTitle);
		// Keep on default camera so transitions can cover it

		// Background credits (top of screen)
		bgCreditsText = new FlxText(10, 72, FlxG.width - 20, "", 16);
		bgCreditsText.setFormat(Paths.font("MinecraftTen.ttf"), 16, FlxColor.WHITE, LEFT);
		bgCreditsText.borderStyle = OUTLINE;
		bgCreditsText.borderColor = FlxColor.BLACK;
		bgCreditsText.borderSize = 2;
		bgCreditsText.scrollFactor.set(0, 0);
		bgCreditsText.visible = false;
		add(bgCreditsText);
		
		// Static burst effect disabled (was showing HaxeFlixel logo)
		titleStatic = null;

		// Removed subtitle/author label beneath the title

var ui_tex = Paths.getSparrowAtlas('campaign_menu_UI_assets');
// Center preview background (smaller, centered)
previewW = Std.int(FlxG.width * 0.48);
previewH = Std.int(FlxG.height * 0.45);

// Add black border around preview image (behind it)
var previewBorder = new FlxSprite(((FlxG.width-previewW)/2) - 4, (FlxG.height*0.22) - 4);
previewBorder.makeGraphic(previewW + 8, previewH + 8, FlxColor.BLACK);
previewBorder.scrollFactor.set(0, 0); // border stays fixed with preview
add(previewBorder);
// Keep on default camera so transitions can cover it

bgSprite = new FlxSprite((FlxG.width-previewW)/2, FlxG.height*0.22);
bgSprite.makeGraphic(previewW, previewH, 0xFF222222);
bgSprite.antialiasing = ClientPrefs.globalAntialiasing;
add(bgSprite);
// Keep on default camera so transitions can cover it

// Preview image stays fixed on screen while week items/boxes move
bgSprite.scrollFactor.set(0, 0);

		// Difficulty badge overlays the preview (top-right)
		difficultyBadge = new FlxSprite();
		difficultyBadge.scrollFactor.set(0, 0);
		difficultyBadge.antialiasing = ClientPrefs.globalAntialiasing;
		difficultyBadge.visible = false;
		add(difficultyBadge);

// Init week list viewport metrics based on the preview box area
weekStartY = bgSprite.y; // align list top with preview top
weekViewHeight = previewH; // show items within preview height

// Black box for week selector area (left side) - extended to fit ~10 items
var selectorBoxBG = new FlxSprite(10, weekStartY - 10);
var boxWidth = Std.int(FlxG.width * 0.22);
var boxHeight = Std.int(10 * weekSpacing + 20); // 10 items + padding

// Subtle drop shadow behind the selector to separate from the background
var selectorShadow = new FlxSprite(selectorBoxBG.x + 6, selectorBoxBG.y + 6);
selectorShadow.makeGraphic(boxWidth, boxHeight, FlxColor.BLACK);
selectorShadow.alpha = 0.35;
selectorShadow.scrollFactor.set(1, 1);
add(selectorShadow);

selectorBoxBG.makeGraphic(boxWidth, boxHeight, FlxColor.BLACK);
selectorBoxBG.alpha = 1.0; // make it solid
selectorBoxBG.scrollFactor.set(1, 1); // selector box moves with camera like the week items
add(selectorBoxBG);

// Inner depth without outline: subtle vignette and edge shading behind items
// Top fade (dark at top -> transparent)
var topFadeH:Int = 18;
var topFade = FlxGradient.createGradientFlxSprite(boxWidth, topFadeH, [0x66000000, 0x00000000]);
topFade.x = selectorBoxBG.x;
topFade.y = selectorBoxBG.y;
topFade.scrollFactor.set(1, 1);
add(topFade);

// Bottom fade (transparent -> darker at bottom)
var bottomFadeH:Int = 24;
var bottomFade = FlxGradient.createGradientFlxSprite(boxWidth, bottomFadeH, [0x00000000, 0x88000000]);
bottomFade.x = selectorBoxBG.x;
bottomFade.y = selectorBoxBG.y + boxHeight - bottomFadeH;
bottomFade.scrollFactor.set(1, 1);
add(bottomFade);

// Side shading strips for a soft inner shadow effect
var sideW:Int = 8;
var leftShade = new FlxSprite(selectorBoxBG.x, selectorBoxBG.y);
leftShade.makeGraphic(sideW, boxHeight, FlxColor.BLACK);
leftShade.alpha = 0.16;
leftShade.scrollFactor.set(1, 1);
add(leftShade);

var rightShade = new FlxSprite(selectorBoxBG.x + boxWidth - sideW, selectorBoxBG.y);
rightShade.makeGraphic(sideW, boxHeight, FlxColor.BLACK);
rightShade.alpha = 0.12;
rightShade.scrollFactor.set(1, 1);
add(rightShade);


		// Vertical week list on left, spaced out
		grpWeekText = new FlxTypedGroup<MenuItem>();
		add(grpWeekText);


		grpWeekCharacters = new FlxTypedGroup<MenuCharacter>();

		grpLocks = new FlxTypedGroup<FlxSprite>();
		add(grpLocks);

		#if desktop
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		var num:Int = 0;
		   for (i in 0...WeekData.weeksList.length)
		   {
			   var weekFile:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			   var isLocked:Bool = weekIsLocked(WeekData.weeksList[i]);
			   if(!isLocked || !weekFile.hiddenUntilUnlocked)
			   {
		   loadedWeeks.push(weekFile);
		   WeekData.setDirectoryFromWeek(weekFile);
	   // Place week names vertically on the left, spaced out
	   var weekThing:MenuItem = new MenuItem(20, weekStartY + num * weekSpacing, WeekData.weeksList[i]);
	   // Shrink item base size and align to our custom layout
	   weekThing.scale.set(weekItemBaseScale, weekItemBaseScale);
	   weekThing.updateHitbox();
	   // Week items move with camera (left list scrolls with selection)
	   weekThing.scrollFactor.set(1, 1);
	   weekThing.baseY = weekStartY;
			   weekThing.spacing = weekSpacing;
			   // Scale down to fit left column (made smaller to avoid overlap)
			   var weekItemWidth = Std.int(FlxG.width * 0.20);
			   weekThing.setGraphicSize(weekItemWidth, 0);
				   weekThing.updateHitbox();
				   weekThing.targetY = num;
				   weekThing.antialiasing = ClientPrefs.globalAntialiasing;
				   grpWeekText.add(weekThing);
				   if (isLocked)
				   {
				   var lock:FlxSprite = new FlxSprite(weekThing.x + weekThing.width + 10, weekThing.y);
				   lock.frames = ui_tex;
				   lock.animation.addByPrefix('lock', 'lock');
				   lock.animation.play('lock');
				   lock.ID = i;
				   lock.antialiasing = ClientPrefs.globalAntialiasing;
				   lock.scrollFactor.set(1, 1); // lock moves with week items
				   grpLocks.add(lock);
				   }
				   num++;
			   }
		   }

		   WeekData.setDirectoryFromWeek(loadedWeeks[0]);

		   // Reorder top bars to be above the week selector items and their background,
		   // but keep the title text above the bars.
		   remove(titleBoxBGSolid, false);
		   remove(titleBoxBG, false);
		   add(titleBoxBGSolid);
		   add(titleBoxBG);
		   // Ensure the title text is on top of the bars
		   remove(txtWeekTitle, false);
		   add(txtWeekTitle);
		   // No character heads for now, just preview area

		// Difficulty selector removed from Story Mode
		difficultySelectors = null;
		difficultyText = null;
		leftArrow = null;
		rightArrow = null;
		sprDifficulty = null;
		difficultyStatic = null;
		
		// Credits panel (title + content) on the right side
		txtCreditsTitle = new FlxText(0, 0, 0, "TRACKLIST", 24);
		txtCreditsTitle.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txtCreditsTitle.borderSize = 1.25;
		txtCreditsTitle.scrollFactor.set(0, 0); // header stays fixed
		add(txtCreditsTitle);

	// Position credits to the right of preview
	positionCreditsPanel();

	// Add tracklist below difficulty tabs (will be dynamically sized based on song count)
	txtTracklist = new FlxText(0, 0, 0, "", 24);
	txtTracklist.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
	txtTracklist.borderSize = 1.5;
	txtTracklist.alignment = CENTER;
	txtTracklist.scrollFactor.set(0, 0); // tracklist stays fixed
	add(txtTracklist);

	// Add score display below tracklist
	scoreText = new FlxText(0, 0, 0, "WEEK SCORE: 0", 28);
	scoreText.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.YELLOW, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
	scoreText.borderSize = 2;
	scoreText.scrollFactor.set(0, 0); // score stays fixed
	add(scoreText);

	// Compute initial scroll bounds
	computeMaxWeekScroll();

	changeWeek();

	// Position score near the top-right (fixed on screen)
	scoreText.alignment = RIGHT;
	scoreText.y = 16;

	// Compute how much vertical content we have and the max scroll for the page
	computeContentScrollLimit();

	// Final layering pass: ensure top bars overlap week items, while UI stays above bars
	// Put preview panel and border in front of week items too
	remove(bgSprite, false);
	remove(previewBorder, false);
	remove(titleBoxBGSolid, false);
	remove(titleBoxBG, false);
	remove(txtWeekTitle, false);
	remove(txtCreditsTitle, false);
	remove(txtTracklist, false);
	remove(scoreText, false);
	// (difficulty selector removed)
	// Re-add in front order: preview panel -> bars -> title/UI
	add(previewBorder);
	add(bgSprite);
	add(titleBoxBGSolid);
	add(titleBoxBG);
	add(txtWeekTitle);
	add(txtCreditsTitle);
	add(txtTracklist);
	add(scoreText);
	// (difficulty selector removed)
	
	// Re-add title one more time to ensure it's above everything on default camera
	remove(txtWeekTitle, false);
	add(txtWeekTitle);

	super.create();
}	override function closeSubState() {
		persistentUpdate = true;
		changeWeek();
		super.closeSubState();
	}

	override function update(elapsed:Float)
	{
		// Update score with lerp animation
		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 30, 0, 1)));
		if(Math.abs(intendedScore - lerpScore) < 10) lerpScore = intendedScore;

		scoreText.text = "WEEK SCORE:" + lerpScore;
		// Keep score aligned to right corner
		scoreText.x = FlxG.width - scoreText.width - 20;

	if (!movedBack && !selectedWeek)
	{
		var upP = controls.UI_UP_P;
		var downP = controls.UI_DOWN_P;
		if (upP && !stopspamming)
		{
			changeWeek(-1);
			Paths.menuSfx('scrollMenu');
		}

		if (downP && !stopspamming)
		{
			changeWeek(1);
			Paths.menuSfx('scrollMenu');
		}

		// Mouse week selection disabled: navigation is arrow keys only
		// (Left list is fixed; clicking does not change the selection)
		// if (FlxG.mouse.justPressed) { /* disabled on purpose */ }

		// arrows removed; keep keyboard support only

			if(FlxG.keys.justPressed.CONTROL)
			{
				persistentUpdate = false;
				openSubState(new GameplayChangersSubstate());
			}
			else if(controls.RESET)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState('', curDifficulty, '', curWeek));
				//Paths.menuSfx('scrollMenu');
			}
			else if (controls.ACCEPT)
			{
				selectWeek();
			}
		}

		if (controls.BACK && !movedBack && !selectedWeek)
		{
			Paths.menuSfx('cancelMenu');
			movedBack = true;
			Paths.currentModDirectory = this.prevModDir; //Joltia Engine: Scripted states
			MusicBeatState.switchState(MusicBeatState.MAINMENU_STATE); //Joltia Engine: Scripted states
		}

		// Parallax/page scroll: once you reach the 6th item, camera moves DOWN
		// to scroll week items upward, keeping selected item visible
		var targetCamY:Float = 0;
		var triggerIndex = 5; // 0-based -> 6th item
		if (curWeek >= triggerIndex)
		{
			// Move camera DOWN by exact week spacing to keep selected item in view
			targetCamY = (curWeek - (triggerIndex - 1)) * weekSpacing;
		}
		if (!selectedWeek)
		{
			FlxG.camera.scroll.y = FlxMath.lerp(FlxG.camera.scroll.y, targetCamY, CoolUtil.boundTo(elapsed * 6, 0, 1));
		}

		super.update(elapsed);

		// Selection-based size: slightly larger for the selected item, fixed otherwise
		for (i in 0...grpWeekText.length)
		{
			var item = grpWeekText.members[i];
			var isSelected = (i == curWeek);
			var s = isSelected ? weekItemBaseScale * 1.05 : weekItemBaseScale;
			item.scale.set(s, s);
		}

		grpLocks.forEach(function(lock:FlxSprite)
		{
			lock.y = grpWeekText.members[lock.ID].y;
			lock.visible = (lock.y > FlxG.height / 2);
		});
	}

	var movedBack:Bool = false;
	var selectedWeek:Bool = false;
	var stopspamming:Bool = false;
	function selectWeek():Void
	{
		if (!weekIsLocked(loadedWeeks[curWeek].fileName))
		{
			if (stopspamming == false)
			{
				Paths.menuSfx('scrollMenu');

				grpWeekText.members[curWeek].startFlashing();

				for (char in grpWeekCharacters.members)
				{
					if (char.character != '' && char.hasConfirmAnimation)
					{
						char.animation.play('confirm');
					}
				}
				stopspamming = true;
			}

			// We can't use Dynamic Array .copy() because that crashes HTML5, here's a workaround.
			var songArray:Array<String> = [];
			var leWeek:Array<Dynamic> = loadedWeeks[curWeek].songs;
			for (i in 0...leWeek.length) {
				songArray.push(leWeek[i][0]);
			}

			// Nevermind that's stupid lmao
			PlayState.storyPlaylist = songArray;
			PlayState.isStoryMode = true;
			selectedWeek = true;

			var diffic = CoolUtil.getDifficultyFilePath(curDifficulty);
			if(diffic == null) diffic = '';

			PlayState.storyDifficulty = curDifficulty;

			PlayState.curFolder = Paths.formatToSongPath(PlayState.storyPlaylist[0]); // Joltia Engine: Data folder
			PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0].toLowerCase() + diffic, PlayState.storyPlaylist[0].toLowerCase());
			PlayState.campaignScore = 0;
			PlayState.campaignMisses = 0;
			if (PlayState.SONG == null) {
				Paths.menuSfx('cancelMenu');
				openSubState(new Prompt('Missing/invalid chart!\n\n' + (Song.lastLoadError != null ? Song.lastLoadError : 'Song data could not be loaded.'), 0, null, null, false, 'OK', null));
				FlxG.log.error('ERROR: Song data could not be loaded! Check if the song files exist and are valid.');
				stopspamming = false;
				selectedWeek = false;
				return;
			}
			new FlxTimer().start(1, function(tmr:FlxTimer)
			{
				LoadingState.loadAndSwitchState(new PlayState(), true);
				FreeplayState.destroyFreeplayVocals();
			});
		} else {
			Paths.menuSfx('cancelMenu');
		}
	}

	var tweenDifficulty:FlxTween;
	function changeDifficulty(change:Int = 0):Void
	{
		curDifficulty += change;

		if (curDifficulty < 0)
			curDifficulty = CoolUtil.difficulties.length-1;
		if (curDifficulty >= CoolUtil.difficulties.length)
			curDifficulty = 0;

		WeekData.setDirectoryFromWeek(loadedWeeks[curWeek]);

		var diff:String = CoolUtil.difficulties[curDifficulty];
		lastDifficultyName = diff;

		// Update textual difficulty and tabs
	difficultyText.text = diff.toUpperCase();
	difficultyText.x = bgSprite.x + (previewW - difficultyText.width) * 0.5;
	difficultyText.y = bgSprite.y + bgSprite.height + 28;
		setDiffTabStyles();
		
		// Static burst effect removed

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end

		updateDifficultyBadge();
	}

	function updateDifficultyBadge():Void
	{
		if (difficultyBadge == null)
			return;

		// Hide if no preview is shown
		if (bgSprite == null || !bgSprite.visible)
		{
			difficultyBadge.visible = false;
			return;
		}

		if (CoolUtil.difficulties == null || CoolUtil.difficulties.length <= 0 || curDifficulty < 0 || curDifficulty >= CoolUtil.difficulties.length)
		{
			difficultyBadge.visible = false;
			return;
		}

		var diffName:String = CoolUtil.difficulties[curDifficulty];
		if (diffName == null)
		{
			difficultyBadge.visible = false;
			return;
		}

		var diffKey:String = Paths.formatToSongPath(diffName);
		var badgeGraphic:FlxGraphic = Paths.image('difficultyBadges/' + diffKey);
		if (badgeGraphic == null) badgeGraphic = Paths.image('difficulties/' + diffKey);

		if (badgeGraphic == null)
		{
			difficultyBadge.visible = false;
			return;
		}

		difficultyBadge.loadGraphic(badgeGraphic);
		difficultyBadge.updateHitbox();

		// Cap badge size so it stays in the corner nicely
		var maxSide:Int = Std.int(Math.min(previewW, previewH) * 0.25);
		if (maxSide > 0 && (difficultyBadge.width > maxSide || difficultyBadge.height > maxSide))
		{
			if (difficultyBadge.width >= difficultyBadge.height)
			{
				difficultyBadge.setGraphicSize(maxSide, 0);
			}
			else
			{
				difficultyBadge.setGraphicSize(0, maxSide);
			}
			difficultyBadge.updateHitbox();
		}

		var pad:Float = 8;
		difficultyBadge.x = bgSprite.x + bgSprite.width - difficultyBadge.width - pad;
		difficultyBadge.y = bgSprite.y + pad;
		difficultyBadge.visible = true;
	}


	var lerpScore:Int = 0;
	var intendedScore:Int = 0;

	function changeWeek(change:Int = 0):Void
	{
		curWeek += change;

		if (curWeek >= loadedWeeks.length)
			curWeek = 0;
		if (curWeek < 0)
			curWeek = loadedWeeks.length - 1;

	var leWeek:WeekData = loadedWeeks[curWeek];
		WeekData.setDirectoryFromWeek(leWeek);

	var leName:String = leWeek.storyName;
	txtWeekTitle.text = leName.toUpperCase();
	// Center title and position it lower within the top bar
	txtWeekTitle.x = (FlxG.width - txtWeekTitle.width) * 0.5;
	txtWeekTitle.y = 30;

	var bullShit:Int = 0;

	var unlocked:Bool = !weekIsLocked(leWeek.fileName);
	for (item in grpWeekText.members)
	{
		// Keep items in a fixed position: targetY is their index, not relative to curWeek
		item.targetY = bullShit;
		var isSelected = (bullShit == curWeek) && unlocked;
		item.alpha = isSelected ? 1 : 0.6;
		bullShit++;
	}
		bgSprite.visible = true;
		var assetName:String = leWeek.weekBackground;
		if (assetName == null || assetName.length < 1)
		{
			bgSprite.visible = false;
		}
		else
		{
			assetName = assetName.trim();
			// Prefer: assets/preload/images/menubackgrounds/<weekBackground>.png
			// Fallback (legacy): assets/preload/images/menubackgrounds/menu_<weekBackground>.png
			var bgGraphic:FlxGraphic = Paths.image('menubackgrounds/' + assetName);
			if (bgGraphic == null) bgGraphic = Paths.image('menubackgrounds/menu_' + assetName);
			if (bgGraphic == null)
			{
				bgSprite.visible = false;
			}
			else
			{
				bgSprite.loadGraphic(bgGraphic);
				bgSprite.setGraphicSize(previewW, previewH);
				bgSprite.updateHitbox();
			}

			// Credits: assets/preload/images/menubackgrounds/<weekBackground>.txt
			// File should contain either "Soup" (we'll show "Image by: Soup") or a full line like "Image by: Soup".
			bgCreditsText.visible = false;
			var creditsKey = 'images/menubackgrounds/' + assetName + '.txt';
			if (Paths.fileExists(creditsKey, TEXT))
			{
				var rawCredits = Paths.getTextFromFile(creditsKey);
				if (rawCredits != null)
				{
					rawCredits = rawCredits.trim();
					if (rawCredits.length > 0)
					{
						var showLine = rawCredits;
						if (showLine.indexOf(':') == -1) showLine = 'Image by: ' + showLine;
						bgCreditsText.text = showLine;
						bgCreditsText.visible = true;
					}
				}
			}
		}

		// Ensure badge updates when switching weeks (difficulty list can also change per-week)
		updateDifficultyBadge();
	PlayState.storyWeek = curWeek;
	positionCreditsPanel();

		// Difficulty selector removed: Story Mode always uses the default difficulty.
		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		lastDifficultyName = CoolUtil.defaultDifficulty;
		var defaultPos:Int = CoolUtil.difficulties.indexOf(CoolUtil.defaultDifficulty);
		curDifficulty = (defaultPos > -1) ? defaultPos : 0;
		updateText();
		updateDifficultyBadge();
	}

	function buildDifficultyTabs(yPos:Float):Void
	{
		// clear old tabs
		for (tab in diffTabs) {
			if (tab != null) {
				remove(tab, true);
				tab.destroy();
			}
		}
		diffTabs = [];

		var gap = 18;
		// compute total width to center under preview
		var total:Float = 0;
		var labels:Array<String> = [];
		for (i in 0...CoolUtil.difficulties.length) labels.push(CoolUtil.difficulties[i].toUpperCase());
		// rough measure using FlxText temp objects
		var measure = new FlxText(0, 0, 0, "", 22);
		measure.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		for (i in 0...labels.length) {
			measure.text = labels[i];
			total += measure.width;
			if (i < labels.length - 1) total += gap;
		}
		measure.destroy();
		var xPos = bgSprite.x + (previewW - total) * 0.5;
		for (i in 0...CoolUtil.difficulties.length)
		{
			var label = CoolUtil.difficulties[i].toUpperCase();
			var tab = new FlxText(xPos, yPos, 0, label, 22);
			tab.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			tab.borderSize = 1.25;
			tab.scrollFactor.set(0, 0); // difficulty tabs stay fixed
			add(tab);
			// Keep on default camera so transitions can cover them
			diffTabs.push(tab);
			xPos += tab.width + gap;
		}
		setDiffTabStyles();
	}

	function setDiffTabStyles():Void
	{
		for (i in 0...diffTabs.length)
		{
			var tab = diffTabs[i];
			if (tab == null) continue;
			var selected = (i == curDifficulty);
			tab.color = selected ? FlxColor.YELLOW : FlxColor.WHITE;
			tab.alpha = selected ? 1.0 : 0.8;
		}
	}

	function computeMaxWeekScroll():Void
	{
		maxWeekScroll = Math.max(0, loadedWeeks.length * weekSpacing - weekViewHeight + 10);
		weekScroll = FlxMath.bound(weekScroll, 0, maxWeekScroll);
	}

	function keepSelectedVisible():Void
	{
		// Don't scroll until the selected item reaches the bottom edge
		var selectedItemY = curWeek * weekSpacing;
		var selectedItemBottom = selectedItemY + weekSpacing;
		
		// Only scroll down when the selected item would go past the bottom
		if (selectedItemBottom > weekScroll + weekViewHeight)
		{
			weekScroll = selectedItemBottom - weekViewHeight;
		}
		// Only scroll up when the selected item would go past the top
		else if (selectedItemY < weekScroll)
		{
			weekScroll = selectedItemY;
		}
		
		// Clamp scroll to valid range
		weekScroll = FlxMath.bound(weekScroll, 0, maxWeekScroll);
	}

	// Recalculate how much we can vertically scroll the entire UI (excluding the fixed background)
	function computeContentScrollLimit():Void
	{
		var bottom:Float = 0;
		// Consider bottom edges of key UI elements
		bottom = Math.max(bottom, bgSprite.y + bgSprite.height);
		bottom = Math.max(bottom, txtTracklist.y + txtTracklist.height);
		bottom = Math.max(bottom, scoreText.y + scoreText.height);
		bottom += 20; // padding

		uiMaxScroll = Math.max(0, bottom - FlxG.height);
		// We no longer drive the camera with uiScroll; selection controls camera scroll.
		// Keep uiScroll computed for potential future use, but don't modify camera here.
		uiScroll = FlxMath.bound(uiScroll, 0, uiMaxScroll);
	}

	function positionCreditsPanel():Void
	{
		// Position the tracklist header on the right side (above the tracklist text)
		var pad = 16;
		var xPos = bgSprite.x + previewW + pad;
		var width = Math.max(0, FlxG.width - xPos - pad);
		txtCreditsTitle.x = xPos;
		txtCreditsTitle.y = bgSprite.y;
		txtCreditsTitle.fieldWidth = width;
	}

	// refreshCredits removed - no longer using credits panel

	function weekIsLocked(name:String):Bool {
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!weekCompleted.exists(leWeek.weekBefore) || !weekCompleted.get(leWeek.weekBefore)));
	}

	function updateText()
	{
		// Update tracklist with current week's songs
		var leWeek:WeekData = loadedWeeks[curWeek];
		var stringThing:Array<String> = [];
		for (i in 0...leWeek.songs.length) {
			stringThing.push(leWeek.songs[i][0]);
		}
		txtTracklist.text = '';
		for (i in 0...stringThing.length)
		{
			txtTracklist.text += stringThing[i] + '\n';
		}
		txtTracklist.text = txtTracklist.text.toUpperCase();
		// Reposition tracklist to the right-side panel below the header
		var pad = 16;
		var rightPanelX = bgSprite.x + previewW + pad;
		var rightPanelWidth = Math.max(0, FlxG.width - rightPanelX - pad);
		txtTracklist.x = rightPanelX;
		txtTracklist.y = txtCreditsTitle.y + txtCreditsTitle.height + 12;
		txtTracklist.fieldWidth = rightPanelWidth;
		txtTracklist.alignment = LEFT; // align left for the right-side panel

		// Dynamic styling to fit up to 5 songs comfortably
		var count = stringThing.length;
		var size:Int;
		var border:Float;
		if (count <= 3) { size = 28; border = 2.0; }
		else if (count == 4) { size = 24; border = 1.75; }
		else { size = 22; border = 1.5; } // 5 or more
		txtTracklist.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txtTracklist.borderSize = border;

		txtTracklist.borderSize = border;

		// Week score stays fixed near top-right; just recompute page scroll bounds
		computeContentScrollLimit();
		
		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fileName, curDifficulty);
		#end
	}

	override function destroy()
	{
		// Reset the transition camera just in case
		CustomFadeTransition.nextCamera = null;
		super.destroy();
	}
}