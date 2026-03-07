package;

import editors.ChartingState;
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.util.FlxTimer;
import lime.utils.Assets;
import flixel.system.FlxSound;
import openfl.utils.Assets as OpenFlAssets;
import Discord.DiscordClient;
import WeekData;
#if MODS_ALLOWED
import sys.FileSystem;
#end

using StringTools;

class FreeplayState extends MusicBeatState
{
	var freeplayUIGroup:FlxSpriteGroup = null;
	var songs:Array<SongMetadata> = [];
	
	// Week switcher data
	var allSongs:Array<SongMetadata> = [];
	var distinctWeeks:Array<Int> = [];
	var curWeekIndex:Int = 0; // index into distinctWeeks
	var curWeek:Int = -1; // -1 means All Weeks

	var selector:FlxText;
	private static var curSelected:Int = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = '';
    

	var scoreBG:FlxSprite;
	var scoreText:FlxText;
	var diffText:FlxText;
	var diffUpArrow:FlxText;
	var diffDownArrow:FlxText;
	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	private var grpSongs:FlxTypedGroup<Alphabet>;
	private var curPlaying:Bool = false;

	private var iconArray:Array<HealthIcon> = [];

	var bg:FlxSprite;
	var intendedColor:Int;
	var colorTween:FlxTween;
	
	// Minecraft-themed freeplay elements
	var bgRoom:FlxSprite; // Animated background room
	var disc:FlxSprite; // Spinning record disc
	var jukebox:FlxSprite; // Foreground jukebox parallax
	var discRotation:Float = 0;
	var discTargetRotation:Float = 0;
	var discX:Float = 0;
	var discTargetX:Float = 0;
	var discSwapTimer:Float = 0;
	var discSwapping:Bool = false;
	var pendingDiscChange:Int = 0;
	var discRotationSpeed:Float = 15; // Current rotation speed
	var discTargetRotationSpeed:Float = 15; // Target rotation speed for smooth transitions
	var discPauseTimer:Float = 0;
	var discPaused:Bool = false;
	// Vertical gap between disc and jukebox (higher value = lower on screen)
	var discVerticalGap:Int = 400;
	// Disc movement easing state
	var discMoveActive:Bool = false;
	var discMoveOut:Bool = false; // true when moving outwards (center -> offscreen)
	var discMoveStartX:Float = 0;
	var discMoveEndX:Float = 0;
	var discMoveT:Float = 0;
	var discMoveDuration:Float = 0;
	// After-swap spin ramp (slowly speed up to moving spin speed)
	var discEntrySpinRamp:Float = 0; // remaining time
	var discEntrySpinRampTotal:Float = 0; // total ramp duration
	
	// Song list horizontal movement
	var songListX:Float = 0;
	var songListTargetX:Float = 0;
	
	// UI text elements
	var freeplayTitle:FlxText; // "FREEPLAY" at top
	var weekTitle:FlxText; // "Week X" below freeplay
	var tracksTitle:FlxText; // "Tracks" below week
	var currentSongDisplay:FlxText; // "< Song Name >" at bottom center
	var songLeftArrow:FlxText; // "<" arrow for song selector
	var songRightArrow:FlxText; // ">" arrow for song selector
	var creditsText:FlxText; // Credits under song display
	var weekSwitchText:FlxText; // "Q/E - Switch Weeks" at bottom left
    
	var trackListGroup:FlxTypedGroup<FlxText>; // VCR font track list
	var trackListSeparator:FlxSprite; // Opaque line under Tracks title
	var trackListBG:FlxSprite; // Background box for track list
	var trackListTitle:FlxText; // "Tracks" title with disc icon
	var trackListArrow:FlxText; // Arrow indicator for selected track
	var arrowAnimTimer:Float = 0; // Timer for arrow animation
	var arrowOffset:Int = 0; // Pixel offset for arrow (0 or 1)
	
	
	// Song properties and effects
	var currentSongProperties:Map<String, String> = new Map<String, String>();
	var propertyEffectsActive:Bool = false;
	
	// Week transition state
	var weekTransitionActive:Bool = false;
    
	// Apply saved layout overrides (from ClientPrefs.freeplayLayout)
	private function applySavedLayout():Void {
		var layout:Dynamic = ClientPrefs.freeplayLayout;
		if (layout == null) return;
		// Saved as numbers; cast safely
		if (Reflect.hasField(layout, 'discVerticalGap')) {
			var v:Dynamic = Reflect.field(layout, 'discVerticalGap');
			if (v != null) discVerticalGap = Std.int(v);
		}
		if (jukebox != null) {
			if (Reflect.hasField(layout, 'jukeboxX')) {
				var v:Dynamic = Reflect.field(layout, 'jukeboxX');
				if (v != null) jukebox.x = v;
			}
			if (Reflect.hasField(layout, 'jukeboxY')) {
				var v:Dynamic = Reflect.field(layout, 'jukeboxY');
				if (v != null) jukebox.y = v;
			}
		}
		if (currentSongDisplay != null) {
			if (Reflect.hasField(layout, 'songDisplayX')) {
				var v:Dynamic = Reflect.field(layout, 'songDisplayX');
				if (v != null) currentSongDisplay.x = v;
			}
			if (Reflect.hasField(layout, 'songDisplayY')) {
				var v:Dynamic = Reflect.field(layout, 'songDisplayY');
				if (v != null) currentSongDisplay.y = v;
			}
		}
	}

	override function create()
	{
		//Paths.clearStoredMemory();
		//Paths.clearUnusedMemory();
		this.prevModDir = Paths.currentModDirectory; //Joltia Engine: Scripted states
		
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if desktop
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		for (i in 0...WeekData.weeksList.length) {
			if(weekIsLocked(WeekData.weeksList[i])) continue;

			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			var leSongs:Array<String> = [];
			var leChars:Array<String> = [];

			for (j in 0...leWeek.songs.length)
			{
				leSongs.push(leWeek.songs[j][0]);
				leChars.push(leWeek.songs[j][1]);
			}

			WeekData.setDirectoryFromWeek(leWeek);
			for (song in leWeek.songs)
			{
				var colors:Array<Int> = song[2];
				if(colors == null || colors.length < 3)
				{
					colors = [146, 113, 253];
				}
				addSong(song[0], i, song[1], FlxColor.fromRGB(colors[0], colors[1], colors[2]));
			}
		}
		WeekData.loadTheFirstEnabledMod();

		   // Removed temp/test week and song logic. Only real weeks and songs are added below.

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		add(bg);
		
		// Load Minecraft-themed freeplay assets
		bgRoom = new FlxSprite();
		if(Paths.fileExists('images/mainmenu/Freeplay_assets/CharBG.png', IMAGE)) {
			bgRoom.loadGraphic(Paths.image('mainmenu/Freeplay_assets/CharBG'));
		} else {
			bgRoom.makeGraphic(FlxG.width, FlxG.height, 0xFF333333); // Placeholder
		}
		bgRoom.antialiasing = ClientPrefs.globalAntialiasing;
		bgRoom.screenCenter();
		add(bgRoom);
		
		// Spinning disc in the center
		disc = new FlxSprite();
		if(Paths.fileExists('images/mainmenu/Freeplay_assets/Disc.png', IMAGE)) {
			disc.loadGraphic(Paths.image('mainmenu/Freeplay_assets/Disc'));
		} else {
			disc.makeGraphic(200, 200, 0xFF660066); // Placeholder purple disc
		}
		disc.antialiasing = ClientPrefs.globalAntialiasing;
		disc.screenCenter();
		disc.y = (FlxG.height / 2 - disc.height / 2); // Center vertically
		add(disc);

		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);
		
