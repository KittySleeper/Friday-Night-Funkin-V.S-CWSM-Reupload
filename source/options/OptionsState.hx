package options;

#if desktop
import Discord.DiscordClient;
#end
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import lime.utils.Assets;
import flixel.FlxSubState;
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.util.FlxSave;
import haxe.Json;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import flixel.input.keyboard.FlxKey;
import flixel.graphics.FlxGraphic;
import flixel.addons.display.FlxRuntimeShader;
import Controls;
#if sys
import sys.FileSystem;
#end
import openfl.display.BitmapData;

using StringTools;

class OptionsState extends MusicBeatState
{
	var options:Array<String> = ['Dialogue Language', 'Note Colors', 'Controls', 'Adjust Delay and Combo', 'Graphics', 'Visuals and UI', 'Gameplay', 'Music & Sounds'];
	private var grpOptions:FlxTypedGroup<FlxSprite>;
	private static var curSelected:Int = 0;
	public static var menuBG:FlxSprite;
	private var optionLabels:Array<FlxText> = [];
	private var buttonScale:Float = 2.3;
	private var labelYOffset:Float = 4;
	private var gridColumns:Int = 2;
	private var gridGapX:Float = 28;
	private var gridGapY:Float = 14;
	private var gridStartY:Float = 190;
	private var panoramaBg:FlxSprite;
	private var panoramaShader:FlxRuntimeShader;
	private var panoramaTime:Float = 0;

	function openSelectedSubstate(label:String) {
		switch(label) {
			case 'Dialogue Language': //Joltia Engine: Language support
				LanguageSupport.languageSwitch();
				initOptions();
				changeSelection();
			case 'Note Colors':
				openSubState(new options.NotesSubState());
			case 'Controls':
				openSubState(new options.ControlsSubState());
			case 'Graphics':
				openSubState(new options.GraphicsSettingsSubState());
			case 'Visuals and UI':
				openSubState(new options.VisualsUISubState());
			case 'Gameplay':
				openSubState(new options.GameplaySettingsSubState());
			case 'Music & Sounds':
				openSubState(new options.AudioSettingsSubState());
			case 'Adjust Delay and Combo':
				LoadingState.loadAndSwitchState(new options.NoteOffsetState());
		}
	}

	override function create() {
		#if desktop
		DiscordClient.changePresence("Options Menu", null);
		#end

		panoramaBg = new FlxSprite();
		panoramaBg.loadGraphic(Paths.image('panorama/panorama_witherstorm'));
		panoramaBg.antialiasing = ClientPrefs.globalAntialiasing;
		panoramaBg.setGraphicSize(FlxG.width, FlxG.height);
		panoramaBg.updateHitbox();
		panoramaBg.screenCenter();
		add(panoramaBg);
		applyPanoramaSkyboxShader();

		var titleText:FlxText = new FlxText(0, 55, FlxG.width, 'Options', 38);
		titleText.setFormat(Paths.font('Minecraftia.ttf'), 38, FlxColor.WHITE, CENTER, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
		titleText.borderSize = 0;
		titleText.antialiasing = true;
		titleText.wordWrap = false;
		if (titleText.textField != null)
		{
			titleText.textField.wordWrap = false;
			titleText.textField.multiline = false;
		}
		add(titleText);

		initOptions(); //Joltia Engine: Language support
		FlxG.mouse.visible = true;

		changeSelection();
		ClientPrefs.saveSettings();

		super.create();
	}

	//Joltia Engine: Language support
	function initOptions() {
		if (grpOptions != null) {
			remove(grpOptions);
		}
		for (lbl in optionLabels)
		{
			if (lbl != null) remove(lbl);
		}
		optionLabels = [];

		grpOptions = new FlxTypedGroup<FlxSprite>();
		add(grpOptions);

		for (i in 0...options.length)
		{
			var button:FlxSprite = new FlxSprite();
			setupMediumButtonFrames(button, 'mcButton/button_medium');
			button.scale.set(buttonScale, buttonScale);
			button.updateHitbox();
			button.ID = i;
			button.antialiasing = false;
			grpOptions.add(button);

			var label:FlxText = new FlxText(0, 0, Std.int(button.width), getOptionDisplayText(i), 26);
			label.setFormat(Paths.font("vcr.ttf"), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
			label.borderSize = 0;
			label.antialiasing = true;
			optionLabels.push(label);
			add(label);
		}

		layoutOptionButtons();
	}
	//

	private function getOptionDisplayText(index:Int):String
	{
		var text:String = options[index];
		if (text == 'Dialogue Language')
			return 'Language: ${LanguageSupport.currentLangName()}';
		return text;
	}

	private function setupMediumButtonFrames(spr:FlxSprite, imageKey:String):Void
	{
		var gfx:FlxGraphic = Paths.image(imageKey, 'shared');
		if (gfx == null) gfx = Paths.image(imageKey);

		#if sys
		if (gfx == null)
		{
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
						gfx = FlxGraphic.fromBitmapData(bmp, false, diskPath);
						gfx.persist = true;
						break;
					}
					catch (e:Dynamic) {}
				}
			}
		}
		#end

