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
import flixel.text.FlxText.FlxTextBorderStyle;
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
import haxe.ds.IntMap;
#if sys
import sys.FileSystem;
#end
import openfl.display.BitmapData;

using StringTools;

class BaseOptionsMenu extends MusicBeatSubstate
{
	private var curOption:Option = null;
	private var curSelected:Int = 0;
	private var optionsArray:Array<Option>;

	private var grpMcButtons:FlxTypedGroup<FlxSprite>;
	private var grpMcSliders:FlxTypedGroup<FlxSprite>;
	private var checkboxGroup:FlxTypedGroup<CheckboxThingie>;
	private var grpMcLabels:FlxTypedGroup<FlxText>;

	private var fpsSliderIndex:Int = -1;
	private var fpsSliderHandle:FlxSprite;
	private var fpsSliderDragging:Bool = false;
	private var fpsSliderTrackPadding:Float = 6;
	private var fpsSliderHandleInsetY:Float = 2;

	private var percentSliderVars:Array<String> = ['musicVolume', 'gameMusicVolume', 'soundVolume', 'sfxVolume', 'hitsoundVolume'];
	private var percentSliderIndices:Array<Int> = [];
	private var percentSliderHandles:IntMap<FlxSprite>;
	private var percentSliderDragging:Int = -1;
	private var percentSliderTrackPadding:Float = 6;
	private var percentSliderHandleInsetY:Float = 2;

	private var gridGapX:Float = 40;
	private var gridGapY:Float = 18;
	private var gridBaseY:Float = 205;

	private var boyfriend:Character = null;
	private var descBox:FlxSprite;
	private var descText:FlxText;
	private var panoramaBg:FlxSprite;
	private var panoramaShader:FlxRuntimeShader;
	private var panoramaTime:Float = 0;
	private var settingsPanel:FlxSprite;
	private var mcButtonScale:Float = 2.45;
	private var mcButtonGap:Float = 18;
	private var mcButtonTextPadX:Float = 34;
	private var mcButtonTextPadY:Float = 18;
	private var mcFont:String = 'Minecraftia.ttf';
	private var mcFontSize:Int = 26;
	private var mcLabelPadX:Float = 10;
	private var mcMinFontSize:Int = 20;

	private var gridPosX:Array<Float> = [];
	private var gridPosY:Array<Float> = [];
	private var gridWide:Array<Bool> = [];

	public var title:String;
	public var rpcTitle:String;

	public function new()
	{
		super();

		if(title == null) title = 'Options';
		if(rpcTitle == null) rpcTitle = 'Options Menu';
		
		#if desktop
		DiscordClient.changePresence(rpcTitle, null);
		#end
		
	}

