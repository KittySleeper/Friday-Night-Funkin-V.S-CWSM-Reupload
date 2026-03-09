package;

import Section.SwagSection;
import haxe.Json;
import haxe.format.JsonParser;
import lime.utils.Assets;

#if sys
import sys.io.File;
import sys.FileSystem;
#end

using StringTools;

typedef SwagSong =
{
	var song:String;
	var notes:Array<SwagSection>;
	var events:Array<Dynamic>;
	var bpm:Float;
	var needsVoices:Bool;
	var speed:Float;

	var player1:String;
	var player2:String;
	var gfVersion:String;
	var stage:String;

	var arrowSkin:String;
	var splashSkin:String;
	var ?playerArrowSkin:String;
	var ?playerArrowSkinEnds:String;
	var ?opponentArrowSkin:String;
	var ?opponentArrowSkinEnds:String;
	var validScore:Bool;
	// Enables Mechi-style camera override for this chart only (set via Chart Editor).
	var ?mechiCam:Bool;
}

class Song
{
	public static var lastLoadError:String = null;
	public var song:String;
	public var notes:Array<SwagSection>;
	public var events:Array<Dynamic>;
	public var bpm:Float;
	public var needsVoices:Bool = true;
	public var arrowSkin:String;
	public var splashSkin:String;
	public var playerArrowSkin:String = '';
	public var playerArrowSkinEnds:String = '';
	public var opponentArrowSkin:String = '';
	public var opponentArrowSkinEnds:String = '';
	public var speed:Float = 1;
	public var stage:String;
	public var player1:String = 'bf';
	public var player2:String = 'dad';
	public var gfVersion:String = 'gf';

	private static function onLoadJson(songJson:Dynamic) // Convert old charts to newest format
	{
		if(songJson.gfVersion == null)
		{
			songJson.gfVersion = songJson.player3;
			songJson.player3 = null;
		}

		if(songJson.playerArrowSkin == null) songJson.playerArrowSkin = '';
		if(songJson.playerArrowSkinEnds == null) songJson.playerArrowSkinEnds = '';
		if(songJson.opponentArrowSkin == null) songJson.opponentArrowSkin = '';
		if(songJson.opponentArrowSkinEnds == null) songJson.opponentArrowSkinEnds = '';

		if(songJson.events == null)
		{
			songJson.events = [];
			for (secNum in 0...songJson.notes.length)
			{
				var sec:SwagSection = songJson.notes[secNum];

				var i:Int = 0;
				var notes:Array<Dynamic> = sec.sectionNotes;
				var len:Int = notes.length;
				while(i < len)
				{
					var note:Array<Dynamic> = notes[i];
					if(note[1] < 0)
					{
						songJson.events.push([note[0], [[note[2], note[3], note[4]]]]);
						notes.remove(note);
						len = notes.length;
					}
					else i++;
				}
			}
		}
	}

	public function new(song, notes, bpm)
	{
		this.song = song;
		this.notes = notes;
		this.bpm = bpm;
	}