		if (gfx == null)
		{
			spr.makeGraphic(155, 20, FlxColor.fromRGB(90, 90, 90));
			return;
		}

		if (gfx.height % 3 == 0)
		{
			var frameH:Int = Std.int(gfx.height / 3);
			spr.loadGraphic(gfx, true, gfx.width, frameH);
			spr.animation.add('idle', [0], 0, false);
			spr.animation.add('selected', [1], 0, false);
			spr.animation.add('pressed', [2], 0, false);
			spr.animation.play('idle');
		}
		else if (gfx.width % 3 == 0)
		{
			var frameW:Int = Std.int(gfx.width / 3);
			spr.loadGraphic(gfx, true, frameW, gfx.height);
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

	private function layoutOptionButtons():Void
	{
		if (grpOptions == null) return;

		var rows:Int = Std.int(Math.ceil(options.length / gridColumns));
		for (row in 0...rows)
		{
			var firstIndex:Int = row * gridColumns;
			var count:Int = Std.int(Math.min(gridColumns, options.length - firstIndex));
			if (count <= 0) continue;

			var totalWidth:Float = 0;
			for (col in 0...count)
			{
				var btn:FlxSprite = grpOptions.members[firstIndex + col];
				if (btn != null) totalWidth += btn.width;
			}
			if (count > 1) totalWidth += gridGapX * (count - 1);

			var xPos:Float = (FlxG.width - totalWidth) * 0.5;
			for (col in 0...count)
			{
				var idx:Int = firstIndex + col;
				var button:FlxSprite = grpOptions.members[idx];
				if (button == null) continue;

				button.x = Math.round(xPos);
				button.y = Math.round(gridStartY + row * (button.height + gridGapY));
				xPos += button.width + gridGapX;

				var lbl:FlxText = (idx >= 0 && idx < optionLabels.length) ? optionLabels[idx] : null;
				if (lbl != null)
				{
					lbl.fieldWidth = Std.int(button.width);
					lbl.alignment = CENTER;
					lbl.x = button.x;
					lbl.y = Math.round(button.y + (button.height - lbl.height) * 0.5 + labelYOffset);
				}
			}
		}
	}

	private function setButtonSelected(index:Int, selected:Bool):Void
	{
		if (grpOptions == null || index < 0 || index >= grpOptions.length) return;
		var button:FlxSprite = grpOptions.members[index];
		if (button == null) return;

		if (button.animation != null && button.animation.getByName('idle') != null)
		{
			button.animation.play(selected ? 'selected' : 'idle', true);
		}
		button.alpha = selected ? 1 : 0.92;
	}

	override function closeSubState() {
		super.closeSubState();
		ClientPrefs.saveSettings();
	}

	override function update(elapsed:Float) {
		if (panoramaShader != null && panoramaShader.data.uTime != null)
		{
			panoramaTime += elapsed;
			panoramaShader.data.uTime.value = [panoramaTime];
		}

		super.update(elapsed);

		var hoveredIndex:Int = getHoveredOptionIndex();
		if (hoveredIndex != -1 && hoveredIndex != curSelected)
		{
			curSelected = hoveredIndex;
			refreshSelectionVisuals(true);
		}

		if (controls.UI_UP_P) {
			changeSelection(-gridColumns);
		}
		if (controls.UI_DOWN_P) {
			changeSelection(gridColumns);
		}
		if (controls.UI_LEFT_P) {
			changeSelection(-1);
		}
		if (controls.UI_RIGHT_P) {
			changeSelection(1);
		}

		if (controls.BACK) {
			Paths.menuSfx('cancelMenu');
			MusicBeatState.switchState(MusicBeatState.MAINMENU_STATE); //Joltia Engine: Scripted states
		}

		if (controls.ACCEPT) {
			openSelectedSubstate(options[curSelected]);
		}

		if (FlxG.mouse.justPressed && hoveredIndex != -1)
		{
			curSelected = hoveredIndex;
			refreshSelectionVisuals(false);
			Paths.menuSfx('scrollMenu');
			openSelectedSubstate(options[curSelected]);
		}
	}
	
	function changeSelection(change:Int = 0) {
		curSelected += change;
		if (curSelected < 0)
			curSelected += options.length;
		if (curSelected >= options.length)
			curSelected -= options.length;
		refreshSelectionVisuals(true);
	}

	private function refreshSelectionVisuals(playSound:Bool):Void
	{
		for (i in 0...grpOptions.length)
		{
			setButtonSelected(i, i == curSelected);
		}
		if (playSound)
			Paths.menuSfx('scrollMenu');
	}

	private function getHoveredOptionIndex():Int
	{
		if (grpOptions == null) return -1;
		for (btn in grpOptions.members)
		{
			if (btn != null && btn.alive && btn.exists && FlxG.mouse.overlaps(btn))
				return btn.ID;
		}
		return -1;
	}

	override function destroy()
	{
		FlxG.mouse.visible = false;
		super.destroy();
	}

	private function applyPanoramaSkyboxShader():Void
	{
		var frag:String =
			"#pragma header\n"
			+ "uniform float uTime;\n"
			+ "uniform float uScrollSpeed;\n"
			+ "uniform float uAspect;\n"
			+ "uniform float uBlur;\n"
			+ "uniform float uDarkness;\n"
			+ "const int samples = 35;\n"
			+ "const int sLOD = 4;\n"
			+ "const int blurGrid = 8;\n"
			+ "const float sigma = float(samples) * 0.25;\n"
			+ "mat3 getCamera(vec3 z) {\n"
			+ "\tvec3 up = vec3(0.0, 1.0, 0.0);\n"
			+ "\tvec3 x = normalize(cross(up, z));\n"
			+ "\treturn mat3(x, cross(z, x), z);\n"
			+ "}\n"
			+ "float gaussian(vec2 i) {\n"
			+ "\tvec2 v = i / sigma;\n"
			+ "\treturn exp(-0.5 * dot(v, v)) / (6.28 * sigma * sigma);\n"
			+ "}\n"
			+ "vec4 blur(sampler2D sp, vec2 U, vec2 scale) {\n"
			+ "\tvec4 O = vec4(0.0);\n"
			+ "\tfloat wsum = 0.0;\n"
			+ "\tfor (int y = 0; y < blurGrid; y++) {\n"
			+ "\t\tfor (int x = 0; x < blurGrid; x++) {\n"
			+ "\t\t\tvec2 d = vec2(float(x), float(y)) * float(sLOD) - float(samples) * 0.5;\n"
			+ "\t\t\tfloat w = gaussian(d);\n"
			+ "\t\t\tO += w * flixel_texture2D(sp, U + scale * d);\n"
			+ "\t\t\twsum += w;\n"
			+ "\t\t}\n"
			+ "\t}\n"
			+ "\tif (wsum > 0.0) O /= wsum;\n"
			+ "\treturn O;\n"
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
			+ "\tvec2 texel = vec2(1.0 / openfl_TextureSize.x, 1.0 / openfl_TextureSize.y);\n"
			+ "\tvec4 col = blur(bitmap, atlasUV, texel * uBlur);\n"
			+ "\tcol.rgb *= uDarkness;\n"
			+ "\tgl_FragColor = col;\n"
			+ "}\n";

		panoramaShader = new FlxRuntimeShader(frag, null);
		if (panoramaShader != null)
		{
			if (panoramaShader.data.uTime != null) panoramaShader.data.uTime.value = [0.0];
			if (panoramaShader.data.uScrollSpeed != null) panoramaShader.data.uScrollSpeed.value = [-0.02];
			if (panoramaShader.data.uAspect != null) panoramaShader.data.uAspect.value = [FlxG.width / FlxG.height];
			if (panoramaShader.data.uBlur != null) panoramaShader.data.uBlur.value = [1.0];
			if (panoramaShader.data.uDarkness != null) panoramaShader.data.uDarkness.value = [0.55];
			panoramaBg.shader = panoramaShader;
		}
	}
}
