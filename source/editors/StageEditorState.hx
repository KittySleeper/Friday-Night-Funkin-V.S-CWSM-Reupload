package editors;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.ui.FlxUI;
import flixel.addons.ui.FlxUICheckBox;
import flixel.addons.ui.FlxUINumericStepper;
import flixel.addons.ui.FlxUITabMenu;
import flixel.ui.FlxButton;
import flixel.util.FlxAxes;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxColor;
import haxe.Json;
import StageData;
import Character;
import Boyfriend;

#if sys
import sys.io.File;
#end

using StringTools;

class StageEditorState extends MusicBeatState
{
	private var camEditor:FlxCamera;
	private var camHUD:FlxCamera;

	private var stageNames:Array<String> = [];
	private var characterNames:Array<String> = [];
	private var stageDropDown:FlxUIDropDownMenuCustom;
	private var dadCharDropDown:FlxUIDropDownMenuCustom;
	private var gfCharDropDown:FlxUIDropDownMenuCustom;
	private var bfCharDropDown:FlxUIDropDownMenuCustom;
	private var addCharDropDown:FlxUIDropDownMenuCustom;
	private var currentStageName:String = 'stage';
	private var stageData:StageFile;

	private var bgLayer:FlxSprite;
	private var defaultStageBack:FlxSprite;
	private var defaultStageFront:FlxSprite;
	private var cobbleSky:BGSprite;
	private var cobbleClouds:FlxBackdrop;
	private var cobbleMid:BGSprite;
	private var cobbleFore:BGSprite;
	private var bfMarker:FlxSprite;
	private var dadMarker:FlxSprite;
	private var gfMarker:FlxSprite;
	private var markerLabels:Array<FlxText> = [];
	private var selectedMarker:Int = -1;
	private var selectedTarget:String = 'bf';
	private var previewDad:Character;
	private var previewGF:Character;
	private var previewBF:Boyfriend;
	private var extraCharacters:Array<Character> = [];
	private var selectionOutline:Array<FlxSprite> = [];

	private var uiBox:FlxUITabMenu;
	private var statusText:FlxText;

	private var bfX:FlxUINumericStepper;
	private var bfY:FlxUINumericStepper;
	private var dadX:FlxUINumericStepper;
	private var dadY:FlxUINumericStepper;
	private var gfX:FlxUINumericStepper;
	private var gfY:FlxUINumericStepper;

	private var camBfX:FlxUINumericStepper;
	private var camBfY:FlxUINumericStepper;
	private var camDadX:FlxUINumericStepper;
	private var camDadY:FlxUINumericStepper;
	private var camGfX:FlxUINumericStepper;
	private var camGfY:FlxUINumericStepper;
	private var zoomStepper:FlxUINumericStepper;
	private var camSpeedStepper:FlxUINumericStepper;

	private var hideGFCheck:FlxUICheckBox;
	private var hideOppCheck:FlxUICheckBox;
	private var flipBfCheck:FlxUICheckBox;
	private var skyXStepper:FlxUINumericStepper;
	private var skyYStepper:FlxUINumericStepper;
	private var cloudsXStepper:FlxUINumericStepper;
	private var cloudsYStepper:FlxUINumericStepper;
	private var midXStepper:FlxUINumericStepper;
	private var midYStepper:FlxUINumericStepper;
	private var foreXStepper:FlxUINumericStepper;
	private var foreYStepper:FlxUINumericStepper;
	private var cloudSpeedStepper:FlxUINumericStepper;

	private var camFollow:FlxObject;
	private var undoStack:Array<String> = [];
	private var redoStack:Array<String> = [];
	private var historyLock:Bool = false;
	private var leftPanelBG:FlxSprite;
	private var bottomBarBG:FlxSprite;
	private var rightHeaderStage:FlxText;
	private var rightHeaderTabs:FlxText;
	private var leftSpriteTitle:FlxText;
	private var leftSpriteItems:Array<FlxText> = [];
	private var leftButtons:Array<FlxButton> = [];
	private var bottomHelpText:FlxText;
	private var bottomCamText:FlxText;

	override function create()
	{
		#if desktop
		DiscordClient.changePresence('Stage Editor', null);
		#end

		camEditor = new FlxCamera();
		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		FlxG.cameras.reset(camEditor);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.setDefaultDrawTarget(camEditor, true);

		bgLayer = new FlxSprite().makeGraphic(5000, 2500, 0xFF000000);
		bgLayer.x = -1800;
		bgLayer.y = -900;
		add(bgLayer);

		defaultStageBack = new FlxSprite(-600, -200).loadGraphic(Paths.image('stageback'));
		add(defaultStageBack);
		defaultStageFront = new FlxSprite(-650, 600).loadGraphic(Paths.image('stagefront'));
		defaultStageFront.setGraphicSize(Std.int(defaultStageFront.width * 1.1));
		defaultStageFront.updateHitbox();
		add(defaultStageFront);

		cobbleSky = new BGSprite('cobble_creek/BG/sky', 0, 0, 0.15, 0.15);
		cobbleSky.visible = false;
		add(cobbleSky);
		cobbleClouds = new FlxBackdrop(Paths.image('cobble_creek/BG/Clouds'), FlxAxes.X);
		cobbleClouds.scrollFactor.set(0.3, 0.3);
		cobbleClouds.visible = false;
		add(cobbleClouds);
		cobbleMid = new BGSprite('cobble_creek/BG/Midground', 0, 0, 0.65, 0.65, ['Midground idle_mid'], true);
		cobbleMid.visible = false;
		add(cobbleMid);
		cobbleFore = new BGSprite('cobble_creek/BG/Foreground', 0, 0, 0.9, 0.9, ['Foreground idle_FG'], true);
		cobbleFore.visible = false;
		add(cobbleFore);

		bfMarker = makeMarker(0xFF3EA6FF, 'BF');
		dadMarker = makeMarker(0xFFFF5050, 'DAD');
		gfMarker = makeMarker(0xFFFF7CCF, 'GF');
		createSelectionOutline();

		camFollow = new FlxObject(0, 0, 2, 2);
		add(camFollow);
		FlxG.camera.follow(camFollow);

		buildPsychLikeSkin();
		buildUI();
		statusText = new FlxText(10, 8, FlxG.width - 20, 'ESC Back | IJKL camera | Q/E zoom | Arrows move selected | Right-click drag selected | Ctrl+Z/Y undo-redo | 1-7 select target', 16);
		statusText.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		statusText.cameras = [camHUD];
		add(statusText);

		reloadStageList();
		reloadCharacterList();
		loadStage(currentStageName);
		FlxG.mouse.visible = true;

		super.create();
	}