	public static function loadFromJson(jsonInput:String, ?folder:String):SwagSong
	{
		lastLoadError = null;
		var rawJson = null;
		
		var formattedFolder:String = Paths.formatToSongPath(folder);
		var formattedSong:String = Paths.formatToSongPath(jsonInput);
		#if MODS_ALLOWED
		// Use secret_song folder for floyd, try difficulty-specific file first
		var moddyFile:String = null;
		if (formattedFolder == 'floyd' || formattedSong == 'floyd') {
			var diffFile = 'assets/preload/secret_song/data/floyd/floyd-' + formattedSong + '.json';
			var srcDiffFile = '../../assets/preload/secret_song/data/floyd/floyd-' + formattedSong + '.json';
			trace('Trying secret song diff file: ' + diffFile);
			if (FileSystem.exists(diffFile)) {
				moddyFile = diffFile;
			} else if (FileSystem.exists(srcDiffFile)) {
				moddyFile = srcDiffFile;
				trace('Found in source dir: ' + srcDiffFile);
			} else {
				moddyFile = 'assets/preload/secret_song/data/floyd/floyd.json';
				var srcBaseFile = '../../assets/preload/secret_song/data/floyd/floyd.json';
				trace('Falling back to: ' + moddyFile);
				if (!FileSystem.exists(moddyFile) && FileSystem.exists(srcBaseFile)) {
					moddyFile = srcBaseFile;
					trace('Found base in source dir: ' + srcBaseFile);
				}
			}
		} else {
			moddyFile = Paths.modsJson(formattedFolder + '/' + formattedSong);
		}
		trace('Final moddyFile to check: ' + moddyFile);
		trace('Absolute path: ' + Sys.getCwd() + '/' + moddyFile);
		if(FileSystem.exists(moddyFile)) {
			rawJson = File.getContent(moddyFile).trim();
		} else {
			trace('File does not exist: ' + moddyFile);
		}
		#end

		if(rawJson == null) {
			#if sys
			// Use secret_song folder for floyd, try difficulty-specific file first
			if (formattedFolder == 'floyd' || formattedSong == 'floyd') {
				var diffFile = 'assets/preload/secret_song/data/floyd/floyd-' + formattedSong + '.json';
				var srcDiffFile = '../../assets/preload/secret_song/data/floyd/floyd-' + formattedSong + '.json';
				trace('Trying secret song diff file: ' + diffFile);
				if (FileSystem.exists(diffFile)) {
					rawJson = File.getContent(diffFile).trim();
				} else if (FileSystem.exists(srcDiffFile)) {
					rawJson = File.getContent(srcDiffFile).trim();
					trace('Found in source dir: ' + srcDiffFile);
				} else if (FileSystem.exists('assets/preload/secret_song/data/floyd/floyd.json')) {
					rawJson = File.getContent('assets/preload/secret_song/data/floyd/floyd.json').trim();
					trace('Falling back to: assets/preload/secret_song/data/floyd/floyd.json');
				} else {
					var srcBaseFile = '../../assets/preload/secret_song/data/floyd/floyd.json';
					if (FileSystem.exists(srcBaseFile)) {
						rawJson = File.getContent(srcBaseFile).trim();
						trace('Found base in source dir: ' + srcBaseFile);
					} else {
						trace('No secret song JSON found for floyd! Checked: ' + diffFile + ', ' + srcDiffFile + ', and floyd.json');
						rawJson = null;
					}
				}
			} else {
				// Desktop/native targets: charts usually exist as real files in the export folder.
				// Paths.json() may return a library-prefixed ID (ex: "week1:assets/week1/data/..."),
				// so strip that before checking the filesystem.
				var chartAssetPath:String = Paths.json(formattedFolder + '/' + formattedSong);
				var diskPath:String = chartAssetPath;
				var colonIndex:Int = diskPath.indexOf(':');
				if (colonIndex != -1) diskPath = diskPath.substr(colonIndex + 1);
				if (FileSystem.exists(diskPath)) {
					rawJson = File.getContent(diskPath).trim();
				} else if (FileSystem.exists('./' + diskPath)) {
					rawJson = File.getContent('./' + diskPath).trim();
				} else {
					rawJson = null;
				}
			}
			#else
			if (formattedFolder == 'floyd' || formattedSong == 'floyd') {
				var diffFile = 'assets/preload/secret_song/data/floyd/floyd-' + formattedSong + '.json';
				trace('Trying secret song diff file: ' + diffFile);
				if (Assets.exists(diffFile)) {
					rawJson = Assets.getText(diffFile).trim();
				} else if (Assets.exists('assets/preload/secret_song/data/floyd/floyd.json')) {
					rawJson = Assets.getText('assets/preload/secret_song/data/floyd/floyd.json').trim();
					trace('Falling back to: assets/preload/secret_song/data/floyd/floyd.json');
				} else {
					trace('No secret song JSON found for floyd! Checked: ' + diffFile + ' and floyd.json');
					rawJson = null;
				}
			} else {
				var chartAssetPath:String = Paths.json(formattedFolder + '/' + formattedSong);
				if (Assets.exists(chartAssetPath)) {
					rawJson = Assets.getText(chartAssetPath).trim();
				} else {
					rawJson = null;
				}
			}
			#end
		}

		if (rawJson == null)
		{
			lastLoadError = 'Could not find chart JSON for "' + formattedFolder + '/' + formattedSong + '".';
			return null;
		}

		while (rawJson.length > 0 && !rawJson.endsWith("}"))
		{
			rawJson = rawJson.substr(0, rawJson.length - 1);
			// LOL GOING THROUGH THE BULLSHIT TO CLEAN IDK WHATS STRANGE
		}
		if (rawJson.length <= 0)
		{
			lastLoadError = 'Chart JSON for "' + formattedFolder + '/' + formattedSong + '" was empty/corrupted.';
			return null;
		}

		// FIX THE CASTING ON WINDOWS/NATIVE
		// Windows???
		// trace(songData);

		// trace('LOADED FROM JSON: ' + songData.notes);
		/* 
			for (i in 0...songData.notes.length)
			{
				trace('LOADED FROM JSON: ' + songData.notes[i].sectionNotes);
				// songData.notes[i].sectionNotes = songData.notes[i].sectionNotes
			}

				daNotes = songData.notes;
				daSong = songData.song;
				daBpm = songData.bpm; */

		try
		{
			var songJson:Dynamic = parseJSONshit(rawJson);
			if(songJson == null) {
				lastLoadError = 'Chart JSON for "' + formattedFolder + '/' + formattedSong + '" could not be parsed.';
				return null;
			}
			if(jsonInput != 'events') StageData.loadDirectory(songJson);
			onLoadJson(songJson);
			return songJson;
		}
		catch(e:Dynamic)
		{
			lastLoadError = 'Chart JSON for "' + formattedFolder + '/' + formattedSong + '" is invalid: ' + Std.string(e);
			return null;
		}
	}

	public static function parseJSONshit(rawJson:String):SwagSong
	{
		var swagShit:SwagSong = cast Json.parse(rawJson).song;
		swagShit.validScore = true;
		return swagShit;
	}
}

