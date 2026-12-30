package api.mods;

class ModLog
{
	static var counts:Map<String, Int> = [];
	static var order:Array<String> = [];
	static var hooked:Bool = false;

	public static function once(message:String):Bool
	{
		hook();
		var count = counts.get(message) ?? 0;
		counts.set(message, count + 1);
		if(count > 0) return false;
		order.push(message);
		return true;
	}

	public static function hook()
	{
		if(hooked) return;
		hooked = true;
		FlxG.signals.preStateSwitch.add(flush);
	}

	public static function flush()
	{
		#if MODS_ALLOWED
		var mod = Mods.currentModDirectory;
		if(order.length > 0 && mod != null && mod.length > 0)
		{
			try File.saveContent(Paths.mods('$mod/codename_log.txt'), [for(message in order) '[x${counts.get(message)}] $message'].join('\n'))
			catch(e:Dynamic) trace('Could not save the mod log: $e');
		}
		ModAssets.clear();
		#end
		counts = [];
		order = [];
		ModEvents.clear();
		CompatFields.clear();
	}
}