	private function makeMarker(color:Int, label:String):FlxSprite
	{
		var marker = new FlxSprite().makeGraphic(40, 90, color);
		marker.alpha = 0.85;
		add(marker);

		var txt = new FlxText(0, 0, 0, label, 16);
		txt.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.cameras = [camEditor];
		markerLabels.push(txt);
		add(txt);
		return marker;
	}

	private function buildUI():Void
	{
		var tabs = [{name: 'Stage', label: 'Stage'}, {name: 'Layers', label: 'Layers'}];
		uiBox = new FlxUITabMenu(null, tabs, true);
		uiBox.resize(430, 560);
		uiBox.x = FlxG.width - 440;
		uiBox.y = 70;
		uiBox.cameras = [camHUD];
		add(uiBox);

		var group = new FlxUI(null, uiBox);
		group.name = 'Stage';

		stageDropDown = new FlxUIDropDownMenuCustom(10, 32, FlxUIDropDownMenuCustom.makeStrIdLabelArray(['stage'], true), function(id:String)
		{
			var idx = Std.parseInt(id);
			if (idx == null || idx < 0 || idx >= stageNames.length) return;
			loadStage(stageNames[idx]);
		});
		group.add(new FlxText(10, 10, 0, 'Stage:'));

		var saveBtn = new flixel.ui.FlxButton(302, 520, 'Save', function() saveStage());
		var reloadBtn = new flixel.ui.FlxButton(230, 30, 'Reload', function() loadStage(currentStageName));
		var templateBtn = new flixel.ui.FlxButton(230, 58, 'Load Template', function() loadStage('stage'));
		group.add(saveBtn);
		group.add(reloadBtn);
		group.add(templateBtn);

		group.add(new FlxText(10, 92, 0, 'Character Positions:'));
		bfX = new FlxUINumericStepper(10, 128, 1, 770, -5000, 5000, 0);
		bfY = new FlxUINumericStepper(110, 128, 1, 100, -5000, 5000, 0);
		dadX = new FlxUINumericStepper(10, 164, 1, 100, -5000, 5000, 0);
		dadY = new FlxUINumericStepper(110, 164, 1, 100, -5000, 5000, 0);
		gfX = new FlxUINumericStepper(10, 200, 1, 400, -5000, 5000, 0);
		gfY = new FlxUINumericStepper(110, 200, 1, 130, -5000, 5000, 0);

		group.add(new FlxText(10, 112, 0, 'Boyfriend:')); group.add(bfX); group.add(bfY);
		group.add(new FlxText(10, 148, 0, 'Opponent:')); group.add(dadX); group.add(dadY);
		group.add(new FlxText(10, 184, 0, 'Girlfriend:')); group.add(gfX); group.add(gfY);

		group.add(new FlxText(220, 92, 0, 'Camera Offsets:'));
		camDadX = new FlxUINumericStepper(220, 128, 1, 0, -2000, 2000, 0);
		camDadY = new FlxUINumericStepper(320, 128, 1, 0, -2000, 2000, 0);
		camGfX = new FlxUINumericStepper(220, 164, 1, 0, -2000, 2000, 0);
		camGfY = new FlxUINumericStepper(320, 164, 1, 0, -2000, 2000, 0);
		camBfX = new FlxUINumericStepper(220, 200, 1, 0, -2000, 2000, 0);
		camBfY = new FlxUINumericStepper(320, 200, 1, 0, -2000, 2000, 0);
		group.add(new FlxText(220, 112, 0, 'Opponent:')); group.add(camDadX); group.add(camDadY);
		group.add(new FlxText(220, 148, 0, 'Girlfriend:')); group.add(camGfX); group.add(camGfY);
		group.add(new FlxText(220, 184, 0, 'Boyfriend:')); group.add(camBfX); group.add(camBfY);

		group.add(new FlxText(10, 248, 0, 'Camera Data:'));
		zoomStepper = new FlxUINumericStepper(10, 284, 0.05, 0.9, 0.1, 4, 2);
		camSpeedStepper = new FlxUINumericStepper(140, 284, 0.1, 1, 0.1, 10, 2);
		group.add(new FlxText(10, 266, 0, 'Zoom:')); group.add(zoomStepper);
		group.add(new FlxText(140, 266, 0, 'Speed:')); group.add(camSpeedStepper);

		hideGFCheck = new FlxUICheckBox(10, 324, null, null, 'Hide Girlfriend?', 120);
		hideOppCheck = new FlxUICheckBox(160, 324, null, null, 'Hide Opponent?', 120);
		flipBfCheck = new FlxUICheckBox(300, 324, null, null, 'Flip BF', 100);
		group.add(hideGFCheck);
		group.add(hideOppCheck);
		group.add(flipBfCheck);

		dadCharDropDown = new FlxUIDropDownMenuCustom(10, 370, FlxUIDropDownMenuCustom.makeStrIdLabelArray(['dad'], true), function(id:String)
		{
			var idx = Std.parseInt(id);
			if (idx == null || idx < 0 || idx >= characterNames.length) return;
			pushUndoState();
			setPreviewDad(characterNames[idx]);
			applyValuesToPreview();
		});
		gfCharDropDown = new FlxUIDropDownMenuCustom(150, 370, FlxUIDropDownMenuCustom.makeStrIdLabelArray(['gf'], true), function(id:String)
		{
			var idx = Std.parseInt(id);
			if (idx == null || idx < 0 || idx >= characterNames.length) return;
			pushUndoState();
			setPreviewGF(characterNames[idx]);
			applyValuesToPreview();
		});
		bfCharDropDown = new FlxUIDropDownMenuCustom(290, 370, FlxUIDropDownMenuCustom.makeStrIdLabelArray(['bf'], true), function(id:String)
		{
			var idx = Std.parseInt(id);
			if (idx == null || idx < 0 || idx >= characterNames.length) return;
			pushUndoState();
			setPreviewBF(characterNames[idx]);
			applyValuesToPreview();
		});
		group.add(new FlxText(10, 352, 0, 'DAD'));
		group.add(new FlxText(150, 352, 0, 'GF'));
		group.add(new FlxText(290, 352, 0, 'BF'));
		group.add(dadCharDropDown);
		group.add(gfCharDropDown);
		group.add(bfCharDropDown);

		addCharDropDown = new FlxUIDropDownMenuCustom(10, 428, FlxUIDropDownMenuCustom.makeStrIdLabelArray(['bf'], true), function(id:String)
		{
			var idx = Std.parseInt(id);
			if (idx == null || idx < 0 || idx >= characterNames.length) return;
			addCharDropDown.selectedLabel = characterNames[idx];
		});
		var addCharButton = new FlxButton(190, 428, 'Add Character', function()
		{
			pushUndoState();
			var charName = addCharDropDown.selectedLabel;
			if (charName == null || charName.length < 1) charName = 'bf';
			var spawnX:Float = FlxG.camera.scroll.x + (FlxG.width * 0.5);
			var spawnY:Float = FlxG.camera.scroll.y + (FlxG.height * 0.5);
			var extra = createExtraCharacter(charName, spawnX, spawnY);
			selectedTarget = 'extra:' + (extraCharacters.length - 1);
			applyValuesToPreview();
		});
		group.add(new FlxText(10, 410, 0, 'Extra Character'));
		group.add(addCharDropDown);
		group.add(addCharButton);
		group.add(stageDropDown);

		uiBox.addGroup(group);

		var layerGroup = new FlxUI(null, uiBox);
		layerGroup.name = 'Layers';
		layerGroup.add(new FlxText(10, 8, 400, 'Cobble-Creek layer placement (used by gameplay):'));

		skyXStepper = new FlxUINumericStepper(10, 42, 1, 0, -5000, 5000, 0);
		skyYStepper = new FlxUINumericStepper(110, 42, 1, 0, -5000, 5000, 0);
		cloudsXStepper = new FlxUINumericStepper(10, 82, 1, 0, -5000, 5000, 0);
		cloudsYStepper = new FlxUINumericStepper(110, 82, 1, 0, -5000, 5000, 0);
		midXStepper = new FlxUINumericStepper(10, 122, 1, 0, -5000, 5000, 0);
		midYStepper = new FlxUINumericStepper(110, 122, 1, 0, -5000, 5000, 0);
		foreXStepper = new FlxUINumericStepper(10, 162, 1, 0, -5000, 5000, 0);
		foreYStepper = new FlxUINumericStepper(110, 162, 1, 0, -5000, 5000, 0);
		cloudSpeedStepper = new FlxUINumericStepper(10, 214, 1, -22, -500, 500, 0);

		layerGroup.add(new FlxText(10, 26, 0, 'Sky X/Y')); layerGroup.add(skyXStepper); layerGroup.add(skyYStepper);
		layerGroup.add(new FlxText(10, 66, 0, 'Clouds X/Y')); layerGroup.add(cloudsXStepper); layerGroup.add(cloudsYStepper);
		layerGroup.add(new FlxText(10, 106, 0, 'Mid X/Y')); layerGroup.add(midXStepper); layerGroup.add(midYStepper);
		layerGroup.add(new FlxText(10, 146, 0, 'Fore X/Y')); layerGroup.add(foreXStepper); layerGroup.add(foreYStepper);
		layerGroup.add(new FlxText(10, 198, 0, 'Cloud Speed X')); layerGroup.add(cloudSpeedStepper);

		uiBox.addGroup(layerGroup);

		stageDropDown.dropPanel.cameras = [camHUD];
		dadCharDropDown.dropPanel.cameras = [camHUD];
		gfCharDropDown.dropPanel.cameras = [camHUD];
		bfCharDropDown.dropPanel.cameras = [camHUD];
		addCharDropDown.dropPanel.cameras = [camHUD];
		for (btn in stageDropDown.list) btn.cameras = [camHUD];
		for (btn in dadCharDropDown.list) btn.cameras = [camHUD];
		for (btn in gfCharDropDown.list) btn.cameras = [camHUD];
		for (btn in bfCharDropDown.list) btn.cameras = [camHUD];
		for (btn in addCharDropDown.list) btn.cameras = [camHUD];
	}