	// Create track list box in top left corner
	trackListBG = new FlxSprite(20, 20).makeGraphic(270, 320, 0xFF000000);
	trackListBG.alpha = 0.7;
	add(trackListBG);		// Add "Track List" title
		trackListTitle = new FlxText(35, 30, 240, "Tracks", 28);
		trackListTitle.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, LEFT);
		trackListTitle.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
		add(trackListTitle);

	// Opaque separator line under the title
	trackListSeparator = new FlxSprite(30, Std.int(trackListTitle.y + trackListTitle.height - 15)).makeGraphic(240, 2, FlxColor.WHITE);
	trackListSeparator.alpha = 1;
	add(trackListSeparator);		// VCR track list items (no icons)
		trackListGroup = new FlxTypedGroup<FlxText>();
		add(trackListGroup);
		var baseY:Int = 85; // push list down for separation from title
		var spacing:Int = 48; // slightly more spacing between tracks
		// Initialize week switcher master list and list items
		allSongs = songs.copy();
		buildDistinctWeeks();
		rebuildTrackList();

		// Add arrow indicator for selected track (points left, positioned closer to text)
		trackListArrow = new FlxText(245, baseY, 10, "<", 26);
		trackListArrow.setFormat(Paths.font("vcr.ttf"), 26, FlxColor.YELLOW, RIGHT);
		trackListArrow.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
		trackListArrow.alpha = 0; // Start invisible, will fade in during transition
		add(trackListArrow);

		WeekData.setDirectoryFromWeek();
		
		// Add jukebox AFTER song list so it appears in front
		jukebox = new FlxSprite();
		if(Paths.fileExists('images/mainmenu/Freeplay_assets/JukeBox.png', IMAGE)) {
			jukebox.loadGraphic(Paths.image('mainmenu/Freeplay_assets/JukeBox'));
		} else {
			jukebox.makeGraphic(300, 400, 0xFF8B4513); // Placeholder brown jukebox
		}
	jukebox.antialiasing = ClientPrefs.globalAntialiasing;
	jukebox.screenCenter(X); // Center X on screen
	jukebox.y = FlxG.height - jukebox.height + 50; // Position at bottom
	add(jukebox);

	// Score text - top right corner (smaller font to avoid overlap)
	scoreText = new FlxText(FlxG.width - 400, 20, 380, "", 30);
	scoreText.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.WHITE, RIGHT);

	scoreBG = new FlxSprite(scoreText.x - 6, 0).makeGraphic(1, 62, 0xFF000000);
	scoreBG.alpha = 0.6;
	add(scoreBG);

	// Difficulty selector - positioned below track list box
	// Difficulty selector group (arrows + text move as one)
	var diffGroupX = 30;
	var diffGroupY = 350;
	var diffGroupW = 240;
	diffUpArrow = new FlxText(diffGroupX, diffGroupY, diffGroupW, "^", 30);
	diffUpArrow.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.WHITE, CENTER);
	diffUpArrow.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	add(diffUpArrow);
	diffText = new FlxText(diffGroupX, diffGroupY + 26, diffGroupW, "", 30);
	diffText.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.WHITE, CENTER);
	diffText.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	add(diffText);
	diffDownArrow = new FlxText(diffGroupX, diffGroupY + 62, diffGroupW, "v", 30);
	diffDownArrow.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.WHITE, CENTER);
	diffDownArrow.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	add(diffDownArrow);

	add(scoreText);

	// Add title text at top center
	freeplayTitle = new FlxText(0, 20, FlxG.width, "{{ FREEPLAY }}", 48);
	freeplayTitle.setFormat(Paths.font("vcr.ttf"), 48, FlxColor.YELLOW, CENTER);
	freeplayTitle.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	add(freeplayTitle);
	
	weekTitle = new FlxText(0, 75, FlxG.width, "Week 1", 40);
	weekTitle.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.LIME, CENTER);
	weekTitle.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	add(weekTitle);
	
	// Move currentSongDisplay (large Tutorial text) in bottom left, then shift 300px right after layout
	currentSongDisplay = new FlxText(0, FlxG.height - 120, 0, "Awakening", 40); // x=0, width=0 for auto-size
	currentSongDisplay.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER); // Center align
	currentSongDisplay.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	add(currentSongDisplay);

	songLeftArrow = new FlxText(0, 0, 0, "<", 40);
	songLeftArrow.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER);
	songLeftArrow.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	songLeftArrow.alpha = 1;
	add(songLeftArrow);
	songRightArrow = new FlxText(0, 0, 0, ">", 40);
	songRightArrow.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.WHITE, CENTER);
	songRightArrow.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
	songRightArrow.alpha = 1;
	add(songRightArrow);
		creditsText = new FlxText(40, FlxG.height - 70, FlxG.width - 40, "By: Composer Name", 24);
		creditsText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER);
		creditsText.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
		add(creditsText);
		weekSwitchText = new FlxText(10, FlxG.height - 40, 0, "Q/E - Switch Weeks", 22);
		weekSwitchText.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.YELLOW, LEFT);
		weekSwitchText.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
		add(weekSwitchText);

		// Ensure song arrows are visible immediately
	if (songLeftArrow != null) songLeftArrow.alpha = 1;
	if (songRightArrow != null) songRightArrow.alpha = 1;
	
	if(curSelected >= songs.length) curSelected = 0;
	bg.color = songs[curSelected].color;
	intendedColor = bg.color;

	if(lastDifficultyName == '')
	{
		lastDifficultyName = CoolUtil.defaultDifficulty;
	}
	curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(lastDifficultyName)));
		
	changeSelection();
	changeDiff();

		var swag:Alphabet = new Alphabet(1, 0, "swag");

		// JUST DOIN THIS SHIT FOR TESTING!!!
		/* 
			var md:String = Markdown.markdownToHtml(Assets.getText('CHANGELOG.md'));

	
			// Fix: Add vocals field for compatibility
			public var vocals:FlxSound = null;
	
			// Fix: Add destroyFreeplayVocals method for compatibility
			public function destroyFreeplayVocals():Void {}
			var texFel:TextField = new TextField();
			texFel.width = FlxG.width;
			texFel.height = FlxG.height;
			// texFel.
			texFel.htmlText = md;

			FlxG.stage.addChild(texFel);

			// scoreText.textField.htmlText = md;

			trace(md);
		 */


	// Apply any saved layout overrides now that elements exist
	applySavedLayout();
	// Force move the large Tutorial text 540px to the right after layout overrides
	// Remove legacy x offset to prevent snapping
	
	super.create();
	}

	override function closeSubState() {
		changeSelection(0, false);
		persistentUpdate = true;
		super.closeSubState();
	}

	public function addSong(songName:String, weekNum:Int, songCharacter:String, color:Int)
	{
		songs.push(new SongMetadata(songName, weekNum, songCharacter, color));
	}


	function weekIsLocked(name:String):Bool {
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore)));
	}

	/*public function addWeek(songs:Array<String>, weekNum:Int, weekColor:Int, ?songCharacters:Array<String>)
	{
		if (songCharacters == null)
			songCharacters = ['bf'];

		var num:Int = 0;
		for (song in songs)
		{
			addSong(song, weekNum, songCharacters[num]);
			this.songs[this.songs.length-1].color = weekColor;

			if (songCharacters.length != 1)
				num++;
		}
					// Week switcher data
					var allSongs:Array<SongMetadata> = [];
					var distinctWeeks:Array<Int> = [];
					var curWeekIndex:Int = 0; // index into distinctWeeks
					var curWeek:Int = -1; // -1 means All Weeks
	}*/

	var instPlaying:Int = -1;
	public static var vocals:FlxSound = null;
	var holdTime:Float = 0;
	override function update(elapsed:Float)
	{
		var targetMusicVol:Float = ClientPrefs.musicVolume;
		if (FlxG.sound.music != null && FlxG.sound.music.volume < targetMusicVol)
		{
			FlxG.sound.music.volume = Math.min(targetMusicVol, FlxG.sound.music.volume + 0.5 * FlxG.elapsed);
		}

		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, CoolUtil.boundTo(elapsed * 24, 0, 1)));
		lerpRating = FlxMath.lerp(lerpRating, intendedRating, CoolUtil.boundTo(elapsed * 12, 0, 1));

		if (Math.abs(lerpScore - intendedScore) <= 10)
			lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01)
			lerpRating = intendedRating;
		
	// Animate disc rotation with dynamic speed
	// Start fast then gradually slow down over time
	var distanceFromCenter = Math.abs(discX);
	if (discEntrySpinRamp > 0)
	{
		var rampProgress = 1 - (discEntrySpinRamp / Math.max(0.0001, discEntrySpinRampTotal));
		var easedProgress:Float;
		if (discMoveOut) {
			// Exponential in: speed up fast as it leaves
			easedProgress = (rampProgress == 0) ? 0 : Math.pow(2, 10 * (rampProgress - 1));
		} else {
			// Exponential out: slow down fast as it arrives
			easedProgress = (rampProgress == 1) ? 1 : 1 - Math.pow(2, -10 * rampProgress);
		}
	discTargetRotationSpeed = 35 - (easedProgress * (35 - 2));
	// Use lerp for slower ramp-up, slower slow-down
	var lerpSpeed = discMoveOut ? 2 : 3;
	discRotationSpeed = FlxMath.lerp(discRotationSpeed, discTargetRotationSpeed, CoolUtil.boundTo(elapsed * lerpSpeed, 0, 1));
	discEntrySpinRamp -= elapsed;
	}
	else
	{
		if(distanceFromCenter > 100) {
			discTargetRotationSpeed = 15; // Slower fast spin when moving
		} else if(distanceFromCenter > 20) {
			discTargetRotationSpeed = 8; // Slower mid speed
		} else {
			discTargetRotationSpeed = 2; // Very slow at center
		}
	}
	
	// Smoothly interpolate rotation speed for gradual slowdown/speedup
	// Lower factor for slower transition
	discRotationSpeed = FlxMath.lerp(discRotationSpeed, discTargetRotationSpeed, CoolUtil.boundTo(elapsed * 2, 0, 1));		// Constant rotation based on current speed
		discRotation += discRotationSpeed * elapsed * 60;
		if(disc != null) disc.angle = discRotation;
		
		// Animate disc horizontal movement with easing
		if (discMoveActive)
		{
			discMoveT += elapsed;
			var t = CoolUtil.boundTo(discMoveT / Math.max(0.0001, discMoveDuration), 0, 1);
			var eased:Float;
			if (discMoveOut)
			{
			// ease-in exponential: start slow then accelerate out
			eased = (t == 0) ? 0 : Math.pow(2, 10 * (t - 1));
			}
			else
			{
			// ease-out exponential: come in fast then slow down near center
			eased = (t == 1) ? 1 : 1 - Math.pow(2, -10 * t);
			}
			discX = discMoveStartX + (discMoveEndX - discMoveStartX) * eased;
			if (t >= 1) discMoveActive = false;
		}
	if(disc != null) {
		// Center disc directly above the jukebox
		if (jukebox != null)
		{
			var baseX = jukebox.x + (jukebox.width - disc.width) / 2 + 20; // nudged 20px right
			disc.x = baseX + discX;
			var gap = discVerticalGap; // pixels above jukebox top
			disc.y = jukebox.y - disc.height + gap;
		}
		else
		{
			// Fallback to screen center if jukebox missing
			var baseX = FlxG.width / 2 - disc.width / 2;
			disc.x = baseX + discX;
			disc.y = (FlxG.height / 2 - disc.height / 2);
		}
	}		// Animate song list horizontal movement (slides with disc)
		songListX = FlxMath.lerp(songListX, songListTargetX, CoolUtil.boundTo(elapsed * 10, 0, 1));
		
		// Handle pause when disc reaches center
		if(discPaused) {
			discPauseTimer -= elapsed;
			if(discPauseTimer <= 0) {
				discPaused = false;
			}
		}
		
		// Handle disc swapping
		if(discSwapping && !discPaused) {
			discSwapTimer -= elapsed;
			if(discSwapTimer <= 0 && Math.abs(discX - discTargetX) < 50) {
				discSwapping = false;
				loadDiscForSong(curSelected);
				
				// Start entry from opposite side with ease-out motion
				if(pendingDiscChange > 0) {
					discMoveStartX = -800;
				} else {
					discMoveStartX = 800;
				}
		discMoveEndX = 0;
		discX = discMoveStartX;
		discMoveT = 0;
		discMoveDuration = 0.7; // longer, noticeable ease-out
		discMoveOut = false;
		discMoveActive = true;
		discTargetX = 0; // now target center for readiness check
	// Spin ramp: start fast and decelerate over time
	discEntrySpinRampTotal = discMoveDuration;
	discEntrySpinRamp = discMoveDuration;
	discRotationSpeed = 35; // start faster		// Add pause when disc reaches center
			discPaused = true;
			discPauseTimer = 0.3; // Pause for 0.3 seconds at center
			}
		}
		
		// Parallax effect for jukebox (subtle movement based on mouse or selection)
		// Disabled - jukebox stays fixed
		/*
		if(jukebox != null) {
			var targetX = FlxG.width / 2 - jukebox.width / 2;
			var parallaxOffset = (curSelected - (songs.length / 2)) * 5; // Slight shift based on selection
			jukebox.x = FlxMath.lerp(jukebox.x, targetX + parallaxOffset, CoolUtil.boundTo(elapsed * 4, 0, 1));
		}
		*/

		var ratingSplit:Array<String> = Std.string(Highscore.floorDecimal(lerpRating * 100, 2)).split('.');
		if(ratingSplit.length < 2) { //No decimals, add an empty space
			ratingSplit.push('');
		}
		
		while(ratingSplit[1].length < 2) { //Less than 2 decimals in it, add decimals then
			ratingSplit[1] += '0';
		}

		scoreText.text = 'PERSONAL BEST: ' + lerpScore + ' (' + ratingSplit.join('.') + ')';
		positionHighscore();

		// Animate track list arrow with pixel-snapping animation
		if(trackListArrow != null && trackListGroup != null && trackListGroup.members.length > 0) {
			arrowAnimTimer += elapsed;
			// Snap every 0.3 seconds for pixel-style animation
			if(arrowAnimTimer >= 0.3) {
				arrowAnimTimer = 0;
				arrowOffset = (arrowOffset == 0) ? 4 : 0; // Toggle between 0 and 4 pixels
			}
			// Position arrow next to selected track (on right side of track list)
			var selectedTrack = trackListGroup.members[curSelected];
			if(selectedTrack != null) {
				trackListArrow.y = selectedTrack.y;
				trackListArrow.x = 265 - arrowOffset; // Base position - animated offset (moves left)
			}
		}

		var leftP = controls.UI_LEFT_P;
		var rightP = controls.UI_RIGHT_P;
		var upP = controls.UI_UP_P;
		var downP = controls.UI_DOWN_P;
		var accepted = controls.ACCEPT;
		var space = FlxG.keys.justPressed.SPACE;
		var ctrl = FlxG.keys.justPressed.CONTROL;

		var shiftMult:Int = 1;
		if(FlxG.keys.pressed.SHIFT) shiftMult = 3;
		
		if(songs.length > 1)
		{
			if (leftP)
			{
				changeSelection(-shiftMult);
				holdTime = 0;
				animateSongPressed();
			}
			if (rightP)
			{
				changeSelection(shiftMult);
				holdTime = 0;
				animateSongPressed();
			}

			if(controls.UI_LEFT || controls.UI_RIGHT)
			{
				var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
				holdTime += elapsed;
				var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);

				if(holdTime > 0.5 && checkNewHold - checkLastHold > 0)
				{
					changeSelection((checkNewHold - checkLastHold) * (controls.UI_LEFT ? -shiftMult : shiftMult));
					animateSongPressed();
				}
			}
		}

		if (upP)
		{
			changeDiff(-1);
			animateDiffArrow(diffUpArrow);
		}
		else if (downP)
		{
			changeDiff(1);
			animateDiffArrow(diffDownArrow);
		}


		if (controls.BACK)
		{
			persistentUpdate = false;
			if(colorTween != null) {
				colorTween.cancel();
			}
			Paths.menuSfx('cancelMenu');
			destroyFreeplayVocals();
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
			var menuVol:Float = ClientPrefs.musicVolume;
			if (menuVol < 0) menuVol = 0;
			if (menuVol > 1) menuVol = 1;
			if (FlxG.sound.music != null) FlxG.sound.music.fadeIn(0.4, 0, menuVol);
			Paths.currentModDirectory = this.prevModDir; //Joltia Engine: Scripted states
			MusicBeatState.switchState(MusicBeatState.MAINMENU_STATE); //Joltia Engine: Scripted states
		}

		// Disable CTRL gameplay settings menu
		if(ctrl)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}

		// Week switcher controls (only if not already transitioning)
		var qP = FlxG.keys.justPressed.Q;
		var eP = FlxG.keys.justPressed.E;
		if (!weekTransitionActive) {
			if (qP) {
				changeWeek(-1);
			} else if (eP) {
				changeWeek(1);
			}
		}
		
		if(space)
		{
			if(instPlaying != curSelected)
			{
				#if PRELOAD_ALL
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;
				Paths.currentModDirectory = songs[curSelected].folder;
				var poop:String = Highscore.formatSong(songs[curSelected].songName.toLowerCase(), curDifficulty);
				PlayState.SONG = Song.loadFromJson(poop, songs[curSelected].songName.toLowerCase());
				if (PlayState.SONG == null) {
					Paths.menuSfx('cancelMenu');
					openSubState(new Prompt('Missing/invalid chart!\n\n' + (Song.lastLoadError != null ? Song.lastLoadError : ''), 0, null, null, false, 'OK', null));
					instPlaying = -1;
					return;
				}
				var songKey:String = Paths.formatToSongPath(PlayState.SONG.song);
				var instAssetKey = (songKey == 'floyd')
					? ('secret_song/songs/floyd/Inst.' + Paths.SOUND_EXT)
					: ('songs/' + songKey + '/Inst.' + Paths.SOUND_EXT);
				var voicesAssetKey = (songKey == 'floyd')
					? ('secret_song/songs/floyd/Voices.' + Paths.SOUND_EXT)
					: ('songs/' + songKey + '/Voices.' + Paths.SOUND_EXT);
				if (!Paths.fileExists(instAssetKey, openfl.utils.AssetType.SOUND)) {
					Paths.menuSfx('cancelMenu');
					openSubState(new Prompt('Missing song audio (Inst)!\n\n' + instAssetKey, 0, null, null, false, 'OK', null));
					instPlaying = -1;
					return;
				}
				if (PlayState.SONG.needsVoices && !Paths.fileExists(voicesAssetKey, openfl.utils.AssetType.SOUND)) {
					Paths.menuSfx('cancelMenu');
					openSubState(new Prompt('Missing song audio (Voices)!\n\n' + voicesAssetKey, 0, null, null, false, 'OK', null));
					instPlaying = -1;
					return;
				}

				try {
					if (PlayState.SONG.needsVoices)
						vocals = new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song));
					else
						vocals = new FlxSound();

					FlxG.sound.list.add(vocals);
					FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0);
				} catch (e:Dynamic) {
					Paths.menuSfx('cancelMenu');
					openSubState(new Prompt('Failed to start preview audio!\n\n' + Std.string(e), 0, null, null, false, 'OK', null));
					instPlaying = -1;
					return;
				}
				vocals.play();
				vocals.persist = true;
				vocals.looped = true;
				vocals.volume = 0;
				// Fade in
				FlxTween.tween(FlxG.sound.music, {volume: 0.7}, 0.5);
				FlxTween.tween(vocals, {volume: 0.7}, 0.5);
				instPlaying = curSelected;
				#else
				// Fallback path without PRELOAD_ALL
				var songLower:String = Paths.formatToSongPath(songs[curSelected].songName);
				var startPreviewSpace = function() {
					destroyFreeplayVocals();
					Paths.currentModDirectory = songs[curSelected].folder;
					var instKey:String = 'songs/' + songLower + '/Inst.' + Paths.SOUND_EXT;
					if (Paths.fileExists(instKey, SOUND)) {
						FlxG.sound.playMusic(Paths.inst(songLower), 0);
					} else {
						trace('[Freeplay] Missing Inst for ' + songLower + ' at ' + instKey + ', skipping preview');
						instPlaying = -1; // allow future attempts when selection changes
						return; // bail out early; no music to preview
					}
					var voicesKey:String = 'songs/' + songLower + '/Voices.' + Paths.SOUND_EXT;
					if (Paths.fileExists(voicesKey, SOUND)) {
						vocals = new FlxSound().loadEmbedded(Paths.voices(songLower));
						FlxG.sound.list.add(vocals);
						vocals.looped = true;
						vocals.volume = 0;
						vocals.play();
					}
					FlxTween.tween(FlxG.sound.music, {volume: 0.7}, 0.5);
					if (vocals != null) FlxTween.tween(vocals, {volume: 0.7}, 0.5);
					instPlaying = curSelected;
				};
				if(FlxG.sound.music != null && FlxG.sound.music.playing) {
					FlxTween.tween(FlxG.sound.music, {volume: 0}, 0.25, { onComplete: function(_) startPreviewSpace() });
				} else {
					startPreviewSpace();
				}
				#end
			}
		}
		
		if (accepted)
		{
			persistentUpdate = false;
			var songLowercase:String = Paths.formatToSongPath(songs[curSelected].songName);
			var poop:String = Highscore.formatSong(songLowercase, curDifficulty);
			/*#if MODS_ALLOWED
			if(!sys.FileSystem.exists(Paths.modsJson(songLowercase + '/' + poop)) && !sys.FileSystem.exists(Paths.json(songLowercase + '/' + poop))) {
			#else
			if(!OpenFlAssets.exists(Paths.json(songLowercase + '/' + poop))) {
			#end
				poop = songLowercase;
				curDifficulty = 1;
				trace('Couldnt find file');
			}*/
			trace(poop);

			PlayState.curFolder = songLowercase; //Joltia Engine: Data folder
			PlayState.SONG = Song.loadFromJson(poop, songLowercase);
			if (PlayState.SONG == null) {
				persistentUpdate = true;
				Paths.menuSfx('cancelMenu');
				openSubState(new Prompt('Missing/invalid chart!\n\n' + (Song.lastLoadError != null ? Song.lastLoadError : ''), 0, null, null, false, 'OK', null));
				return;
			}
			PlayState.isStoryMode = false;
			PlayState.storyDifficulty = curDifficulty;

			trace('CURRENT WEEK: ' + WeekData.getWeekFileName());
			if(colorTween != null) {
				colorTween.cancel();
			}
			
			if (FlxG.keys.pressed.SHIFT){
				LoadingState.loadAndSwitchState(new ChartingState());
			}else{
				LoadingState.loadAndSwitchState(new PlayState());
			}

			FlxG.sound.music.volume = 0;
			Paths.menuSfx('scrollMenu'); //
			destroyFreeplayVocals();
		}
		
		if(controls.RESET)
		{
			persistentUpdate = false;
			openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
			Paths.menuSfx('scrollMenu');
		}
		super.update(elapsed);
	}

	private function animateSongPressed():Void {
		// Animate the arrow sprites and make them light up (color change)
		var highlightColor = FlxColor.YELLOW;
		var normalColor = FlxColor.WHITE;
		if (songLeftArrow != null) {
			FlxTween.cancelTweensOf(songLeftArrow.scale);
			songLeftArrow.scale.set(0.7, 0.7);
			songLeftArrow.color = highlightColor;
			FlxTween.tween(songLeftArrow.scale, {x: 1, y: 1}, 0.2, {
				ease: FlxEase.elasticOut,
				onComplete: function(_) songLeftArrow.color = normalColor
			});
		}
		if (songRightArrow != null) {
			FlxTween.cancelTweensOf(songRightArrow.scale);
			songRightArrow.scale.set(0.7, 0.7);
			songRightArrow.color = highlightColor;
			FlxTween.tween(songRightArrow.scale, {x: 1, y: 1}, 0.2, {
				ease: FlxEase.elasticOut,
				onComplete: function(_) songRightArrow.color = normalColor
			});
		}
	}

	private function animateDiffArrow(arrow:FlxText):Void {
		// Animate the difficulty arrow to look pressed
		if (arrow != null) {
			// Quick scale down and back up
			FlxTween.cancelTweensOf(arrow.scale);
			arrow.scale.set(0.85, 0.85);
			FlxTween.tween(arrow.scale, {x: 1, y: 1}, 0.15, {ease: FlxEase.backOut});
		}
	}

	public static function destroyFreeplayVocals() {
		if(vocals != null) {
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;
	}

	function loadSongProperties(songName:String):Void {
		// Clear previous properties
		currentSongProperties.clear();
		propertyEffectsActive = false;
		
		// Load properties file from song's data folder (no extension)
		var songLower:String = Paths.formatToSongPath(songName);
		var propertiesPath:String = 'data/' + songLower + '/properties';
		
		try {
			if (Paths.fileExists(propertiesPath, TEXT)) {
				var raw:String = Paths.getTextFromFile(propertiesPath);
				if (raw != null && raw.length > 0) {
					// Parse line by line: key=value or key:value format
					var lines:Array<String> = raw.split('\n');
					for (line in lines) {
						line = StringTools.trim(line);
						
						// Skip empty lines and comments
						if (line.length == 0 || line.startsWith('#') || line.startsWith('//')) continue;
						
						// Parse key-value pairs (support both = and :)
						var separator:String = '';
						if (line.indexOf('=') != -1) separator = '=';
						else if (line.indexOf(':') != -1) separator = ':';
						
						if (separator != '') {
							var parts:Array<String> = line.split(separator);
							if (parts.length >= 2) {
								var key:String = StringTools.trim(parts[0]).toLowerCase();
								var value:String = StringTools.trim(parts.slice(1).join(separator)); // Rejoin in case value contains separator
								currentSongProperties.set(key, value);
							}
						}
					}
					propertyEffectsActive = true;
					trace('Loaded properties for ' + songName + ': ' + currentSongProperties);
				}
			}
		} catch(e:Dynamic) {
			trace('Error loading properties for ' + songName + ': ' + e);
		}
	}
	
	function applySongEffects():Void {
		if (!propertyEffectsActive) return;
		
		// Apply visual effects based on loaded properties
		
		// Helper function to check if an effect is enabled
		function isEffectEnabled(effectName:String):Bool {
			var enableKey = 'enable_' + effectName;
			if (currentSongProperties.exists(enableKey)) {
				var val = currentSongProperties.get(enableKey);
				return val == 'true' || val == '1' || val == 'yes';
			}
			// If no enable key exists, effect is enabled by default
			return true;
		}
		
		// Background color override
		if (isEffectEnabled('bg_color') && (currentSongProperties.exists('bg_color') || currentSongProperties.exists('bgcolor'))) {
			var colorStr:String = currentSongProperties.get('bg_color');
			if (colorStr == null) colorStr = currentSongProperties.get('bgcolor');
			
			if (colorStr != null && colorStr.length > 0) {
				try {
					var color:FlxColor = FlxColor.fromString(colorStr);
					if (bg != null) {
						intendedColor = color;
						if(colorTween != null) colorTween.cancel();
						colorTween = FlxTween.color(bg, 0.8, bg.color, intendedColor);
					}
				} catch(e:Dynamic) {
					trace('Invalid bg_color: ' + colorStr);
				}
			}
		}
		
		// Disc rotation speed
		if (isEffectEnabled('disc_speed') && (currentSongProperties.exists('disc_speed') || currentSongProperties.exists('discspeed'))) {
			var speedStr:String = currentSongProperties.get('disc_speed');
			if (speedStr == null) speedStr = currentSongProperties.get('discspeed');
			
			var speed:Null<Float> = Std.parseFloat(speedStr);
			if (speed != null && !Math.isNaN(speed)) {
				discTargetRotationSpeed = speed;
			}
		}
		
		// Song display color
		if (isEffectEnabled('text_color') && (currentSongProperties.exists('text_color') || currentSongProperties.exists('textcolor'))) {
			var colorStr:String = currentSongProperties.get('text_color');
			if (colorStr == null) colorStr = currentSongProperties.get('textcolor');
			
			if (colorStr != null && colorStr.length > 0) {
				try {
					var color:FlxColor = FlxColor.fromString(colorStr);
					if (currentSongDisplay != null) {
						currentSongDisplay.color = color;
						if (songLeftArrow != null) songLeftArrow.color = color;
						if (songRightArrow != null) songRightArrow.color = color;
					}
				} catch(e:Dynamic) {
					trace('Invalid text_color: ' + colorStr);
				}
			}
		} else {
			// Reset to white if no color specified or disabled
			if (currentSongDisplay != null) currentSongDisplay.color = FlxColor.WHITE;
			if (songLeftArrow != null) songLeftArrow.color = FlxColor.WHITE;
			if (songRightArrow != null) songRightArrow.color = FlxColor.WHITE;
		}
		
		// Week title color
		if (isEffectEnabled('week_color') && (currentSongProperties.exists('week_color') || currentSongProperties.exists('weekcolor'))) {
			var colorStr:String = currentSongProperties.get('week_color');
			if (colorStr == null) colorStr = currentSongProperties.get('weekcolor');
			
			if (colorStr != null && colorStr.length > 0) {
				try {
					var color:FlxColor = FlxColor.fromString(colorStr);
					if (weekTitle != null) {
						weekTitle.color = color;
					}
				} catch(e:Dynamic) {
					trace('Invalid week_color: ' + colorStr);
				}
			}
		}
		
		// Custom effect: pulsing animation
		if (isEffectEnabled('pulse') && currentSongProperties.exists('pulse') && currentSongProperties.get('pulse') == 'true') {
			if (currentSongDisplay != null) {
				FlxTween.cancelTweensOf(currentSongDisplay.scale);
				FlxTween.tween(currentSongDisplay.scale, {x: 1.05, y: 1.05}, 0.6, {
					type: PINGPONG,
					ease: FlxEase.sineInOut
				});
			}
		} else {
			// Stop pulsing if disabled
			if (currentSongDisplay != null) {
				FlxTween.cancelTweensOf(currentSongDisplay.scale);
				currentSongDisplay.scale.set(1, 1);
			}
		}
	}

	function changeDiff(change:Int = 0)
	{
		curDifficulty += change;

		if (curDifficulty < 0)
			curDifficulty = CoolUtil.difficulties.length-1;
		if (curDifficulty >= CoolUtil.difficulties.length)
			curDifficulty = 0;

		lastDifficultyName = CoolUtil.difficulties[curDifficulty];

		   #if !switch
		   if (songs != null && songs.length > 0 && curSelected >= 0 && curSelected < songs.length && songs[curSelected] != null) {
			   intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
			   intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		   }
		   #end

		PlayState.storyDifficulty = curDifficulty;
		
		// Update difficulty text with color based on difficulty
		var diffStr = CoolUtil.difficultyString().toUpperCase();
		diffText.text = diffStr;
		
		// Set color based on difficulty name
		if(diffStr.toLowerCase().contains('easy')) {
			diffText.color = FlxColor.LIME; // Green for easy
		} else if(diffStr.toLowerCase().contains('hard')) {
			diffText.color = FlxColor.RED; // Red for hard
		} else {
			diffText.color = FlxColor.YELLOW; // Yellow for normal/default
		}
		
	// Add bounce animation to all three as a group
	FlxTween.cancelTweensOf(diffText.scale);
	FlxTween.cancelTweensOf(diffUpArrow.scale);
	FlxTween.cancelTweensOf(diffDownArrow.scale);
	diffText.scale.set(1.2, 1.2);
	diffUpArrow.scale.set(1.2, 1.2);
	diffDownArrow.scale.set(1.2, 1.2);
	FlxTween.tween(diffText.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.elasticOut});
	FlxTween.tween(diffUpArrow.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.elasticOut});
	FlxTween.tween(diffDownArrow.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.elasticOut});
		
		positionHighscore();
	}

