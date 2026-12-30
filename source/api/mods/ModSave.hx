package api.mods;

class ModSave
{
	static function bucket():Dynamic
	{
		if(FlxG.save.data.modSaves == null) FlxG.save.data.modSaves = {};
		var mod = Mods.currentModDirectory;
		if(mod == null || mod.length == 0) mod = 'global';
		var result:Dynamic = Reflect.field(FlxG.save.data.modSaves, mod);
		if(result == null)
		{
			result = {};
			Reflect.setField(FlxG.save.data.modSaves, mod, result);
		}
		return result;
	}

	public static function get(key:String, ?fallback:Dynamic):Dynamic
	{
		var data:Dynamic = bucket();
		return Reflect.hasField(data, key) ? Reflect.field(data, key) : fallback;
	}

	public static function set(key:String, value:Dynamic):Dynamic
	{
		Reflect.setField(bucket(), key, value);
		FlxG.save.flush();
		return value;
	}

	public static function remove(key:String)
	{
		Reflect.deleteField(bucket(), key);
		FlxG.save.flush();
	}
}