	private function buildPsychLikeSkin():Void
	{
		leftPanelBG = new FlxSprite(12, 72).makeGraphic(380, 252, 0x66000000);
		leftPanelBG.cameras = [camHUD];
		add(leftPanelBG);

		leftSpriteTitle = new FlxText(36, 84, 180, 'Sprite List', 20);
		leftSpriteTitle.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		leftSpriteTitle.cameras = [camHUD];
		add(leftSpriteTitle);

		var labels = ['• Boyfriend', '• Opponent', '• Girlfriend'];
		for (i in 0...labels.length)
		{
			var item = new FlxText(34, 118 + i * 34, 220, labels[i], 20);
			item.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			item.cameras = [camHUD];
			leftSpriteItems.push(item);
			add(item);
		}

		var btnData:Array<Dynamic> = [
			{x: 290, y: 92, label: 'Move Up', color: 0xFFB0B0B0},
			{x: 290, y: 128, label: 'Move Down', color: 0xFFB0B0B0},
			{x: 290, y: 164, label: 'New', color: 0xFF00AA00},
			{x: 290, y: 200, label: 'Duplicate', color: 0xFF0044FF},
			{x: 290, y: 236, label: 'Delete', color: 0xFFFF2222}
		];
		for (entry in btnData)
		{
			var btn = new FlxButton(entry.x, entry.y, entry.label, function() {
				if (statusText != null) statusText.text = 'UI action buttons are visual in this build; core stage placement is fully functional.';
			});
			btn.cameras = [camHUD];
			btn.color = entry.color;
			leftButtons.push(btn);
			add(btn);
		}

		rightHeaderStage = new FlxText(FlxG.width - 230, 62, 180, 'Stage', 20);
		rightHeaderStage.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		rightHeaderStage.cameras = [camHUD];
		add(rightHeaderStage);

		rightHeaderTabs = new FlxText(FlxG.width - 230, 116, 180, 'Meta   Data   Object', 16);
		rightHeaderTabs.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		rightHeaderTabs.cameras = [camHUD];
		add(rightHeaderTabs);

		bottomBarBG = new FlxSprite(0, FlxG.height - 76).makeGraphic(FlxG.width, 76, 0x66000000);
		bottomBarBG.cameras = [camHUD];
		add(bottomBarBG);

		bottomCamText = new FlxText(24, FlxG.height - 58, 340, 'Camera Target\n◉ Opponent     ○ Boyfriend     ○ Girlfriend', 18);
		bottomCamText.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		bottomCamText.cameras = [camHUD];
		add(bottomCamText);

		bottomHelpText = new FlxText(0, FlxG.height - 40, FlxG.width, 'Press F1 for Help', 32);
		bottomHelpText.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		bottomHelpText.cameras = [camHUD];
		add(bottomHelpText);
	}