function changeSelection(change:Int = 0, playSound:Bool = true)
{
	// Move difficulty group as a single object
	if (diffUpArrow != null && diffText != null && diffDownArrow != null) {
		var baseX = 30; // match creation
		var baseY = 350;
		var groupOffset = 0;
		diffUpArrow.x = baseX + groupOffset;
		diffText.x = baseX + groupOffset;
		diffDownArrow.x = baseX + groupOffset;
		diffUpArrow.y = baseY;
		diffText.y = baseY + 20;
		diffDownArrow.y = baseY + 45;
	}
	{
		if(playSound) Paths.menuSfx('scrollMenu', 0.4);

		curSelected += change;

		if (curSelected < 0)
			curSelected = songs.length - 1;
		if (curSelected >= songs.length)
			curSelected = 0;
		
		// Move disc out and swap based on scroll direction
		if(change != 0) {
			// If already moving, skip the center snap and just update the direction
			if(discMoveActive && !discMoveOut) {
				// Disc is coming in - interrupt and send it back out in new direction
				discMoveOut = true;
				discMoveT = 0;
				discMoveStartX = discX; // start from current position
				if(change > 0) {
					discMoveEndX = 800; // move to right
				} else {
					discMoveEndX = -800; // move to left
				}
				discTargetX = discMoveEndX;
				discSwapping = true;
				discSwapTimer = discMoveDuration * (1 - discMoveT / Math.max(0.0001, discMoveDuration)); // Remaining time
				pendingDiscChange = change;
			} else if(discMoveActive && discMoveOut) {
				// Already moving out - just update the target and swap
				if(change > 0) {
					discMoveEndX = 800;
				} else {
					discMoveEndX = -800;
				}
				discTargetX = discMoveEndX;
				pendingDiscChange = change; // Update pending change
			} else {
				// Start fresh ease-in move outwards
				if(change > 0) {
					discMoveEndX = 800; // move to right
				} else {
					discMoveEndX = -800; // move to left
				}
				discTargetX = discMoveEndX; // for swap readiness check
				discMoveStartX = 0;
				discMoveT = 0;
				discMoveDuration = 0.5;
				discMoveOut = true;
				discMoveActive = true;
				// Set up disc swap
				discSwapping = true;
				discSwapTimer = discMoveDuration; // Wait for move-out to finish
				pendingDiscChange = change;
			}
		} else {
			// Initial load - just load the disc
			loadDiscForSong(curSelected);
			discTargetX = 0;
			discX = 0;
			songListTargetX = 0;
			songListX = 0;
		}
			
		   var newColor:Int = intendedColor;
		   if (songs != null && songs.length > 0 && curSelected >= 0 && curSelected < songs.length && songs[curSelected] != null) {
			   newColor = songs[curSelected].color;
		   }
		   if(newColor != intendedColor) {
			   if(colorTween != null) {
				   colorTween.cancel();
			   }
			   intendedColor = newColor;
			   colorTween = FlxTween.color(bg, 1, bg.color, intendedColor, {
				   onComplete: function(twn:FlxTween) {
					   colorTween = null;
				   }
			   });
		   }

		// selector.y = (70 * curSelected) + 30;

		   #if !switch
		   if (songs != null && songs.length > 0 && curSelected >= 0 && curSelected < songs.length && songs[curSelected] != null) {
			   intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
			   intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		   }
		   #end
		
		// Week title is now controlled by Q/E keys, not by song selection
		
		   // Update current song display
		   if(currentSongDisplay != null && songs != null && songs.length > 0 && curSelected >= 0 && curSelected < songs.length && songs[curSelected] != null) {
			   currentSongDisplay.text = songs[curSelected].songName;
			   // Position left and right arrows around the song name
			   // Need to measure the actual text width
			   currentSongDisplay.fieldWidth = 0; // Auto-size to text
			   var displayWidth = currentSongDisplay.textField.width;
			   var arrowOffset = 5; // Always 5 pixels from text box
			   var leftArrowWidth = songLeftArrow != null ? songLeftArrow.width : 0;
			   var rightArrowWidth = songRightArrow != null ? songRightArrow.width : 0;
			   var totalWidth = leftArrowWidth + arrowOffset + displayWidth + arrowOffset + rightArrowWidth;
			   var groupStartX = (FlxG.width - totalWidth) / 2 + 30;
			   if (songLeftArrow != null) {
				   songLeftArrow.x = groupStartX;
				   songLeftArrow.y = currentSongDisplay.y + 4;
			   }
			   currentSongDisplay.x = groupStartX + leftArrowWidth + arrowOffset;
			   if (songRightArrow != null) {
				   songRightArrow.x = currentSongDisplay.x + displayWidth + arrowOffset;
				   songRightArrow.y = currentSongDisplay.y + 4;
			   }
		}
		
		// Update credits text from song's data folder
		if (creditsText != null) {
			var songLower:String = Paths.formatToSongPath(songs[curSelected].songName);
			var display:String = 'By: Unknown Artist';
			try {
				// Global mapping file: assets/preload/data/Song credits.txt
				var creator:String = null;
				try {
					var globalRaw:String = Paths.getTextFromFile('data/Song credits.txt');
					if (globalRaw != null) {
						var suffix:String = '-' + songLower;
						for (l in globalRaw.split('\n')) {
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
				} catch(e0:Dynamic) {
					creator = null;
				}
				if (creator != null && creator.length > 0) {
					display = 'By: ' + creator;
				} else {
				var candidates:Array<String> = [
					// Simplest: assets/preload/data/<song>.txt
					'data/' + songLower + '.txt',
					// Fallbacks
					'data/Song credits/' + songLower + '.txt',
					'data/' + songLower + '/Song credits.txt',
					'data/credits/' + songLower + '.txt',
					'data/' + songLower + '/credits.txt'
				];
				for (p in candidates) {
					var raw:String = null;
					try {
						raw = Paths.getTextFromFile(p);
					} catch(e2:Dynamic) {
						raw = null;
					}
					if (raw == null) continue;
					var trimmed = StringTools.trim(raw);
					if (trimmed.length > 0) {
						display = 'By: ' + trimmed;
						break;
					}
				}
				}
			} catch(e:Dynamic) {
				// ignore read errors, keep fallback
			}
			creditsText.text = display;
		}
		
		// Load and apply song-specific properties and effects
		loadSongProperties(songs[curSelected].songName);
		applySongEffects();

		var bullShit:Int = 0;

		for (i in 0...iconArray.length)
		{
			// No icons anymore
			if(iconArray[i] != null) {
				iconArray[i].visible = false;
			}
		}

		if(trackListGroup != null) {
			var baseY:Int = 85; // keep in sync with create()
			var spacing:Int = 44;
			for (txt in trackListGroup.members)
			{
				if(txt == null) continue;
				txt.alpha = 0.6;
				txt.x = 35;
				txt.y = baseY + (txt.ID * spacing);
				if (txt.ID == curSelected)
				{
					txt.alpha = 1;
				}
				bullShit++;
			}
		}
		
		Paths.currentModDirectory = songs[curSelected].folder;
		PlayState.storyWeek = songs[curSelected].week;
		// Update week title based on current filter
		if (weekTitle != null) {
			if (curWeek == -1) weekTitle.text = 'All Weeks';
			else weekTitle.text = 'Week ' + (curWeek + 1);
		}
		CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
		var diffStr:String = WeekData.getCurrentWeek().difficulties;
		if(diffStr != null) diffStr = diffStr.trim(); //Fuck you HTML5

		if(diffStr != null && diffStr.length > 0)
		{
			var diffs:Array<String> = diffStr.split(',');
			var i:Int = diffs.length - 1;
			while (i > 0)
			{
				if(diffs[i] != null)
				{
					diffs[i] = diffs[i].trim();
					if(diffs[i].length < 1) diffs.remove(diffs[i]);
				}
				--i;
			}

			if(diffs.length > 0 && diffs[0].length > 0)
			{
				CoolUtil.difficulties = diffs;
			}
		}
		
		if(CoolUtil.difficulties.contains(CoolUtil.defaultDifficulty))
		{
			curDifficulty = Math.round(Math.max(0, CoolUtil.defaultDifficulties.indexOf(CoolUtil.defaultDifficulty)));
		}
		else
		{
			curDifficulty = 0;
		}

		var newPos:Int = CoolUtil.difficulties.indexOf(lastDifficultyName);
		//trace('Pos of ' + lastDifficultyName + ' is ' + newPos);
		if(newPos > -1)
		{
			curDifficulty = newPos;
		}
		
		// Auto-play selected song preview with fade transition (no PRELOAD_ALL required)
		if(change != 0 && instPlaying != curSelected)
		{
			var songLower:String = Paths.formatToSongPath(songs[curSelected].songName);
			var startPreview = function() {
				destroyFreeplayVocals();
				Paths.currentModDirectory = songs[curSelected].folder;
				// Start music at volume 0 then fade in
				FlxG.sound.playMusic(Paths.inst(songLower), 0);
				// Try to load voices if present
				var voicesKey:String = 'songs/' + songLower + '/Voices.' + Paths.SOUND_EXT;
				if (Paths.fileExists(voicesKey, SOUND)) {
					vocals = new FlxSound().loadEmbedded(Paths.voices(songLower));
					FlxG.sound.list.add(vocals);
					vocals.looped = true;
					vocals.volume = 0;
					vocals.play();
				}
				// Fade in
				FlxTween.tween(FlxG.sound.music, {volume: 0.7}, 0.5);
				if (vocals != null) FlxTween.tween(vocals, {volume: 0.7}, 0.5);
				instPlaying = curSelected;
			};

			// Fade out current music if any, then start preview
			if(FlxG.sound.music != null && FlxG.sound.music.playing) {
				FlxTween.tween(FlxG.sound.music, {volume: 0}, 0.25, { onComplete: function(_) startPreview() });
			} else {
				startPreview();
			}
		}
	}
}
// Build list of distinct weeks from allSongs, with -1 representing All Weeks
private function buildDistinctWeeks():Void {
		distinctWeeks = [];
		var weeksOnly:Array<Int> = [];
		for (s in allSongs) {
			if (weeksOnly.indexOf(s.week) == -1) weeksOnly.push(s.week);
		}
		weeksOnly.sort(function(a:Int, b:Int) return a - b);
		distinctWeeks.push(-1);
		for (w in weeksOnly) distinctWeeks.push(w);
		curWeekIndex = 0;
		curWeek = -1;
	}

	// Rebuild the visible song list based on current week filter
	private function rebuildTrackList():Void {
		var prevName:String = (songs != null && songs.length > 0 && curSelected >= 0 && curSelected < songs.length) ? songs[curSelected].songName : null;
		songs = [];
		if (curWeek == -1) {
			for (s in allSongs) songs.push(s);
		} else {
			for (s in allSongs) if (s.week == curWeek) songs.push(s);
		}
		// Rebuild UI entries
		if (trackListGroup != null) {
			trackListGroup.clear();
			var baseY:Int = 85;
			var spacing:Int = 48;
			for (i in 0...songs.length) {
				var txt = new FlxText(35, baseY + i * spacing, 230, "- " + songs[i].songName, 24);
				txt.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, LEFT);
				txt.setBorderStyle(OUTLINE, FlxColor.BLACK, 2);
				txt.ID = i;
				txt.alpha = 0; // Start invisible, will fade in during transition
				trackListGroup.add(txt);
			}
		}
		// Restore selection by name if possible
		var newIndex:Int = 0;
		if (prevName != null) {
			for (i in 0...songs.length) if (songs[i].songName == prevName) { newIndex = i; break; }
		}
		curSelected = (songs.length > 0) ? FlxMath.wrap(newIndex, 0, songs.length-1) : 0;
		// Update week title
		if (weekTitle != null) weekTitle.text = (curWeek == -1) ? 'All Weeks' : ('Week ' + (curWeek + 1));
		// Reset preview so next selection change can start fresh
		instPlaying = -1;
		// Refresh selection visuals and colors
		changeSelection(0, false);
	}

	// Cycle through available weeks including All Weeks
	private function changeWeek(change:Int = 0):Void {
		if (distinctWeeks == null || distinctWeeks.length == 0) buildDistinctWeeks();
		
		// Prevent spam - lock during transition
		weekTransitionActive = true;
		
		// Determine slide direction
		var slideDirection:Int = change > 0 ? 1 : -1;
		var slideDistance:Float = FlxG.width * 1.2;
		
		// Base durations - elements move together with slight speed variations
		var baseDuration:Float = 0.5;
		var durationVariation:Float = 0.1; // +/- variation for different elements
		
		// Fade out and slide track list items (fastest)
		if (trackListGroup != null) {
			for (i in 0...trackListGroup.members.length) {
				var txt = trackListGroup.members[i];
				if (txt != null) {
					var origX = txt.x;
					var itemDuration = baseDuration + (Math.random() * durationVariation * 0.5); // Slightly faster
					FlxTween.tween(txt, {x: txt.x - (slideDistance * slideDirection), alpha: 0}, itemDuration, {
						ease: FlxEase.sineIn,
						onComplete: function(twn:FlxTween) {
							txt.x = origX; // Reset for slide in
						}
					});
				}
			}
		}
		
		// Slide UI elements out (with speed variations)
		var elementsToSlide:Array<{elem:FlxSprite, origX:Float}> = [];
		var maxDuration:Float = baseDuration; // Track longest duration for timer
		
		if (trackListBG != null) {
			elementsToSlide.push({elem: trackListBG, origX: trackListBG.x});
			var dur = baseDuration + (Math.random() * durationVariation);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(trackListBG, {x: trackListBG.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		if (trackListTitle != null) {
			elementsToSlide.push({elem: trackListTitle, origX: trackListTitle.x});
			var dur = baseDuration + (Math.random() * durationVariation);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(trackListTitle, {x: trackListTitle.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		if (trackListSeparator != null) {
			elementsToSlide.push({elem: trackListSeparator, origX: trackListSeparator.x});
			var dur = baseDuration + (Math.random() * durationVariation);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(trackListSeparator, {x: trackListSeparator.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		if (trackListArrow != null) {
			elementsToSlide.push({elem: trackListArrow, origX: trackListArrow.x});
			var dur = baseDuration + (Math.random() * durationVariation);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(trackListArrow, {x: trackListArrow.x - (slideDistance * slideDirection), alpha: 0}, dur, {
				ease: FlxEase.sineIn,
				onComplete: function(twn:FlxTween) {
					trackListArrow.x = elementsToSlide[elementsToSlide.length - 1].origX; // Reset position
				}
			});
		}
		
			   // Move and fade difficulty group as a single object
			   if (diffUpArrow != null && diffText != null && diffDownArrow != null) {
				   var dur = baseDuration + (Math.random() * durationVariation);
				   if (dur > maxDuration) maxDuration = dur;
				   var targetX = diffUpArrow.x - (slideDistance * slideDirection);
				   FlxTween.tween(diffUpArrow, {x: targetX, alpha: 0}, dur, {ease: FlxEase.sineIn});
				   FlxTween.tween(diffText, {x: targetX, alpha: 0}, dur, {ease: FlxEase.sineIn});
				   FlxTween.tween(diffDownArrow, {x: targetX, alpha: 0}, dur, {ease: FlxEase.sineIn});
			   }
		
		   if (weekTitle != null) {
			   elementsToSlide.push({elem: weekTitle, origX: weekTitle.x});
			   var dur = baseDuration + (Math.random() * durationVariation);
			   if (dur > maxDuration) maxDuration = dur;
			   FlxTween.tween(weekTitle, {x: weekTitle.x - (slideDistance * slideDirection)}, dur, {
				   ease: FlxEase.sineIn
			   });
		   }
		
		// Add more visual elements to slide
		// Disc (medium-fast speed)
		var discOrigX:Float = 0;
		if (disc != null) {
			discOrigX = disc.x;
			var dur = baseDuration + (Math.random() * durationVariation * 0.7);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(disc, {x: disc.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		// Jukebox (medium speed)
		var jukeboxOrigX:Float = 0;
		if (jukebox != null) {
			jukeboxOrigX = jukebox.x;
			var dur = baseDuration + (Math.random() * durationVariation * 0.8);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(jukebox, {x: jukebox.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		// Song display and arrows (fast)
		var songDisplayOrigX:Float = 0;
		var leftArrowOrigX:Float = 0;
		var rightArrowOrigX:Float = 0;
		if (currentSongDisplay != null) {
			songDisplayOrigX = currentSongDisplay.x;
			var dur = baseDuration + (Math.random() * durationVariation * 0.3);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(currentSongDisplay, {x: currentSongDisplay.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		if (songLeftArrow != null) {
			leftArrowOrigX = songLeftArrow.x;
			var dur = baseDuration + (Math.random() * durationVariation * 0.3);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(songLeftArrow, {x: songLeftArrow.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		if (songRightArrow != null) {
			rightArrowOrigX = songRightArrow.x;
			var dur = baseDuration + (Math.random() * durationVariation * 0.3);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(songRightArrow, {x: songRightArrow.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		// Credits text (fast)
		var creditsOrigX:Float = creditsText != null ? creditsText.x : 0;
		if (creditsText != null) {
			var dur = baseDuration + (Math.random() * durationVariation * 0.4);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(creditsText, {x: creditsText.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}

		// Freeplay title (medium speed)
		var freeplayTitleOrigX:Float = freeplayTitle != null ? freeplayTitle.x : 0;
		if (freeplayTitle != null) {
			var dur = baseDuration + (Math.random() * durationVariation * 0.6);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(freeplayTitle, {x: freeplayTitle.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}

		// Week switch hint text (fast)
		var weekSwitchOrigX:Float = weekSwitchText != null ? weekSwitchText.x : 0;
		if (weekSwitchText != null) {
			var dur = baseDuration + (Math.random() * durationVariation * 0.2);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(weekSwitchText, {x: weekSwitchText.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}

		// Score text (medium-fast)
		var scoreTextOrigX:Float = scoreText != null ? scoreText.x : 0;
		var scoreBGOrigX:Float = scoreBG != null ? scoreBG.x : 0;
		if (scoreText != null) {
			var dur = baseDuration + (Math.random() * durationVariation * 0.5);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(scoreText, {x: scoreText.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		if (scoreBG != null) {
			var dur = baseDuration + (Math.random() * durationVariation * 0.5);
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(scoreBG, {x: scoreBG.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		// Background slides out (slowest)
		var bgOrigX:Float = 0;
		if (bgRoom != null) {
			bgOrigX = bgRoom.x;
			var dur = baseDuration + durationVariation; // Longest duration
			if (dur > maxDuration) maxDuration = dur;
			FlxTween.tween(bgRoom, {x: bgRoom.x - (slideDistance * slideDirection)}, dur, {
				ease: FlxEase.sineIn
			});
		}
		
		// After slide out completes
		new FlxTimer().start(maxDuration + 0.05, function(tmr:FlxTimer) {
			// Update week
			curWeekIndex += change;
			if (curWeekIndex < 0) curWeekIndex = distinctWeeks.length - 1;
			if (curWeekIndex >= distinctWeeks.length) curWeekIndex = 0;
			curWeek = distinctWeeks[curWeekIndex];
			
			// Load new background image for the week
			if (bgRoom != null) {
				var weekNum:Int = curWeek + 1; // Week number (1-based)
				var weekBgPath:String = 'mainmenu/Freeplay_assets/week_backgrounds/week' + weekNum;
				
				// Try to load week-specific background
				if (curWeek == -1) {
					// All Weeks - use default background
					if (Paths.fileExists('images/mainmenu/Freeplay_assets/CharBG.png', IMAGE)) {
						bgRoom.loadGraphic(Paths.image('mainmenu/Freeplay_assets/CharBG'));
					}
				} else if (Paths.fileExists('images/' + weekBgPath + '.png', IMAGE)) {
					bgRoom.loadGraphic(Paths.image(weekBgPath));
				} else {
					// Fallback to default
					if (Paths.fileExists('images/mainmenu/Freeplay_assets/CharBG.png', IMAGE)) {
						bgRoom.loadGraphic(Paths.image('mainmenu/Freeplay_assets/CharBG'));
					}
				}
				bgRoom.screenCenter();
			}
			
			rebuildTrackList();
			
			// Position elements off-screen on opposite side for slide in
			for (data in elementsToSlide) {
				data.elem.x = data.origX + (slideDistance * slideDirection);
			}
			
			if (bgRoom != null) {
				bgRoom.x = bgOrigX + (slideDistance * slideDirection);
			}
			
			// Position additional visual elements off-screen
			if (disc != null) {
				disc.x = discOrigX + (slideDistance * slideDirection);
			}
			if (jukebox != null) {
				jukebox.x = jukeboxOrigX + (slideDistance * slideDirection);
			}
			if (currentSongDisplay != null) {
				currentSongDisplay.x = songDisplayOrigX + (slideDistance * slideDirection);
			}
			if (songLeftArrow != null) {
				songLeftArrow.x = leftArrowOrigX + (slideDistance * slideDirection);
			}
			if (songRightArrow != null) {
				songRightArrow.x = rightArrowOrigX + (slideDistance * slideDirection);
			}
			if (creditsText != null) {
				creditsText.x = creditsOrigX + (slideDistance * slideDirection);
			}
			if (freeplayTitle != null) {
				freeplayTitle.x = freeplayTitleOrigX + (slideDistance * slideDirection);
			}
			if (weekSwitchText != null) {
				weekSwitchText.x = weekSwitchOrigX + (slideDistance * slideDirection);
			}
			if (scoreText != null) {
				scoreText.x = scoreTextOrigX + (slideDistance * slideDirection);
			}
			if (scoreBG != null) {
				scoreBG.x = scoreBGOrigX + (slideDistance * slideDirection);
			}
			
			// Position track list items off-screen and invisible
			if (trackListGroup != null) {
				var baseY:Int = 85;
				var spacing:Int = 44;
				for (txt in trackListGroup.members) {
					if (txt != null) {
						txt.x = 35 + (slideDistance * slideDirection);
						txt.y = baseY + (txt.ID * spacing);
						txt.alpha = 0; // Start invisible
					}
				}
			}
			
			// Slide everything back in (with speed variations, reverse order)
			var maxSlideInDur:Float = baseDuration + 0.2; // Slightly longer for slide in
			
			// Background slides in first (slowest)
			if (bgRoom != null) {
				FlxTween.tween(bgRoom, {x: bgOrigX}, maxSlideInDur, {
					ease: FlxEase.sineOut
				});
			}
			
			// UI elements slide in
			for (data in elementsToSlide) {
				var dur = baseDuration + 0.1 + (Math.random() * durationVariation);
				FlxTween.tween(data.elem, {x: data.origX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Slide in all additional visual elements with varied speeds
			// Disc (medium-fast)
			if (disc != null) {
				var dur = baseDuration + 0.1 + (Math.random() * durationVariation * 0.7);
				FlxTween.tween(disc, {x: discOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Jukebox (medium)
			if (jukebox != null) {
				var dur = baseDuration + 0.1 + (Math.random() * durationVariation * 0.8);
				FlxTween.tween(jukebox, {x: jukeboxOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Song display and arrows (fast)
			if (currentSongDisplay != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.3);
				FlxTween.tween(currentSongDisplay, {x: songDisplayOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			if (songLeftArrow != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.3);
				FlxTween.tween(songLeftArrow, {x: leftArrowOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			if (songRightArrow != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.3);
				FlxTween.tween(songRightArrow, {x: rightArrowOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Credits text (fast)
			if (creditsText != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.4);
				FlxTween.tween(creditsText, {x: creditsOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Freeplay title (medium)
			if (freeplayTitle != null) {
				var dur = baseDuration + 0.1 + (Math.random() * durationVariation * 0.6);
				FlxTween.tween(freeplayTitle, {x: freeplayTitleOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Week switch hint (fast)
			if (weekSwitchText != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.2);
				FlxTween.tween(weekSwitchText, {x: weekSwitchOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Score text (medium-fast)
			if (scoreText != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.5);
				FlxTween.tween(scoreText, {x: scoreTextOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			if (scoreBG != null) {
				var dur = baseDuration + (Math.random() * durationVariation * 0.5);
				FlxTween.tween(scoreBG, {x: scoreBGOrigX}, dur, {
					ease: FlxEase.sineOut
				});
			}
			
			// Track list items slide in with the screen (move x, fade in)
			var maxTrackListDur:Float = 0;
			if (trackListGroup != null) {
				for (txt in trackListGroup.members) {
					if (txt != null) {
						txt.x = 35 + (slideDistance * slideDirection); // Start off-screen
						var dur = baseDuration + (Math.random() * durationVariation * 0.5);
						if (dur > maxTrackListDur) maxTrackListDur = dur;
						FlxTween.tween(txt, {x: 35, alpha: (txt.ID == curSelected ? 1 : 0.6)}, dur, {
							ease: FlxEase.sineOut
						});
					}
				}
			}
			   // Track list arrow, weekSwitchText, song arrows, and difficulty group fade in after all movement is done
			   var fadeInDelay = maxTrackListDur + 1.0;
			   if (trackListArrow != null) {
				   trackListArrow.alpha = 0;
				   new FlxTimer().start(fadeInDelay, function(_) {
					   FlxTween.tween(trackListArrow, {alpha: 1}, 0.25, {
						   ease: FlxEase.sineOut
					   });
				   });
			   }
			   if (weekSwitchText != null) {
				   weekSwitchText.alpha = 0;
				   new FlxTimer().start(fadeInDelay, function(_) {
					   FlxTween.tween(weekSwitchText, {alpha: 1}, 0.25, {
						   ease: FlxEase.sineOut
					   });
				   });
			   }
			   if (songLeftArrow != null) {
				   var origX = songLeftArrow.x;
				   songLeftArrow.x = origX + (slideDistance * slideDirection);
				   new FlxTimer().start(fadeInDelay, function(_) {
					   if (songLeftArrow != null) {
						   // small pop for arrow
						   songLeftArrow.scale.set(0.9, 0.9);
						   FlxTween.tween(songLeftArrow, {x: origX}, 0.35, {ease: FlxEase.sineOut, onComplete: function(t:FlxTween) {
							   if (songLeftArrow != null) FlxTween.tween(songLeftArrow.scale, {x:1, y:1}, 0.22, {ease: FlxEase.elasticOut});
						   }});
					   }
				   });
			   }
			   if (songRightArrow != null) {
				   var origX = songRightArrow.x;
				   songRightArrow.x = origX + (slideDistance * slideDirection);
				   new FlxTimer().start(fadeInDelay, function(_) {
					   if (songRightArrow != null) {
						   songRightArrow.scale.set(0.9, 0.9);
						   FlxTween.tween(songRightArrow, {x: origX}, 0.35, {ease: FlxEase.sineOut, onComplete: function(t:FlxTween) {
							   if (songRightArrow != null) FlxTween.tween(songRightArrow.scale, {x:1, y:1}, 0.22, {ease: FlxEase.elasticOut});
						   }});
					   }
				   });
			   }
			   // Move the entire UI as one group
			   if (freeplayUIGroup == null) {
				   freeplayUIGroup = new FlxSpriteGroup();
				   // Add all UI elements to the group
				   var elems = [weekTitle, weekSwitchText, songLeftArrow, songRightArrow, currentSongDisplay, diffUpArrow, diffText, diffDownArrow, creditsText, freeplayTitle, scoreText, scoreBG, disc, jukebox];
				   for (elem in elems) if (elem != null) freeplayUIGroup.add(elem);
				   add(freeplayUIGroup);
			   }
			   var origGroupX = freeplayUIGroup.x;
			   freeplayUIGroup.x = origGroupX + (slideDistance * slideDirection);
			   FlxTween.tween(freeplayUIGroup, {x: origGroupX}, 0.35, {ease: FlxEase.sineOut});
			   // Difficulty group fade in
			   if (diffUpArrow != null && diffText != null && diffDownArrow != null) {
				   diffUpArrow.alpha = 0;
				   diffText.alpha = 0;
				   diffDownArrow.alpha = 0;
				   new FlxTimer().start(fadeInDelay, function(_) {
					   FlxTween.tween(diffUpArrow, {alpha: 1}, 0.25, {ease: FlxEase.sineOut});
					   FlxTween.tween(diffText, {alpha: 1}, 0.25, {ease: FlxEase.sineOut});
					   FlxTween.tween(diffDownArrow, {alpha: 1}, 0.25, {ease: FlxEase.sineOut});
				   });
			   }
			
			// Refresh selection
			changeSelection(0, false);
			
			// Unlock week transitions after everything finishes
			new FlxTimer().start(maxSlideInDur + 0.1, function(t:FlxTimer) {
				weekTransitionActive = false;
			});
		});
	}
	
	function loadDiscForSong(songIndex:Int) {
		if(disc == null || songIndex < 0 || songIndex >= songs.length) return;
		
		var discPath = 'mainmenu/Freeplay_assets/discs/' + songs[songIndex].songName.toLowerCase();
		if(Paths.fileExists('images/' + discPath + '.png', IMAGE)) {
			disc.loadGraphic(Paths.image(discPath));
		} else if(Paths.fileExists('images/mainmenu/Freeplay_assets/Disc.png', IMAGE)) {
			disc.loadGraphic(Paths.image('mainmenu/Freeplay_assets/Disc'));
		} else {
			disc.makeGraphic(200, 200, 0xFF660066);
		}
		disc.y = (FlxG.height / 2 - disc.height / 2); // Center vertically
	}

	private function positionHighscore() {
		scoreText.x = FlxG.width - scoreText.width - 6;

		scoreBG.scale.x = FlxG.width - scoreText.x + 6;
		scoreBG.x = FlxG.width - (scoreBG.scale.x / 2);
		// diffText is now positioned below track list box, not in scoreBG
	}
}

class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";

	public function new(song:String, week:Int, songCharacter:String, color:Int)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Paths.currentModDirectory;
		if(this.folder == null) this.folder = '';
	}
}