	override function create()
	{
		panoramaBg = new FlxSprite();
		panoramaBg.loadGraphic(Paths.image('panorama/panorama_witherstorm'));
		if (panoramaBg.graphic == null)
		{
			var fallback:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
			fallback.color = 0xFFea71fd;
			fallback.screenCenter();
			fallback.antialiasing = ClientPrefs.globalAntialiasing;
			add(fallback);
		}
		else
		{
			panoramaBg.antialiasing = ClientPrefs.globalAntialiasing;
			panoramaBg.setGraphicSize(FlxG.width, FlxG.height);
			panoramaBg.updateHitbox();
			panoramaBg.screenCenter();
			add(panoramaBg);
			applyPanoramaSkyboxShader();
		}

		settingsPanel = new FlxSprite();
		settingsPanel.antialiasing = false;
		var panelGfx:FlxGraphic = loadGraphicByKey('settingsBG');
		if (panelGfx != null)
		{
			settingsPanel.loadGraphic(panelGfx);
		}
		else
		{
			settingsPanel.makeGraphic(1, 1, FlxColor.BLACK);
			settingsPanel.alpha = 0.15;
		}
		add(settingsPanel);

		grpMcButtons = new FlxTypedGroup<FlxSprite>();
		add(grpMcButtons);

		grpMcSliders = new FlxTypedGroup<FlxSprite>();
		add(grpMcSliders);
		percentSliderHandles = new IntMap<FlxSprite>();

		grpMcLabels = new FlxTypedGroup<FlxText>();
		add(grpMcLabels);

		// No checkboxes on Minecraft-style buttons
		checkboxGroup = null;

		// Descriptions intentionally removed for Minecraft-style options UI.
		descBox = null;

		var titleText:FlxText = new FlxText(0, 40, FlxG.width, title, mcFontSize + 10);
		titleText.setFormat(Paths.font(mcFont), mcFontSize + 10, FlxColor.WHITE, CENTER, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
		titleText.borderSize = 0;
		titleText.antialiasing = true;
		titleText.wordWrap = false;
		if (titleText.textField != null)
		{
			titleText.textField.wordWrap = false;
			titleText.textField.multiline = false;
		}
		add(titleText);

		descText = null;

		// Precompute base button sizes for grid layout.
		var tmpBtn:FlxSprite = new FlxSprite();
		setupMediumButtonFrames(tmpBtn, 'mcButton/button_medium');
		tmpBtn.scale.set(mcButtonScale, mcButtonScale);
		tmpBtn.updateHitbox();
		var baseBtnW:Float = tmpBtn.width;
		var baseBtnH:Float = tmpBtn.height;
		var totalGridW:Float = baseBtnW * 2 + gridGapX;
		var gridBaseX:Float = Math.round((FlxG.width - totalGridW) * 0.5);

		// Compute grid positions (2-column), with Master Volume spanning the full grid.
		gridPosX = [];
		gridPosY = [];
		gridWide = [];
		var row:Int = 0;
		var col:Int = 0;
		for (i in 0...optionsArray.length)
		{
			var opt:Option = optionsArray[i];
			if (opt == null)
			{
				gridPosX.push(gridBaseX);
				gridPosY.push(gridBaseY);
				gridWide.push(false);
				continue;
			}
			var isMaster:Bool = (opt.getVariable() == 'soundVolume');
			var wide:Bool = (isMaster && opt.type == 'percent');
			if (wide && col == 1)
			{
				col = 0;
				row++;
			}
			var x:Float = wide ? gridBaseX : (gridBaseX + col * (baseBtnW + gridGapX));
			var y:Float = gridBaseY + row * (baseBtnH + gridGapY);
			gridPosX.push(Math.round(x));
			gridPosY.push(Math.round(y));
			gridWide.push(wide);
			if (wide)
			{
				col = 0;
				row++;
			}
			else
			{
				col++;
				if (col >= 2)
				{
					col = 0;
					row++;
				}
			}
		}

		for (i in 0...optionsArray.length)
		{
			var opt:Option = optionsArray[i];
			if (opt == null) continue;
			var isSlider:Bool = (opt.getVariable() == 'framerate') || (opt.type == 'percent' && isPercentSliderVar(opt.getVariable()));
			var isWide:Bool = (gridWide != null && i < gridWide.length) ? gridWide[i] : false;

			var mcBtn:FlxSprite = new FlxSprite();
			if (isSlider)
				setupLockedSliderTrackFrame(mcBtn, 'mcButton/button_medium_locked');
			else
				setupMediumButtonFrames(mcBtn, 'mcButton/button_medium');
			mcBtn.scale.set(mcButtonScale, mcButtonScale);
			mcBtn.updateHitbox();
			if (isWide)
			{
				mcBtn.setGraphicSize(Std.int(totalGridW), Std.int(mcBtn.height));
				mcBtn.updateHitbox();
			}
			mcBtn.antialiasing = false;
			mcBtn.ID = i;
			grpMcButtons.add(mcBtn);
			mcBtn.x = (gridPosX != null && i < gridPosX.length) ? gridPosX[i] : Math.round((FlxG.width - mcBtn.width) * 0.5);

			mcBtn.y = (gridPosY != null && i < gridPosY.length) ? gridPosY[i] : Math.round(gridBaseY + i * (mcBtn.height + mcButtonGap));

			var labelW:Int = Std.int(mcBtn.width - mcButtonTextPadX * 2);
			// Use most of the button width (Minecraft-style) so text doesn't clip.
			labelW = Std.int(mcBtn.width - mcLabelPadX * 2);
			if (labelW < 1) labelW = Std.int(mcBtn.width);
			var label:FlxText = new FlxText(0, 0, labelW, formatOptionButtonText(opt), mcFontSize);
			label.setFormat(Paths.font(mcFont), mcFontSize, FlxColor.WHITE, CENTER, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
			label.borderSize = 0;
			label.antialiasing = true;
			label.wordWrap = false;
			if (label.textField != null)
			{
				label.textField.wordWrap = false;
				label.textField.multiline = false;
			}
			label.ID = i;
			grpMcLabels.add(label);

			// Percent sliders (Music/Sounds/Hitsound volume)
			if (opt.type == 'percent' && isPercentSliderVar(opt.getVariable()))
			{
				percentSliderIndices.push(i);
				var pHandle:FlxSprite = new FlxSprite();
				setupSliderHandleFrames(pHandle, 'mcButton/sliderHandle');
				pHandle.scale.set(0.75, 0.95);
				pHandle.updateHitbox();
				pHandle.antialiasing = false;
				if (pHandle.animation != null && pHandle.animation.getByName('normal') != null)
					pHandle.animation.play('normal', true);
				grpMcSliders.add(pHandle);
				percentSliderHandles.set(i, pHandle);
			}

			// Special-case: framerate becomes a slider with a VSync endpoint.
			if (fpsSliderIndex == -1 && opt.getVariable() == 'framerate')
			{
				fpsSliderIndex = i;
				fpsSliderHandle = new FlxSprite();
				setupSliderHandleFrames(fpsSliderHandle, 'mcButton/sliderHandle');
				fpsSliderHandle.scale.set(0.75, 0.95);
				fpsSliderHandle.updateHitbox();
				fpsSliderHandle.antialiasing = false;
				if (fpsSliderHandle.animation != null && fpsSliderHandle.animation.getByName('normal') != null)
					fpsSliderHandle.animation.play('normal', true);
				grpMcSliders.add(fpsSliderHandle);
			}

			if(opt.showBoyfriend && boyfriend == null)
			{
				reloadBoyfriend();
			}
			updateTextFrom(opt);
		}

		layoutSettingsPanel();
		syncMcButtons();
		rebuildOptionLabels();
		if (optionsArray != null && optionsArray.length > 0)
		{
			changeSelection();
		}

		FlxG.mouse.visible = true;

		super.create();
	}

	public function addOption(option:Option) {
		if (option == null) return;
		if (optionsArray == null) optionsArray = [];
		optionsArray.push(option);
	}

	public function setMenuSizing(buttonScale:Float, fontSize:Int, minFontSize:Int):Void
	{
		mcButtonScale = buttonScale;
		mcFontSize = fontSize;
		mcMinFontSize = minFontSize;
	}

	var nextAccept:Int = 5;
	override function update(elapsed:Float)
	{
		if (panoramaShader != null && panoramaShader.data.uTime != null)
		{
			panoramaTime += elapsed;
			panoramaShader.data.uTime.value = [panoramaTime];
		}

		if (optionsArray == null || optionsArray.length <= 0)
		{
			super.update(elapsed);
			return;
		}

		var hovered:Int = getHoveredIndex();
		if (hovered != -1 && hovered != curSelected)
		{
			curSelected = hovered;
			changeSelection(0);
		}

		// Framerate slider input (mouse drag)
		if (fpsSliderIndex != -1 && fpsSliderHandle != null)
		{
			var sliderOver:Bool = isMouseOverFpsSlider();
			if (!fpsSliderDragging && FlxG.mouse.justPressed && sliderOver)
			{
				curSelected = fpsSliderIndex;
				changeSelection(0);
				fpsSliderDragging = true;
				setFpsSliderHandleState(true);
				setFpsSliderFromMouse();
				rebuildOptionLabels();
			}
			if (fpsSliderDragging)
			{
				if (FlxG.mouse.pressed)
				{
					setFpsSliderFromMouse();
					rebuildOptionLabels();
				}
				else
				{
					fpsSliderDragging = false;
					setFpsSliderHandleState(false);
					ClientPrefs.saveSettings();
				}
			}
		}

		// Percent sliders input (mouse drag)
		if (percentSliderIndices != null && percentSliderIndices.length > 0)
		{
			var hoveredPercent:Int = -1;
			if (hovered != -1 && optionsArray != null && hovered < optionsArray.length)
			{
				var hOpt:Option = optionsArray[hovered];
				if (hOpt != null && hOpt.type == 'percent' && isPercentSliderVar(hOpt.getVariable()) && isMouseOverPercentSlider(hovered))
				{
					hoveredPercent = hovered;
				}
			}
			if (percentSliderDragging == -1 && FlxG.mouse.justPressed && hoveredPercent != -1)
			{
				curSelected = hoveredPercent;
				changeSelection(0);
				percentSliderDragging = hoveredPercent;
				setPercentSliderHandleState(hoveredPercent, true);
				setPercentSliderFromMouse(hoveredPercent);
				rebuildOptionLabels();
			}

			if (percentSliderDragging != -1)
			{
				if (FlxG.mouse.pressed)
				{
					setPercentSliderFromMouse(percentSliderDragging);
					rebuildOptionLabels();
				}
				else
				{
					setPercentSliderHandleState(percentSliderDragging, false);
					percentSliderDragging = -1;
					ClientPrefs.saveSettings();
				}
			}
		}

		// Grid navigation.
		if (controls.UI_UP_P) changeSelection(-2);
		if (controls.UI_DOWN_P) changeSelection(2);
		if (controls.UI_LEFT_P) changeSelection(-1);
		if (controls.UI_RIGHT_P) changeSelection(1);

		if (controls.BACK) {
			close();
			Paths.menuSfx('cancelMenu');
		}

		if(nextAccept <= 0)
		{
			if (controls.ACCEPT)
			{
				activateSelected();
			}
			if (FlxG.mouse.justPressed && hovered != -1)
			{
				// Don't treat slider drag-start as a "click-to-activate".
				if (hovered == fpsSliderIndex && isMouseOverFpsSlider())
				{
					// handled above
				}
				else if (optionsArray != null && hovered >= 0 && hovered < optionsArray.length && optionsArray[hovered] != null
					&& optionsArray[hovered].type == 'percent' && isPercentSliderVar(optionsArray[hovered].getVariable()) && isMouseOverPercentSlider(hovered))
				{
					// handled above
				}
				else
				{
				curSelected = hovered;
				changeSelection(0);
				activateSelected();
				}
			}
		}

		if(boyfriend != null && boyfriend.animation != null && boyfriend.animation.curAnim != null && boyfriend.animation.curAnim.finished) {
			boyfriend.dance();
		}

		if(nextAccept > 0) {
			nextAccept -= 1;
		}
		syncMcButtons();
		super.update(elapsed);
	}

	private function getHoveredIndex():Int
	{
		if (grpMcButtons == null) return -1;
		for (btn in grpMcButtons.members)
		{
			if (btn != null && btn.alive && btn.exists && FlxG.mouse.overlaps(btn))
				return btn.ID;
		}
		return -1;
	}

	private function activateSelected():Void
	{
		if (optionsArray == null || curSelected < 0 || curSelected >= optionsArray.length) return;
		var opt:Option = optionsArray[curSelected];
		if (opt == null) return;
		if (opt.getVariable() == 'framerate') return; // slider-only
		if (opt.type == 'percent' && isPercentSliderVar(opt.getVariable())) return; // slider-only

		switch (opt.type)
		{
			case 'bool':
				opt.setValue(opt.getValue() == true ? false : true);
			case 'string':
				if (opt.options != null && opt.options.length > 0)
				{
					var num:Int = opt.curOption + 1;
					if (num >= opt.options.length) num = 0;
					opt.curOption = num;
					opt.setValue(opt.options[num]);
				}
			case 'int':
				var v:Float = opt.getValue();
				var next:Float = v + opt.changeValue;
				if (opt.maxValue != null && next > opt.maxValue) next = opt.minValue;
				if (opt.minValue != null && next < opt.minValue) next = opt.minValue;
				opt.setValue(Math.round(next));
			case 'float' | 'percent':
				var fv:Float = opt.getValue();
				var fnext:Float = fv + opt.changeValue;
				if (opt.maxValue != null && fnext > opt.maxValue) fnext = opt.minValue;
				if (opt.minValue != null && fnext < opt.minValue) fnext = opt.minValue;
				opt.setValue(FlxMath.roundDecimal(fnext, opt.decimals));
			default:
		}

		opt.change();
		ClientPrefs.saveSettings();
		rebuildOptionLabels();
		Paths.menuSfx('scrollMenu');
	}

	private function rebuildOptionLabels():Void
	{
		if (grpMcLabels == null || optionsArray == null) return;
		for (i in 0...optionsArray.length)
		{
			var opt:Option = optionsArray[i];
			var lbl:FlxText = grpMcLabels.members[i];
			if (opt == null || lbl == null) continue;
			lbl.text = formatOptionButtonText(opt);
			fitLabelToButton(i);
		}
	}

	private function fitLabelToButton(i:Int):Void
	{
		if (grpMcButtons == null || grpMcLabels == null) return;
		var btn:FlxSprite = grpMcButtons.members[i];
		var label:FlxText = grpMcLabels.members[i];
		if (btn == null || label == null) return;
		var w:Float = btn.width - mcLabelPadX * 2;
		if (w < 1) w = btn.width;
		label.width = w;
		try {
			label.fieldWidth = w;
		} catch (e:Dynamic) {}
		label.wordWrap = false;
		if (label.textField != null)
		{
			label.textField.wordWrap = false;
			label.textField.multiline = false;
		}

		var size:Int = mcFontSize;
		// Reset to base size before shrinking.
		label.setFormat(Paths.font(mcFont), size, FlxColor.WHITE, CENTER, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
		label.antialiasing = true;
		if (label.textField != null)
		{
			while (size > mcMinFontSize && label.textField.textWidth > w - 2)
			{
				size--;
				label.setFormat(Paths.font(mcFont), size, FlxColor.WHITE, CENTER, FlxTextBorderStyle.NONE, FlxColor.TRANSPARENT);
				label.antialiasing = true;
				label.textField.wordWrap = false;
				label.textField.multiline = false;
			}
		}
	}

	private function formatOptionButtonText(opt:Option):String
	{
		if (opt == null) return '';
		var name:String = opt.name;
		var valueStr:String = '';
		var varName:String = opt.getVariable();
		if (varName == 'framerate')
		{
			valueStr = ClientPrefs.vsync ? 'VSync' : opt.displayFormat.replace('%v', '' + opt.getValue()).replace('%d', '' + opt.defaultValue);
			if (name.endsWith(':')) return name + ' ' + valueStr;
			return name + ': ' + valueStr;
		}
		switch (opt.type)
		{
			case 'bool':
				valueStr = (opt.getValue() == true) ? 'On' : 'Off';
			case 'percent':
				var pv:Float = (opt.getValue() : Float) * 100;
				valueStr = opt.displayFormat.replace('%v', '' + FlxMath.roundDecimal(pv, opt.decimals)).replace('%d', '' + opt.defaultValue);
			case 'int':
				valueStr = opt.displayFormat.replace('%v', '' + Math.round(opt.getValue())).replace('%d', '' + opt.defaultValue);
			case 'float':
				valueStr = opt.displayFormat.replace('%v', '' + FlxMath.roundDecimal((opt.getValue() : Float), opt.decimals)).replace('%d', '' + opt.defaultValue);
			case 'string':
				valueStr = opt.displayFormat.replace('%v', '' + opt.getValue()).replace('%d', '' + opt.defaultValue);
			default:
				valueStr = '' + opt.getValue();
		}
		if (name.endsWith(':'))
			return name + ' ' + valueStr;
		return name + ': ' + valueStr;
	}

	private function layoutSettingsPanel():Void
	{
		if (settingsPanel == null) return;
		settingsPanel.alpha = 0.15;
		var desiredW:Int = Std.int(FlxG.width);
		var desiredH:Int = Std.int(FlxG.height * 0.74);
		if (desiredW < 1) desiredW = 1;
		if (desiredH < 1) desiredH = 1;
		settingsPanel.setGraphicSize(desiredW, desiredH);
		settingsPanel.updateHitbox();
		settingsPanel.x = 0;
		settingsPanel.y = Math.round(120);
	}

	private function syncMcButtons():Void
	{
		if (grpMcButtons == null || optionsArray == null) return;
		for (i in 0...optionsArray.length)
		{
			var btn:FlxSprite = grpMcButtons.members[i];
			if (btn == null) continue;
			if (gridPosX != null && i < gridPosX.length) btn.x = gridPosX[i];
			if (gridPosY != null && i < gridPosY.length) btn.y = gridPosY[i];
			if (btn.animation != null && btn.animation.getByName('idle') != null)
			{
				var wantSelected:Bool = (i == curSelected);
				if (wantSelected && btn.animation.getByName('selected') != null)
					btn.animation.play('selected', true);
				else
					btn.animation.play('idle', true);
			}

			var label:FlxText = (grpMcLabels != null) ? grpMcLabels.members[i] : null;
			if (label != null)
			{
				label.alpha = (i == curSelected) ? 1 : 0.85;
				label.x = Math.round(btn.x + mcLabelPadX);
				fitLabelToButton(i);
				label.y = Math.round(btn.y + (btn.height - label.height) * 0.5);
			}

		}

		// Keep the FPS slider (if present) aligned to its button.
		if (fpsSliderIndex != -1 && fpsSliderHandle != null)
		{
			var sliderBtn:FlxSprite = grpMcButtons.members[fpsSliderIndex];
			if (sliderBtn != null)
			{
				var opt:Option = (optionsArray != null && fpsSliderIndex >= 0 && fpsSliderIndex < optionsArray.length) ? optionsArray[fpsSliderIndex] : null;
				var minFps:Float = (opt != null && opt.minValue != null) ? opt.minValue : 60;
				var maxFps:Float = (opt != null && opt.maxValue != null) ? opt.maxValue : 240;
				var denom:Float = (maxFps - minFps);
				if (denom <= 0) denom = 1;
				var t:Float = ClientPrefs.vsync ? 1 : ((ClientPrefs.framerate - minFps) / denom);
				if (t < 0) t = 0;
				if (t > 1) t = 1;
				var half:Float = fpsSliderHandle.width * 0.5;
				var leftCenter:Float = sliderBtn.x + fpsSliderTrackPadding + half;
				var rightCenter:Float = sliderBtn.x + sliderBtn.width - fpsSliderTrackPadding - half;
				fpsSliderHandle.x = Math.round((leftCenter + (rightCenter - leftCenter) * t) - half);
				fpsSliderHandle.y = Math.round(sliderBtn.y + (sliderBtn.height - fpsSliderHandle.height) * 0.5 + fpsSliderHandleInsetY);
			}
		}

		// Keep percent sliders aligned to their buttons.
		if (percentSliderIndices != null && percentSliderIndices.length > 0 && percentSliderHandles != null)
		{
			for (idx in percentSliderIndices)
			{
				var btn:FlxSprite = grpMcButtons.members[idx];
				var handle:FlxSprite = percentSliderHandles.get(idx);
				if (btn == null || handle == null) continue;

				var opt:Option = optionsArray[idx];
				if (opt == null) continue;
				var minV:Float = (opt.minValue != null) ? opt.minValue : 0;
				var maxV:Float = (opt.maxValue != null) ? opt.maxValue : 1;
				var denom:Float = (maxV - minV);
				if (denom <= 0) denom = 1;
				var t:Float = (((opt.getValue() : Float) - minV) / denom);
				if (t < 0) t = 0;
				if (t > 1) t = 1;

				var half:Float = handle.width * 0.5;
				var leftCenter:Float = btn.x + percentSliderTrackPadding + half;
				var rightCenter:Float = btn.x + btn.width - percentSliderTrackPadding - half;
				handle.x = Math.round((leftCenter + (rightCenter - leftCenter) * t) - half);
				handle.y = Math.round(btn.y + (btn.height - handle.height) * 0.5 + percentSliderHandleInsetY);
			}
		}
	}

	private function isPercentSliderVar(varName:String):Bool
	{
		if (varName == null) return false;
		for (v in percentSliderVars)
		{
			if (v == varName) return true;
		}
		return false;
	}

	private function getPercentSliderIndexUnderMouse():Int
	{
		if (percentSliderIndices == null || percentSliderHandles == null) return -1;
		for (idx in percentSliderIndices)
		{
			var handle:FlxSprite = percentSliderHandles.get(idx);
			var btn:FlxSprite = (grpMcButtons != null) ? grpMcButtons.members[idx] : null;
			if (handle == null || btn == null) continue;
			if (FlxG.mouse.overlaps(btn) || FlxG.mouse.overlaps(handle))
				return idx;
		}
		return -1;
	}

	private function isMouseOverPercentSlider(idx:Int):Bool
	{
		if (percentSliderHandles == null || grpMcButtons == null) return false;
		var btn:FlxSprite = grpMcButtons.members[idx];
		var handle:FlxSprite = percentSliderHandles.get(idx);
		if (btn == null || handle == null) return false;
		return FlxG.mouse.overlaps(btn) || FlxG.mouse.overlaps(handle);
	}

	private function setPercentSliderHandleState(idx:Int, active:Bool):Void
	{
		if (percentSliderHandles == null) return;
		var handle:FlxSprite = percentSliderHandles.get(idx);
		if (handle == null) return;
		if (handle.animation != null && handle.animation.getByName('normal') != null)
		{
			handle.animation.play(active ? 'active' : 'normal', true);
		}
	}

	private function setPercentSliderFromMouse(idx:Int):Void
	{
		if (optionsArray == null || idx < 0 || idx >= optionsArray.length) return;
		if (grpMcButtons == null) return;
		var btn:FlxSprite = grpMcButtons.members[idx];
		if (btn == null) return;
		var opt:Option = optionsArray[idx];
		if (opt == null) return;
		var handle:FlxSprite = (percentSliderHandles != null) ? percentSliderHandles.get(idx) : null;

		var minV:Float = (opt.minValue != null) ? opt.minValue : 0;
		var maxV:Float = (opt.maxValue != null) ? opt.maxValue : 1;
		var half:Float = (handle != null) ? (handle.width * 0.5) : 0;
		var leftX:Float = btn.x + percentSliderTrackPadding + half;
		var rightX:Float = btn.x + btn.width - percentSliderTrackPadding - half;
		var denom:Float = (rightX - leftX);
		if (denom <= 0) denom = 1;
		var t:Float = (FlxG.mouse.x - leftX) / denom;
		if (t < 0) t = 0;
		if (t > 1) t = 1;
		var val:Float = minV + t * (maxV - minV);
		val = FlxMath.roundDecimal(val, opt.decimals);
		opt.setValue(val);
		opt.change();
	}

	private function isMouseOverFpsSlider():Bool
	{
		if (fpsSliderIndex == -1 || fpsSliderHandle == null || grpMcButtons == null) return false;
		var btn:FlxSprite = grpMcButtons.members[fpsSliderIndex];
		if (btn == null) return false;
		return FlxG.mouse.overlaps(btn) || FlxG.mouse.overlaps(fpsSliderHandle);
	}

	private function setFpsSliderHandleState(active:Bool):Void
	{
		if (fpsSliderHandle == null) return;
		if (fpsSliderHandle.animation != null && fpsSliderHandle.animation.getByName('normal') != null)
		{
			fpsSliderHandle.animation.play(active ? 'active' : 'normal', true);
		}
	}

	private function setFpsSliderFromMouse():Void
	{
		if (fpsSliderIndex < 0 || fpsSliderIndex >= optionsArray.length) return;
		if (grpMcButtons == null) return;
		var btn:FlxSprite = grpMcButtons.members[fpsSliderIndex];
		if (btn == null) return;
		var opt:Option = optionsArray[fpsSliderIndex];
		if (opt == null) return;
		var minFps:Float = (opt.minValue != null) ? opt.minValue : 60;
		var maxFps:Float = (opt.maxValue != null) ? opt.maxValue : 240;
		var half:Float = (fpsSliderHandle != null) ? (fpsSliderHandle.width * 0.5) : 0;
		var leftX:Float = btn.x + fpsSliderTrackPadding + half;
		var rightX:Float = btn.x + btn.width - fpsSliderTrackPadding - half;
		var denom:Float = (rightX - leftX);
		if (denom <= 0) denom = 1;
		var t:Float = (FlxG.mouse.x - leftX) / denom;
		if (t < 0) t = 0;
		if (t > 1) t = 1;
		var fps:Float = Math.round(minFps + t * (maxFps - minFps));
		if (fps >= maxFps)
		{
			ClientPrefs.vsync = true;
			ClientPrefs.framerate = Std.int(maxFps);
		}
		else
		{
			ClientPrefs.vsync = false;
			ClientPrefs.framerate = Std.int(fps);
		}
		ClientPrefs.applyFrameRateSettings();
		opt.change();
	}

	private function setupMediumButtonFrames(spr:FlxSprite, imageKey:String):Void
	{
		var gfx:FlxGraphic = loadGraphicByKey(imageKey);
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

	private function setupLockedSliderTrackFrame(spr:FlxSprite, imageKey:String):Void
	{
		var gfx:FlxGraphic = loadGraphicByKey(imageKey);
		if (gfx == null)
		{
			spr.makeGraphic(155, 20, FlxColor.fromRGB(70, 70, 70));
			return;
		}

		if (gfx.height % 3 == 0)
		{
			var frameH:Int = Std.int(gfx.height / 3);
			spr.loadGraphic(gfx, true, gfx.width, frameH);
			if (spr.animation != null)
			{
				spr.animation.add('idle', [0], 0, false);
				spr.animation.play('idle');
			}
		}
		else if (gfx.width % 3 == 0)
		{
			var frameW:Int = Std.int(gfx.width / 3);
			spr.loadGraphic(gfx, true, frameW, gfx.height);
			if (spr.animation != null)
			{
				spr.animation.add('idle', [0], 0, false);
				spr.animation.play('idle');
			}
		}
		else
		{
			spr.loadGraphic(gfx);
		}
	}

	private function setupSliderHandleFrames(spr:FlxSprite, imageKey:String):Void
	{
		var gfx:FlxGraphic = loadGraphicByKey(imageKey);
		if (gfx == null)
		{
			spr.makeGraphic(18, 18, FlxColor.WHITE);
			return;
		}

		if (gfx.width % 2 == 0 && gfx.width >= gfx.height)
		{
			var frameW:Int = Std.int(gfx.width / 2);
			spr.loadGraphic(gfx, true, frameW, gfx.height);
			spr.animation.add('normal', [0], 0, false);
			spr.animation.add('active', [1], 0, false);
		}
		else if (gfx.height % 2 == 0)
		{
			var frameH:Int = Std.int(gfx.height / 2);
			spr.loadGraphic(gfx, true, gfx.width, frameH);
			spr.animation.add('normal', [0], 0, false);
			spr.animation.add('active', [1], 0, false);
		}
		else
		{
			spr.loadGraphic(gfx);
		}
	}

	private function loadGraphicByKey(imageKey:String):FlxGraphic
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
					gfx = FlxGraphic.fromBitmapData(bmp, false, diskPath);
					gfx.persist = true;
					return gfx;
				}
				catch (e:Dynamic) {}
			}
		}
		#end

		return null;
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

	function updateTextFrom(option:Option) {
		var text:String = option.displayFormat;
		var val:Dynamic = option.getValue();
		if(option.type == 'percent') val *= 100;
		var def:Dynamic = option.defaultValue;
		option.text = text.replace('%v', val).replace('%d', def);
	}

	function changeSelection(change:Int = 0)
	{
		if (optionsArray == null || optionsArray.length <= 0) return;

		var len:Int = optionsArray.length;
		curSelected = curSelected + change;
		while (curSelected < 0) curSelected += len;
		while (curSelected >= len) curSelected -= len;

		var selectedOpt:Option = optionsArray[curSelected];
		if (selectedOpt == null) return;

		syncMcButtons();
		rebuildOptionLabels();

		if(boyfriend != null)
		{
			boyfriend.visible = selectedOpt.showBoyfriend;
		}
		curOption = selectedOpt; //shorter lol
		Paths.menuSfx('scrollMenu');
	}

	public function reloadBoyfriend()
	{
		var wasVisible:Bool = false;
		if(boyfriend != null) {
			wasVisible = boyfriend.visible;
			boyfriend.kill();
			remove(boyfriend);
			boyfriend.destroy();
		}

		boyfriend = new Character(840, 170, 'bf', true);
		boyfriend.setGraphicSize(Std.int(boyfriend.width * 0.75));
		boyfriend.updateHitbox();
		boyfriend.dance();
		insert(1, boyfriend);
		boyfriend.visible = wasVisible;
	}

	// Checkboxes removed for Minecraft-style buttons
}
