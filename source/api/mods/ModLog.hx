package api.mods;

class ModLog
{
	static var seen:Map<String, Bool> = [];
	static var started:Map<String, Bool> = [];
	static var hooked:Bool = false;

	public static function once(message:String):Bool
	{
		hook();
		if(seen.exists(message)) return false;
		seen.set(message, true);
		save(message);
		return true;
	}

	public static function hook()
	{
		if(hooked) return;
		hooked = true;
		FlxG.signals.preStateSwitch.add(flush);
	}

	static function save(message:String)
	{
		#if MODS_ALLOWED
		var root = Paths.mods();
		var mod = Mods.currentModDirectory;
		var start = message.indexOf(root);
		if(start > -1)
		{
			var parts = message.substr(start + root.length).split('/');
			if(parts.length > 1 && !Mods.ignoreModFolders.contains(parts[0])) mod = parts[0];
		}
		var folder = mod != null && mod.length > 0 && FileSystem.exists(root + mod) ? root + '$mod/' : root;
		var path = folder + 'script_log.txt';
		try
		{
			if(!started.exists(path))
			{
				File.saveContent(path, '');
				started.set(path, true);
			}
			var output = File.append(path, false);
			output.writeString(message + '\n');
			output.close();
		}
		catch(e:Dynamic)
			trace('Could not save the script log: $e');
		#end
	}

	public static function flush()
	{
		#if MODS_ALLOWED
		ModAssets.clear();
		#end
		seen = [];
		ModEvents.clear();
		CompatFields.clear();
	}
}
