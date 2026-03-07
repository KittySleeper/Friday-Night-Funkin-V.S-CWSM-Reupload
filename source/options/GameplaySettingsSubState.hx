package options;

#if desktop
import Discord.DiscordClient;
#end

class GameplaySettingsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Gameplay';
		rpcTitle = 'Gameplay Settings Menu';

		var option:Option = new Option('Middle Scroll',
			'If on, your notes are centered and opponent notes are moved to the sides.',
			'middleScroll',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Ghost Tapping',
			'If on, pressing keys with no notes won\'t cause a miss.',
			'ghostTapping',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Down Scroll',
			'If on, notes scroll down instead of up.',
			'downScroll',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Disable Reset Button',
			'If on, disables pressing the reset key to instantly lose.',
			'noReset',
			'bool',
			false);
		addOption(option);

		super();
	}
}
