package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxMath;
import flixel.util.FlxColor;
import flash.display.BitmapData;
import editors.ChartingState;
import openfl.utils.Assets as OpenFlAssets;
import openfl.utils.AssetType;

using StringTools;

typedef EventNote = {
	strumTime:Float,
	event:String,
	value1:String,
	value2:String
}

class Note extends FlxSprite
{
	static inline var SUSTAIN_THIN_SCALE:Float = 0.7;
	static inline var SUSTAIN_BODY_LENGTH_MULT:Float = 18;
	static inline var SUSTAIN_ENDCAP_LENGTH_MULT:Float = 3;
	static inline var SUSTAIN_ENDCAP_Y_OFFSET:Float = 19.5;
	static inline var SUSTAIN_PIXEL_X_OFFSET_PLAYER:Float = 30;
	static inline var SUSTAIN_PIXEL_X_OFFSET_OPPONENT:Float = SUSTAIN_PIXEL_X_OFFSET_PLAYER;
	static inline var SUSTAIN_ARROWSKIN_X_OFFSET_PLAYER:Float = 20;
	static inline var SUSTAIN_ARROWSKIN_X_OFFSET_OPPONENT:Float = SUSTAIN_ARROWSKIN_X_OFFSET_PLAYER;
	public var extraData:Map<String,Dynamic> = [];

	public var strumTime:Float = 0;
	public var mustPress:Bool = false;
	public var noteData:Int = 0;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;
	public var wasGoodHit:Bool = false;
	public var ignoreNote:Bool = false;
	public var hitByOpponent:Bool = false;
	public var noteWasHit:Bool = false;
	public var prevNote:Note;
	public var nextNote:Note;

	public var spawned:Bool = false;

	public var tail:Array<Note> = []; // for sustains
	public var parent:Note;
	public var blockHit:Bool = false; // only works for player

	public var sustainLength:Float = 0;
	public var isSustainNote:Bool = false;
	public var noteType(default, set):String = null;

	public var eventName:String = '';
	public var eventLength:Int = 0;
	public var eventVal1:String = '';
	public var eventVal2:String = '';

	public var colorSwap:ColorSwap;
	public var inEditor:Bool = false;

	public var animSuffix:String = '';
	public var gfNote:Bool = false;
	public var earlyHitMult:Float = 0.5;
	public var lateHitMult:Float = 1;
	public var lowPriority:Bool = false;

	public static var swagWidth:Float = 160 * 0.7;
	
	private var colArray:Array<String> = ['purple', 'blue', 'green', 'red'];
	private var pixelInt:Array<Int> = [0, 1, 2, 3];

	// Lua shit
	public var noteSplashDisabled:Bool = false;
	public var noteSplashTexture:String = null;
	public var noteSplashHue:Float = 0;
	public var noteSplashSat:Float = 0;
	public var noteSplashBrt:Float = 0;

	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var offsetAngle:Float = 0;
	public var multAlpha:Float = 1;
	public var multSpeed(default, set):Float = 1;

	public var copyX:Bool = true;
	public var copyY:Bool = true;
	public var copyAngle:Bool = true;
	public var copyAlpha:Bool = true;

	public var hitHealth:Float = 0.023;
	public var missHealth:Float = 0.0475;
	public var rating:String = 'unknown';
	public var ratingMod:Float = 0; //9 = unknown, 0.25 = shit, 0.5 = bad, 0.75 = good, 1 = sick
	public var ratingDisabled:Bool = false;

	public var texture(default, set):String = null;
	public var sustainTexture(default, set):String = '';

	public var noAnimation:Bool = false;
	public var noMissAnimation:Bool = false;
	public var hitCausesMiss:Bool = false;
	public var distance:Float = 2000; //plan on doing scroll directions soon -bb

	public var hitsoundDisabled:Bool = false;
	public var sustainEndScaleApplied:Bool = false;
	public var sustainEndYOffsetApplied:Bool = false;
	public var sustainPreEndScaleY:Float = 1;

