package api.mods;

@:keep
class ModSwitchMenu extends MusicBeatSubstate
{
	override function create()
	{
		super.create();
		#if MODS_ALLOWED
		MusicBeatState.switchState(new states.ModsMenuState());
		#else
		close();
		#end
	}
}