	private function reloadCharacterList():Void
	{
		characterNames = [];
		var loaded:Map<String, Bool> = new Map();
		var addName = function(name:String)
		{
			if (name == null) return;
			name = name.trim();
			if (name.length < 1) return;
			if (!loaded.exists(name)) {
				characterNames.push(name);
				loaded.set(name, true);
			}
		};

		addName('dad');
		addName('gf');
		addName('bf');
		try {
			for (name in CoolUtil.coolTextFile(Paths.txt('characterList'))) addName(name);
		} catch (e:Dynamic) {}

		dadCharDropDown.setData(FlxUIDropDownMenuCustom.makeStrIdLabelArray(characterNames, true));
		gfCharDropDown.setData(FlxUIDropDownMenuCustom.makeStrIdLabelArray(characterNames, true));
		bfCharDropDown.setData(FlxUIDropDownMenuCustom.makeStrIdLabelArray(characterNames, true));
		addCharDropDown.setData(FlxUIDropDownMenuCustom.makeStrIdLabelArray(characterNames, true));
	}

	private function reloadStageList():Void
	{
		stageNames = [];
		var loaded:Map<String, Bool> = new Map();
		var addName = function(name:String)
		{
			if (name == null) return;
			name = name.trim();
			if (name.length < 1) return;
			if (!loaded.exists(name)) {
				stageNames.push(name);
				loaded.set(name, true);
			}
		};

		addName('stage');
		for (name in CoolUtil.coolTextFile(Paths.txt('stageList'))) addName(name);

		stageDropDown.setData(FlxUIDropDownMenuCustom.makeStrIdLabelArray(stageNames, true));
		if (!loaded.exists(currentStageName)) currentStageName = stageNames[0];
		stageDropDown.selectedLabel = currentStageName;
	}

	private function loadStage(name:String):Void
	{
		historyLock = true;
		currentStageName = name;
		stageDropDown.selectedLabel = name;

		var loaded = StageData.getStageFile(name);
		if (loaded == null)
		{
			stageData = {
				directory: '',
				defaultZoom: 0.9,
				isPixelStage: false,
				boyfriend: [770, 100],
				girlfriend: [400, 130],
				opponent: [100, 100],
				hide_girlfriend: false,
				camera_boyfriend: [0, 0],
				camera_opponent: [0, 0],
				camera_girlfriend: [0, 0],
				camera_speed: 1
			};
		}
		else
		{
			stageData = loaded;
		}
		ensureStageDataDefaults();

		bfX.value = stageData.boyfriend[0];
		bfY.value = stageData.boyfriend[1];
		dadX.value = stageData.opponent[0];
		dadY.value = stageData.opponent[1];
		gfX.value = stageData.girlfriend[0];
		gfY.value = stageData.girlfriend[1];

		camBfX.value = stageData.camera_boyfriend[0];
		camBfY.value = stageData.camera_boyfriend[1];
		camDadX.value = stageData.camera_opponent[0];
		camDadY.value = stageData.camera_opponent[1];
		camGfX.value = stageData.camera_girlfriend[0];
		camGfY.value = stageData.camera_girlfriend[1];

		zoomStepper.value = stageData.defaultZoom;
		camSpeedStepper.value = (stageData.camera_speed != null ? stageData.camera_speed : 1);
		hideGFCheck.checked = stageData.hide_girlfriend;
		hideOppCheck.checked = (stageData.hide_opponent == true);
		flipBfCheck.checked = (stageData.flip_boyfriend == true);
		skyXStepper.value = stageData.cobble_sky[0];
		skyYStepper.value = stageData.cobble_sky[1];
		cloudsXStepper.value = stageData.cobble_clouds[0];
		cloudsYStepper.value = stageData.cobble_clouds[1];
		midXStepper.value = stageData.cobble_mid[0];
		midYStepper.value = stageData.cobble_mid[1];
		foreXStepper.value = stageData.cobble_fore[0];
		foreYStepper.value = stageData.cobble_fore[1];
		cloudSpeedStepper.value = stageData.cobble_cloud_speed;

		if (previewDad == null) setPreviewDad('dad');
		if (previewGF == null) setPreviewGF('gf');
		if (previewBF == null) setPreviewBF('bf');

		var dadChar:String = (Reflect.field(stageData, 'editor_dad') != null ? Reflect.field(stageData, 'editor_dad') : 'dad');
		var gfChar:String = (Reflect.field(stageData, 'editor_gf') != null ? Reflect.field(stageData, 'editor_gf') : 'gf');
		var bfChar:String = (Reflect.field(stageData, 'editor_bf') != null ? Reflect.field(stageData, 'editor_bf') : 'bf');
		setPreviewDad(dadChar);
		setPreviewGF(gfChar);
		setPreviewBF(bfChar);
		loadExtraCharactersFromStage();
		dadCharDropDown.selectedLabel = previewDad.curCharacter;
		gfCharDropDown.selectedLabel = previewGF.curCharacter;
		bfCharDropDown.selectedLabel = previewBF.curCharacter;

		applyValuesToPreview();
		FlxG.camera.zoom = zoomStepper.value;
		historyLock = false;
		undoStack = [];
		redoStack = [];
		pushUndoState();
		if (statusText != null) statusText.text = 'Loaded stage: ' + currentStageName.toUpperCase();
	}