	private function set_multSpeed(value:Float):Float {
		resizeByRatio(value / multSpeed);
		multSpeed = value;
		//trace('fuck cock');
		return value;
	}

	public function resizeByRatio(ratio:Float) //haha funny twitter shit
	{
		if(isSustainNote && !animation.curAnim.name.endsWith('end'))
		{
			scale.y *= ratio;
			updateHitbox();
		}
	}

	private function set_texture(value:String):String {
		if(texture != value) {
			reloadNote('', value);
		}
		texture = value;
		return value;
	}

	private function set_sustainTexture(value:String):String {
		if(value == null) value = '';
		if(sustainTexture != value) {
			sustainTexture = value;
			if(isSustainNote && noteData > -1) {
				reloadNote('', texture);
			}
		}
		return sustainTexture;
	}

	private function set_noteType(value:String):String {
		noteSplashTexture = PlayState.SONG.splashSkin;
		if (noteData > -1 && noteData < ClientPrefs.arrowHSV.length)
		{
			colorSwap.hue = ClientPrefs.arrowHSV[noteData][0] / 360;
			colorSwap.saturation = ClientPrefs.arrowHSV[noteData][1] / 100;
			colorSwap.brightness = ClientPrefs.arrowHSV[noteData][2] / 100;
		}

		if(noteData > -1 && noteType != value) {
			switch(value) {
				case 'Hurt Note':
					ignoreNote = mustPress;
					reloadNote('HURT');
					noteSplashTexture = 'HURTnoteSplashes';
					colorSwap.hue = 0;
					colorSwap.saturation = 0;
					colorSwap.brightness = 0;
					lowPriority = true;

					if(isSustainNote) {
						missHealth = 0.1;
					} else {
						missHealth = 0.3;
					}
					hitCausesMiss = true;
				case 'Alt Animation':
					animSuffix = '-alt';
				case 'No Animation':
					noAnimation = true;
					noMissAnimation = true;
				case 'GF Sing':
					gfNote = true;
			}
			noteType = value;
		}
		noteSplashHue = colorSwap.hue;
		noteSplashSat = colorSwap.saturation;
		noteSplashBrt = colorSwap.brightness;
		return value;
	}

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, ?sustainNote:Bool = false, ?inEditor:Bool = false)
	{
		super();

		if (prevNote == null)
			prevNote = this;

		this.prevNote = prevNote;
		isSustainNote = sustainNote;
		this.inEditor = inEditor;

		x += (ClientPrefs.middleScroll ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X) + 50;
		// MAKE SURE ITS DEFINITELY OFF SCREEN?
		y -= 2000;
		this.strumTime = strumTime;
		if(!inEditor) this.strumTime += ClientPrefs.noteOffset;

		this.noteData = noteData;

		if(noteData > -1) {
			texture = '';
			colorSwap = new ColorSwap();
			shader = colorSwap.shader;

			x += swagWidth * (noteData);
			if(!isSustainNote && noteData > -1 && noteData < 4) { //Doing this 'if' check to fix the warnings on Senpai songs
				var animToPlay:String = '';
				animToPlay = colArray[noteData % 4];
				animation.play(animToPlay + 'Scroll');
			}
		}

		// trace(prevNote);

		if(prevNote!=null)
			prevNote.nextNote = this;

		if (isSustainNote && prevNote != null)
		{
			alpha = 0.6;
			multAlpha = 0.6;
			hitsoundDisabled = true;
			if(ClientPrefs.downScroll) flipY = true;

			offsetX += width / 2;
			copyAngle = false;

			animation.play(colArray[noteData % 4] + 'holdend');

			updateHitbox();

			offsetX -= width / 2;

			offsetX += getSustainSideXShift();

			if (prevNote.isSustainNote)
			{
				prevNote.animation.play(colArray[prevNote.noteData % 4] + 'hold');
				if(prevNote.sustainEndYOffsetApplied)
				{
					var prevBaseYShift:Float = prevNote.getSustainEndcapYShift();
					var prevEndcapYShift:Float = prevNote.flipY ? prevBaseYShift : -prevBaseYShift;
					prevNote.offsetY -= prevEndcapYShift;
					prevNote.sustainEndYOffsetApplied = false;
				}
				if(prevNote.sustainEndScaleApplied && SUSTAIN_ENDCAP_LENGTH_MULT != 0)
				{
					if(prevNote.sustainPreEndScaleY > 0)
						prevNote.scale.y = prevNote.sustainPreEndScaleY;
					else
						prevNote.scale.y /= SUSTAIN_ENDCAP_LENGTH_MULT;
					prevNote.sustainEndScaleApplied = false;
				}

				prevNote.scale.y *= Conductor.stepCrochet / 100 * 1.05;
				if(PlayState.instance != null)
				{
					prevNote.scale.y *= PlayState.instance.songSpeed;
				}

				if(PlayState.isPixelStage || usesArrowSkins || prevNote.usesArrowSkins) {
					prevNote.scale.y *= 1.19;
					var sustainHeightForAdjust:Float = prevNote.height;
					if (sustainHeightForAdjust <= 0) sustainHeightForAdjust = height;
					if (sustainHeightForAdjust > 0)
					{
						prevNote.scale.y *= (6 / sustainHeightForAdjust); // Auto adjust note size
					}
					prevNote.scale.y *= SUSTAIN_BODY_LENGTH_MULT;
				}
				prevNote.updateHitbox();
				// prevNote.setGraphicSize();
			}

			if(PlayState.isPixelStage) {
				scale.y *= PlayState.daPixelZoom;
				updateHitbox();
			}
			if(PlayState.isPixelStage || usesArrowSkins)
			{
				var baseYShift:Float = getSustainEndcapYShift();
				var endcapYShift:Float = flipY ? baseYShift : -baseYShift;
				offsetY += endcapYShift;
				sustainEndYOffsetApplied = true;
				sustainPreEndScaleY = scale.y;
				scale.y *= SUSTAIN_ENDCAP_LENGTH_MULT;
				sustainEndScaleApplied = true;
				updateHitbox();
			}
		} else if(!isSustainNote) {
			earlyHitMult = 1;
		}
		if (isSustainNote)
		{
			applySustainThinness();
		}
		x += offsetX;
	}

	private function applySustainThinness():Void
	{
		// Reduce sustain note width a bit (purely visual), keep it centered by adjusting offsetX.
		// Do nothing for absurd values.
		if (SUSTAIN_THIN_SCALE <= 0 || SUSTAIN_THIN_SCALE >= 1) return;
		var oldW:Float = width;
		updateHitbox();
		oldW = width;
		scale.x *= SUSTAIN_THIN_SCALE;
		updateHitbox();
		offsetX += (oldW - width) * 0.5;
	}

	private inline function getSustainEndcapYShift():Float
	{
		// Keep this fixed so endcaps stay attached even with aggressive sustain body multipliers.
		return SUSTAIN_ENDCAP_Y_OFFSET;
	}

	private inline function getSustainSideXShift():Float
	{
		var isPlayerSide:Bool = (prevNote != null) ? prevNote.mustPress : mustPress;
		if (PlayState.isPixelStage)
			return isPlayerSide ? SUSTAIN_PIXEL_X_OFFSET_PLAYER : SUSTAIN_PIXEL_X_OFFSET_OPPONENT;

		if (usesArrowSkins)
			return isPlayerSide ? SUSTAIN_ARROWSKIN_X_OFFSET_PLAYER : SUSTAIN_ARROWSKIN_X_OFFSET_OPPONENT;

		return 0;
	}

	var lastNoteOffsetXForPixelAutoAdjusting:Float = 0;
	var lastNoteScaleToo:Float = 1;
	public var originalHeightForCalcs:Float = 6;
	public var usesArrowSkins:Bool = false;
	function reloadNote(?prefix:String = '', ?texture:String = '', ?suffix:String = '') {
		if(prefix == null) prefix = '';
		if(texture == null) texture = '';
		if(suffix == null) suffix = '';

		var skin:String = texture;
		if(texture.length < 1) {
			skin = this.texture;
			if(skin == null || skin.length < 1) {
				if(PlayState.SONG != null) skin = PlayState.SONG.arrowSkin;
			}
			if(skin == null || skin.length < 1) {
				skin = 'NOTE_assets-pixel';
			}
		}

		var animName:String = null;
		if(animation.curAnim != null) {
			animName = animation.curAnim.name;
		}

		var arraySkin:Array<String> = skin.split('/');
		arraySkin[arraySkin.length-1] = prefix + arraySkin[arraySkin.length-1] + suffix;
		var blahblah:String = arraySkin.join('/');

		var sustainSkin:String = sustainTexture;
		if(sustainSkin == null) sustainSkin = '';
		var sustainBlahblah:String = '';
		if(isSustainNote && sustainSkin.length > 0)
		{
			var arraySustainSkin:Array<String> = sustainSkin.split('/');
			arraySustainSkin[arraySustainSkin.length-1] = prefix + arraySustainSkin[arraySustainSkin.length-1] + suffix;
			sustainBlahblah = arraySustainSkin.join('/');
		}
		var sustainSheetCandidates:Array<String> = [];
		if(isSustainNote)
		{
			if(sustainBlahblah.length > 0) sustainSheetCandidates.push(sustainBlahblah);

			var defaultEnds:String = blahblah + 'ENDS';
			if(sustainSheetCandidates.indexOf(defaultEnds) < 0) sustainSheetCandidates.push(defaultEnds);

			var underscoredEnds:String = blahblah + '_ENDS';
			if(sustainSheetCandidates.indexOf(underscoredEnds) < 0) sustainSheetCandidates.push(underscoredEnds);
		}
		var sustainSheet:String = (sustainSheetCandidates.length > 0) ? sustainSheetCandidates[0] : '';

		var lastScaleY:Float = scale.y;
		// Allow non-XML note skins placed in assets/shared/images/ArrowSkins/
		// These are treated like the pixelUI sliced spritesheets (4x5 for taps, 4x2 for sustains).
		var arrowSkinSheet:String = isSustainNote ? sustainSheet : blahblah;
		if(isSustainNote && sustainSheetCandidates.length > 0)
		{
			for(candidate in sustainSheetCandidates)
			{
				var candidateAsset:String = Paths.getPath('images/ArrowSkins/' + candidate + '.png', IMAGE, 'shared');
				if(OpenFlAssets.exists(candidateAsset, IMAGE))
				{
					arrowSkinSheet = candidate;
					sustainSheet = candidate;
					break;
				}
			}
		}
		var arrowSkinsKey:String = 'ArrowSkins/' + arrowSkinSheet;
		var arrowSkinsAsset:String = Paths.getPath('images/' + arrowSkinsKey + '.png', IMAGE, 'shared');
		var useArrowSkins:Bool = OpenFlAssets.exists(arrowSkinsAsset, IMAGE);
		usesArrowSkins = useArrowSkins;
		if(useArrowSkins) {
			if(isSustainNote) {
				loadGraphic(Paths.image(arrowSkinsKey, 'shared'));
				width = width / 4;
				height = height / 2;
				originalHeightForCalcs = height;
				loadGraphic(Paths.image(arrowSkinsKey, 'shared'), true, Math.floor(width), Math.floor(height));
			} else {
				loadGraphic(Paths.image(arrowSkinsKey, 'shared'));
				width = width / 4;
				height = height / 5;
				loadGraphic(Paths.image(arrowSkinsKey, 'shared'), true, Math.floor(width), Math.floor(height));
			}
			// Use pixel-style scaling so ArrowSkins sheets (usually tiny) are readable in normal gameplay.
			setGraphicSize(Std.int(width * PlayState.daPixelZoom));
			loadPixelNoteAnims();
			antialiasing = false;

			if(isSustainNote) {
				offsetX += lastNoteOffsetXForPixelAutoAdjusting;
				lastNoteOffsetXForPixelAutoAdjusting = (width - 7) * (PlayState.daPixelZoom / 2);
				offsetX -= lastNoteOffsetXForPixelAutoAdjusting;
			}
		}
		else if(PlayState.isPixelStage) {
			if(isSustainNote && sustainSheetCandidates.length > 0)
			{
				for(candidate in sustainSheetCandidates)
				{
					var pixelCandidateAsset:String = Paths.getPath('images/pixelUI/' + candidate + '.png', IMAGE);
					if(OpenFlAssets.exists(pixelCandidateAsset, IMAGE))
					{
						sustainSheet = candidate;
						break;
					}
				}
			}
			if(isSustainNote) {
				loadGraphic(Paths.image('pixelUI/' + sustainSheet));
				width = width / 4;
				height = height / 2;
				originalHeightForCalcs = height;
				loadGraphic(Paths.image('pixelUI/' + sustainSheet), true, Math.floor(width), Math.floor(height));
			} else {
				loadGraphic(Paths.image('pixelUI/' + blahblah));
				width = width / 4;
				height = height / 5;
				loadGraphic(Paths.image('pixelUI/' + blahblah), true, Math.floor(width), Math.floor(height));
			}
			setGraphicSize(Std.int(width * PlayState.daPixelZoom));
			loadPixelNoteAnims();
			antialiasing = false;

			if(isSustainNote) {
				offsetX += lastNoteOffsetXForPixelAutoAdjusting;
				lastNoteOffsetXForPixelAutoAdjusting = (width - 7) * (PlayState.daPixelZoom / 2);
				offsetX -= lastNoteOffsetXForPixelAutoAdjusting;

				/*if(animName != null && !animName.endsWith('end'))
				{
					lastScaleY /= lastNoteScaleToo;
					lastNoteScaleToo = (6 / height);
					lastScaleY *= lastNoteScaleToo;
				}*/
			}
		} else {
			frames = Paths.getSparrowAtlas(blahblah);
			loadNoteAnims();
			antialiasing = ClientPrefs.globalAntialiasing;
		}
		if(isSustainNote) {
			scale.y = lastScaleY;
		}
		if (isSustainNote)
		{
			applySustainThinness();
		}
		else
		{
			updateHitbox();
		}

		if(animName != null)
			animation.play(animName, true);

		if(inEditor) {
			setGraphicSize(ChartingState.GRID_SIZE, ChartingState.GRID_SIZE);
			updateHitbox();
		}
	}

	function loadNoteAnims() {
		animation.addByPrefix(colArray[noteData] + 'Scroll', colArray[noteData] + '0');

		if (isSustainNote)
		{
			animation.addByPrefix('purpleholdend', 'pruple end hold'); // ?????
			animation.addByPrefix(colArray[noteData] + 'holdend', colArray[noteData] + ' hold end');
			animation.addByPrefix(colArray[noteData] + 'hold', colArray[noteData] + ' hold piece');
		}

		setGraphicSize(Std.int(width * 0.7));
		updateHitbox();
	}

	function loadPixelNoteAnims() {
		if(isSustainNote) {
			animation.add(colArray[noteData] + 'holdend', [pixelInt[noteData] + 4]);
			animation.add(colArray[noteData] + 'hold', [pixelInt[noteData]]);
		} else {
			animation.add(colArray[noteData] + 'Scroll', [pixelInt[noteData] + 4]);
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (mustPress)
		{
			// ok river
			if (strumTime > Conductor.songPosition - (Conductor.safeZoneOffset * lateHitMult)
				&& strumTime < Conductor.songPosition + (Conductor.safeZoneOffset * earlyHitMult))
				canBeHit = true;
			else
				canBeHit = false;

			if (strumTime < Conductor.songPosition - Conductor.safeZoneOffset && !wasGoodHit)
				tooLate = true;
		}
		else
		{
			canBeHit = false;

			if (strumTime < Conductor.songPosition + (Conductor.safeZoneOffset * earlyHitMult))
			{
				if((isSustainNote && prevNote.wasGoodHit) || strumTime <= Conductor.songPosition)
					wasGoodHit = true;
			}
		}

		if (tooLate && !inEditor)
		{
			if (alpha > 0.3)
				alpha = 0.3;
		}
	}
}

