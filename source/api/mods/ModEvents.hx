package api.mods;

class ModEvents
{
	static var listeners:Map<String, Array<Dynamic>> = [];

	public static function on(name:String, callback:Dynamic)
	{
		var list = listeners.get(name);
		if(list == null) listeners.set(name, list = []);
		if(!list.contains(callback)) list.push(callback);
	}

	public static function off(name:String, callback:Dynamic)
	{
		var list = listeners.get(name);
		if(list != null) list.remove(callback);
	}

	public static function emit(name:String, ?args:Array<Dynamic>)
	{
		var list = listeners.get(name);
		if(list == null) return;
		for(callback in list.copy())
		{
			try Reflect.callMethod(null, callback, args ?? [])
			catch(e:Dynamic)
			{
				list.remove(callback);
				trace('Mod event "$name" failed: $e');
			}
		}
	}

	public static function clear()
		listeners = [];
}