	private function ensureStageDataDefaults():Void
	{
		if (stageData.boyfriend == null || stageData.boyfriend.length < 2) stageData.boyfriend = [770, 100];
		if (stageData.opponent == null || stageData.opponent.length < 2) stageData.opponent = [100, 100];
		if (stageData.girlfriend == null || stageData.girlfriend.length < 2) stageData.girlfriend = [400, 130];
		if (stageData.camera_boyfriend == null || stageData.camera_boyfriend.length < 2) stageData.camera_boyfriend = [0, 0];
		if (stageData.camera_opponent == null || stageData.camera_opponent.length < 2) stageData.camera_opponent = [0, 0];
		if (stageData.camera_girlfriend == null || stageData.camera_girlfriend.length < 2) stageData.camera_girlfriend = [0, 0];
		if (Reflect.field(stageData, 'defaultZoom') == null) stageData.defaultZoom = 0.9;
		if (stageData.camera_speed == null) stageData.camera_speed = 1;
		if (Reflect.field(stageData, 'hide_girlfriend') == null) stageData.hide_girlfriend = false;
		if (stageData.cobble_sky == null || stageData.cobble_sky.length < 2) stageData.cobble_sky = [0, 0];
		if (stageData.cobble_clouds == null || stageData.cobble_clouds.length < 2) stageData.cobble_clouds = [0, 0];
		if (stageData.cobble_mid == null || stageData.cobble_mid.length < 2) stageData.cobble_mid = [0, 0];
		if (stageData.cobble_fore == null || stageData.cobble_fore.length < 2) stageData.cobble_fore = [0, 0];
		if (stageData.cobble_cloud_speed == null) stageData.cobble_cloud_speed = -22;
	}

	private function applyValuesToPreview():Void
	{
		bfMarker.setPosition(bfX.value, bfY.value);
		dadMarker.setPosition(dadX.value, dadY.value);
		gfMarker.setPosition(gfX.value, gfY.value);
		if (previewBF != null) previewBF.setPosition(bfX.value, bfY.value);
		if (previewDad != null) previewDad.setPosition(dadX.value, dadY.value);
		if (previewGF != null) previewGF.setPosition(gfX.value, gfY.value);

		bfMarker.visible = true;
		dadMarker.visible = !hideOppCheck.checked;
		gfMarker.visible = !hideGFCheck.checked;
		if (previewBF != null)
		{
			previewBF.visible = true;
			previewBF.flipX = (flipBfCheck.checked ? !previewBF.originalFlipX : previewBF.originalFlipX);
		}
		if (previewDad != null) previewDad.visible = !hideOppCheck.checked;
		if (previewGF != null) previewGF.visible = !hideGFCheck.checked;

		markerLabels[0].setPosition(bfMarker.x, bfMarker.y - 18);
		markerLabels[1].setPosition(dadMarker.x, dadMarker.y - 18);
		markerLabels[2].setPosition(gfMarker.x, gfMarker.y - 18);
		markerLabels[0].visible = bfMarker.visible;
		markerLabels[1].visible = dadMarker.visible;
		markerLabels[2].visible = gfMarker.visible;

		var isCobble:Bool = (currentStageName == 'cobble-creek');
		defaultStageBack.visible = !isCobble;
		defaultStageFront.visible = !isCobble;
		cobbleSky.visible = isCobble;
		cobbleClouds.visible = isCobble;
		cobbleMid.visible = isCobble;
		cobbleFore.visible = isCobble;

		cobbleSky.setPosition(skyXStepper.value, skyYStepper.value);
		cobbleClouds.setPosition(cloudsXStepper.value, cloudsYStepper.value);
		cobbleClouds.velocity.x = cloudSpeedStepper.value;
		cobbleMid.setPosition(midXStepper.value, midYStepper.value);
		cobbleFore.setPosition(foreXStepper.value, foreYStepper.value);

		updateSelectionVisuals();

		camFollow.setPosition((bfMarker.x + dadMarker.x) * 0.5, (bfMarker.y + dadMarker.y) * 0.5 - 120);
	}

	private function setPreviewDad(charName:String):Void
	{
		var oldX:Float = (dadX != null ? dadX.value : (previewDad != null ? previewDad.x : 0));
		var oldY:Float = (dadY != null ? dadY.value : (previewDad != null ? previewDad.y : 0));
		if (previewDad != null)
		{
			remove(previewDad, true);
			previewDad.destroy();
		}
		previewDad = new Character(oldX, oldY, charName);
		add(previewDad);
	}

	private function setPreviewGF(charName:String):Void
	{
		var oldX:Float = (gfX != null ? gfX.value : (previewGF != null ? previewGF.x : 0));
		var oldY:Float = (gfY != null ? gfY.value : (previewGF != null ? previewGF.y : 0));
		if (previewGF != null)
		{
			remove(previewGF, true);
			previewGF.destroy();
		}
		previewGF = new Character(oldX, oldY, charName);
		add(previewGF);
	}

	private function setPreviewBF(charName:String):Void
	{
		var oldX:Float = (bfX != null ? bfX.value : (previewBF != null ? previewBF.x : 0));
		var oldY:Float = (bfY != null ? bfY.value : (previewBF != null ? previewBF.y : 0));
		if (previewBF != null)
		{
			remove(previewBF, true);
			previewBF.destroy();
		}
		previewBF = new Boyfriend(oldX, oldY, charName);
		add(previewBF);
	}

