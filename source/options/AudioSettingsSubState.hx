package options;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.util.FlxColor;

class AudioSettingsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Music & Sounds';
		rpcTitle = 'Music & Sounds Settings Menu';

		var option:Option = new Option('Master Volume',
			'Controls the overall game volume.',
			'soundVolume',
			'percent',
			0.5);
		option.changeValue = 0.05;
		option.scrollSpeed = 2;
		option.onChange = onChangeAudio;
		addOption(option);

		var option:Option = new Option('Music Volume',
			'Controls the volume of menu/game music.',
			'musicVolume',
			'percent',
			0.25);
		option.changeValue = 0.05;
		option.scrollSpeed = 2;
		option.onChange = onChangeAudio;
		addOption(option);

		var option:Option = new Option('In-Game Music Volume',
			'Extra volume control for songs during gameplay.',
			'gameMusicVolume',
			'percent',
			1.0);
		option.changeValue = 0.05;
		option.scrollSpeed = 2;
		option.onChange = onChangeAudio;
		addOption(option);

		var option:Option = new Option('Sound Volume',
			'Controls the volume of sound effects (menu sounds, hitsounds, etc).',
			'sfxVolume',
			'percent',
			0.12);
		option.changeValue = 0.05;
		option.scrollSpeed = 2;
		option.onChange = onChangeAudio;
		addOption(option);

		var option:Option = new Option('Note Hit Sounds',
			'If off, disables the hitsound that plays when you hit notes.',
			'hitsoundEnabled',
			'bool',
			false);
		option.onChange = onChangeAudio;
		addOption(option);

		var option:Option = new Option('Hitsound Volume',
			'Controls how loud the hitsound is (if enabled).',
			'hitsoundVolume',
			'percent',
			0.0);
		option.changeValue = 0.05;
		option.scrollSpeed = 2;
		option.onChange = onChangeAudio;
		addOption(option);

		super();
		setMenuSizing(2.15, 22, 16);
	}

	private function onChangeAudio():Void
	{
		ClientPrefs.applyAudioSettings();
	}
}