	private function createExtraCharacter(charName:String, x:Float, y:Float):Character
	{
		var extra = new Character(x, y, charName);
		extraCharacters.push(extra);
		add(extra);
		return extra;
	}

	private function clearExtraCharacters():Void
	{
		for (extra in extraCharacters)
		{
			remove(extra, true);
			extra.destroy();
		}
		extraCharacters = [];
	}

	private function getExtraCharactersSnapshot():Array<Dynamic>
	{
		var arr:Array<Dynamic> = [];
		for (extra in extraCharacters)
		{
			arr.push({char: extra.curCharacter, x: extra.x, y: extra.y});
		}
		return arr;
	}

	private function loadExtraCharactersFromStage():Void
	{
		clearExtraCharacters();
		var data:Dynamic = Reflect.field(stageData, 'editor_extraCharacters');
		if (data == null) return;
		for (entry in (cast data:Array<Dynamic>))
		{
			if (entry == null) continue;
			var charName:String = Reflect.field(entry, 'char');
			var ex:Float = Reflect.field(entry, 'x');
			var ey:Float = Reflect.field(entry, 'y');
			if (charName == null || charName.length < 1) charName = 'bf';
			createExtraCharacter(charName, ex, ey);
		}
	}

	private function createSelectionOutline():Void
	{
		for (i in 0...4)
		{
			var line = new FlxSprite().makeGraphic(1, 1, 0xFF00FF00);
			line.alpha = 0.95;
			add(line);
			selectionOutline.push(line);
		}
	}

	private function getSelectedSprite():FlxSprite
	{
		switch (selectedTarget)
		{
			case 'bf': return previewBF;
			case 'dad': return previewDad;
			case 'gf': return previewGF;
			case 'sky': return cobbleSky;
			case 'clouds': return cobbleClouds;
			case 'mid': return cobbleMid;
			case 'fore': return cobbleFore;
			default:
				if (selectedTarget != null && selectedTarget.startsWith('extra:'))
				{
					var idx = Std.parseInt(selectedTarget.substr(6));
					if (idx != null && idx >= 0 && idx < extraCharacters.length) return extraCharacters[idx];
				}
		}
		return null;
	}

	private function updateSelectionOutline():Void
	{
		var target = getSelectedSprite();
		if (target == null || !target.visible)
		{
			for (line in selectionOutline) line.visible = false;
			return;
		}

		var x = target.x;
		var y = target.y;
		var width:Int = Std.int(target.width);
		var height:Int = Std.int(target.height);
		var thickness:Int = Std.int(Math.max(1, 2 / FlxG.camera.zoom));

		selectionOutline[0].visible = selectionOutline[1].visible = selectionOutline[2].visible = selectionOutline[3].visible = true;
		selectionOutline[0].setPosition(x, y);
		selectionOutline[0].setGraphicSize(width, thickness);
		selectionOutline[0].updateHitbox();
		selectionOutline[1].setPosition(x, y + height - thickness);
		selectionOutline[1].setGraphicSize(width, thickness);
		selectionOutline[1].updateHitbox();
		selectionOutline[2].setPosition(x, y);
		selectionOutline[2].setGraphicSize(thickness, height);
		selectionOutline[2].updateHitbox();
		selectionOutline[3].setPosition(x + width - thickness, y);
		selectionOutline[3].setGraphicSize(thickness, height);
		selectionOutline[3].updateHitbox();

		for (line in selectionOutline)
		{
			line.scrollFactor.set(target.scrollFactor.x, target.scrollFactor.y);
		}
	}

	private function getSnapshot():String
	{
		var snap:Dynamic = {
			bf: [bfX.value, bfY.value],
			dad: [dadX.value, dadY.value],
			gf: [gfX.value, gfY.value],
			camBf: [camBfX.value, camBfY.value],
			camDad: [camDadX.value, camDadY.value],
			camGf: [camGfX.value, camGfY.value],
			zoom: zoomStepper.value,
			camSpeed: camSpeedStepper.value,
			hideGF: hideGFCheck.checked,
			hideOpp: hideOppCheck.checked,
			flipBf: flipBfCheck.checked,
			sky: [skyXStepper.value, skyYStepper.value],
			clouds: [cloudsXStepper.value, cloudsYStepper.value],
			mid: [midXStepper.value, midYStepper.value],
			fore: [foreXStepper.value, foreYStepper.value],
			cloudSpeed: cloudSpeedStepper.value,
			dadChar: (previewDad != null ? previewDad.curCharacter : 'dad'),
			gfChar: (previewGF != null ? previewGF.curCharacter : 'gf'),
			bfChar: (previewBF != null ? previewBF.curCharacter : 'bf'),
			extras: getExtraCharactersSnapshot()
		};
		return Json.stringify(snap);
	}

	private function applySnapshot(raw:String):Void
	{
		if (raw == null || raw.length < 1) return;
		var snap:Dynamic = Json.parse(raw);
		historyLock = true;
		bfX.value = snap.bf[0]; bfY.value = snap.bf[1];
		dadX.value = snap.dad[0]; dadY.value = snap.dad[1];
		gfX.value = snap.gf[0]; gfY.value = snap.gf[1];
		camBfX.value = snap.camBf[0]; camBfY.value = snap.camBf[1];
		camDadX.value = snap.camDad[0]; camDadY.value = snap.camDad[1];
		camGfX.value = snap.camGf[0]; camGfY.value = snap.camGf[1];
		zoomStepper.value = snap.zoom;
		camSpeedStepper.value = snap.camSpeed;
		hideGFCheck.checked = snap.hideGF;
		hideOppCheck.checked = snap.hideOpp;
		flipBfCheck.checked = snap.flipBf;
		skyXStepper.value = snap.sky[0]; skyYStepper.value = snap.sky[1];
		cloudsXStepper.value = snap.clouds[0]; cloudsYStepper.value = snap.clouds[1];
		midXStepper.value = snap.mid[0]; midYStepper.value = snap.mid[1];
		foreXStepper.value = snap.fore[0]; foreYStepper.value = snap.fore[1];
		cloudSpeedStepper.value = snap.cloudSpeed;
		setPreviewDad(snap.dadChar);
		setPreviewGF(snap.gfChar);
		setPreviewBF(snap.bfChar);
		clearExtraCharacters();
		if (snap.extras != null)
		{
			for (entry in (cast snap.extras:Array<Dynamic>))
			{
				if (entry == null) continue;
				var charName:String = Reflect.field(entry, 'char');
				var ex:Float = Reflect.field(entry, 'x');
				var ey:Float = Reflect.field(entry, 'y');
				if (charName == null || charName.length < 1) charName = 'bf';
				createExtraCharacter(charName, ex, ey);
			}
		}
		dadCharDropDown.selectedLabel = snap.dadChar;
		gfCharDropDown.selectedLabel = snap.gfChar;
		bfCharDropDown.selectedLabel = snap.bfChar;
		applyValuesToPreview();
		FlxG.camera.zoom = zoomStepper.value;
		historyLock = false;
	}

	private function pushUndoState():Void
	{
		if (historyLock) return;
		undoStack.push(getSnapshot());
		if (undoStack.length > 200) undoStack.shift();
		redoStack = [];
	}

	private function performUndo():Void
	{
		if (undoStack.length <= 1) return;
		var current = undoStack.pop();
		redoStack.push(current);
		applySnapshot(undoStack[undoStack.length - 1]);
	}

	private function performRedo():Void
	{
		if (redoStack.length < 1) return;
		var next = redoStack.pop();
		undoStack.push(next);
		applySnapshot(next);
	}

	private function updateSelectionVisuals():Void
	{
		bfMarker.alpha = (selectedTarget == 'bf') ? 1 : 0.75;
		dadMarker.alpha = (selectedTarget == 'dad') ? 1 : 0.75;
		gfMarker.alpha = (selectedTarget == 'gf') ? 1 : 0.75;
		if (leftSpriteItems != null && leftSpriteItems.length >= 3)
		{
			leftSpriteItems[0].color = (selectedTarget == 'bf') ? 0xFF66CCFF : FlxColor.WHITE;
			leftSpriteItems[1].color = (selectedTarget == 'dad') ? 0xFFFF7777 : FlxColor.WHITE;
			leftSpriteItems[2].color = (selectedTarget == 'gf') ? 0xFFFF9BE2 : FlxColor.WHITE;
		}
		if (bottomCamText != null)
		{
			var opp = (selectedTarget == 'dad') ? '◉' : '○';
			var bf = (selectedTarget == 'bf') ? '◉' : '○';
			var gf = (selectedTarget == 'gf') ? '◉' : '○';
			bottomCamText.text = 'Camera Target\n' + opp + ' Opponent     ' + bf + ' Boyfriend     ' + gf + ' Girlfriend';
		}

		if (cobbleSky != null) cobbleSky.alpha = (selectedTarget == 'sky') ? 1 : 0.92;
		if (cobbleClouds != null) cobbleClouds.alpha = (selectedTarget == 'clouds') ? 1 : 0.92;
		if (cobbleMid != null) cobbleMid.alpha = (selectedTarget == 'mid') ? 1 : 0.92;
		if (cobbleFore != null) cobbleFore.alpha = (selectedTarget == 'fore') ? 1 : 0.92;

		if (statusText != null)
		{
			statusText.text = 'ESC Back | IJKL camera | Q/E zoom | Arrows move selected | Right-click drag selected | 1-7 select target | Selected: ' + selectedTarget.toUpperCase();
		}
	}

	private function setSelectedTargetFromKey():Void
	{
		if (FlxG.keys.justPressed.ONE) selectedTarget = 'bf';
		if (FlxG.keys.justPressed.TWO) selectedTarget = 'dad';
		if (FlxG.keys.justPressed.THREE) selectedTarget = 'gf';
		if (FlxG.keys.justPressed.FOUR) selectedTarget = 'sky';
		if (FlxG.keys.justPressed.FIVE) selectedTarget = 'clouds';
		if (FlxG.keys.justPressed.SIX) selectedTarget = 'mid';
		if (FlxG.keys.justPressed.SEVEN) selectedTarget = 'fore';
	}

	private function moveSelectedTarget(dx:Float, dy:Float):Void
	{
		historyLock = true;
		switch (selectedTarget)
		{
			case 'bf':
				bfX.value += dx;
				bfY.value += dy;
			case 'dad':
				dadX.value += dx;
				dadY.value += dy;
			case 'gf':
				gfX.value += dx;
				gfY.value += dy;
			case 'sky':
				skyXStepper.value += dx;
				skyYStepper.value += dy;
			case 'clouds':
				cloudsXStepper.value += dx;
				cloudsYStepper.value += dy;
			case 'mid':
				midXStepper.value += dx;
				midYStepper.value += dy;
			case 'fore':
				foreXStepper.value += dx;
				foreYStepper.value += dy;
			default:
				if (selectedTarget != null && selectedTarget.startsWith('extra:'))
				{
					var idx = Std.parseInt(selectedTarget.substr(6));
					if (idx != null && idx >= 0 && idx < extraCharacters.length)
					{
						extraCharacters[idx].x += dx;
						extraCharacters[idx].y += dy;
					}
				}
		}
		historyLock = false;
		applyValuesToPreview();
	}

	private function pickTargetWithMouse():Void
	{
		for (i in 0...extraCharacters.length)
		{
			var idx = extraCharacters.length - 1 - i;
			var extra = extraCharacters[idx];
			if (extra != null && FlxG.mouse.overlaps(extra, camEditor)) { selectedTarget = 'extra:' + idx; return; }
		}

		if (FlxG.mouse.overlaps(bfMarker, camEditor)) { selectedTarget = 'bf'; return; }
		if (FlxG.mouse.overlaps(dadMarker, camEditor)) { selectedTarget = 'dad'; return; }
		if (FlxG.mouse.overlaps(gfMarker, camEditor)) { selectedTarget = 'gf'; return; }

		if (currentStageName == 'cobble-creek')
		{
			if (FlxG.mouse.overlaps(cobbleFore, camEditor)) { selectedTarget = 'fore'; return; }
			if (FlxG.mouse.overlaps(cobbleMid, camEditor)) { selectedTarget = 'mid'; return; }
			if (FlxG.mouse.overlaps(cobbleClouds, camEditor)) { selectedTarget = 'clouds'; return; }
			if (FlxG.mouse.overlaps(cobbleSky, camEditor)) { selectedTarget = 'sky'; return; }
		}
	}

	private function saveStage():Void
	{
		if (previewDad != null) Reflect.setField(stageData, 'editor_dad', previewDad.curCharacter);
		if (previewGF != null) Reflect.setField(stageData, 'editor_gf', previewGF.curCharacter);
		if (previewBF != null) Reflect.setField(stageData, 'editor_bf', previewBF.curCharacter);
		stageData.boyfriend = [bfX.value, bfY.value];
		stageData.opponent = [dadX.value, dadY.value];
		stageData.girlfriend = [gfX.value, gfY.value];
		stageData.camera_boyfriend = [camBfX.value, camBfY.value];
		stageData.camera_opponent = [camDadX.value, camDadY.value];
		stageData.camera_girlfriend = [camGfX.value, camGfY.value];
		stageData.defaultZoom = zoomStepper.value;
		stageData.camera_speed = camSpeedStepper.value;
		stageData.hide_girlfriend = hideGFCheck.checked;
		stageData.hide_opponent = hideOppCheck.checked;
		stageData.flip_boyfriend = flipBfCheck.checked;
		stageData.cobble_sky = [skyXStepper.value, skyYStepper.value];
		stageData.cobble_clouds = [cloudsXStepper.value, cloudsYStepper.value];
		stageData.cobble_mid = [midXStepper.value, midYStepper.value];
		stageData.cobble_fore = [foreXStepper.value, foreYStepper.value];
		stageData.cobble_cloud_speed = cloudSpeedStepper.value;
		Reflect.setField(stageData, 'editor_extraCharacters', getExtraCharactersSnapshot());

		var data:String = Json.stringify(stageData, '\t');
		#if sys
		var path = Paths.getPreloadPath('stages/' + currentStageName + '.json');
		File.saveContent(path, data);
		statusText.text = 'Saved: ' + path;
		#end
	}

	override function getEvent(id:String, sender:Dynamic, data:Dynamic, ?params:Array<Dynamic>):Void
	{
		if (id == FlxUICheckBox.CLICK_EVENT)
		{
			pushUndoState();
			applyValuesToPreview();
			return;
		}
		if(id == FlxUINumericStepper.CHANGE_EVENT)
		{
			pushUndoState();
			if (sender == zoomStepper) FlxG.camera.zoom = zoomStepper.value;
			applyValuesToPreview();
		}
	}

	override function update(elapsed:Float)
	{
		if (controls.BACK)
		{
			MusicBeatState.switchState(new MasterEditorMenu());
			return;
		}

		if (FlxG.keys.pressed.I) camFollow.y -= 500 * elapsed;
		if (FlxG.keys.pressed.K) camFollow.y += 500 * elapsed;
		if (FlxG.keys.pressed.J) camFollow.x -= 500 * elapsed;
		if (FlxG.keys.pressed.L) camFollow.x += 500 * elapsed;
		if (FlxG.keys.pressed.Q) FlxG.camera.zoom = Math.max(0.1, FlxG.camera.zoom - elapsed * FlxG.camera.zoom);
		if (FlxG.keys.pressed.E) FlxG.camera.zoom = Math.min(4, FlxG.camera.zoom + elapsed * FlxG.camera.zoom);
		if (FlxG.keys.justPressed.R) FlxG.camera.zoom = zoomStepper.value;
		if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.Z) performUndo();
		if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.Y) performRedo();

		setSelectedTargetFromKey();

		if (FlxG.mouse.justPressed)
		{
			pickTargetWithMouse();
			selectedMarker = -1;
			if (FlxG.mouse.overlaps(bfMarker, camEditor)) selectedMarker = 0;
			else if (FlxG.mouse.overlaps(dadMarker, camEditor)) selectedMarker = 1;
			else if (FlxG.mouse.overlaps(gfMarker, camEditor)) selectedMarker = 2;
			if (selectedMarker != -1) pushUndoState();
		}
		if (FlxG.mouse.pressed && selectedMarker != -1)
		{
			var mx = FlxG.mouse.getWorldPosition(camEditor).x - 20;
			var my = FlxG.mouse.getWorldPosition(camEditor).y - 45;
			historyLock = true;
			switch (selectedMarker)
			{
				case 0:
					bfX.value = mx;
					bfY.value = my;
				case 1:
					dadX.value = mx;
					dadY.value = my;
				case 2:
					gfX.value = mx;
					gfY.value = my;
			}
			historyLock = false;
			applyValuesToPreview();
		}
		if (FlxG.mouse.justReleased) selectedMarker = -1;

		var moveStep:Float = FlxG.keys.pressed.SHIFT ? 4 : 1;
		if (FlxG.keys.pressed.CONTROL) moveStep = 0.25;

		var moveX:Float = 0;
		var moveY:Float = 0;
		if (FlxG.keys.justPressed.LEFT) moveX -= moveStep;
		if (FlxG.keys.justPressed.RIGHT) moveX += moveStep;
		if (FlxG.keys.justPressed.UP) moveY -= moveStep;
		if (FlxG.keys.justPressed.DOWN) moveY += moveStep;
		if (moveX != 0 || moveY != 0) {
			pushUndoState();
			moveSelectedTarget(moveX, moveY);
		}

		if (FlxG.mouse.pressedRight && (FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0))
		{
			if (FlxG.mouse.justPressedRight) pushUndoState();
			var dragMult:Float = FlxG.keys.pressed.CONTROL ? 0.25 : 1;
			moveSelectedTarget(FlxG.mouse.deltaScreenX * dragMult, FlxG.mouse.deltaScreenY * dragMult);
		}

		updateSelectionVisuals();
		updateSelectionOutline();

		super.update(elapsed);
	}
}
