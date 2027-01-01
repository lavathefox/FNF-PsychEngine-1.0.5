package api.android;

@:keep
class DeviceAPI
{
	public static function isAndroid():Bool
		return #if android true #else false #end;

	public static function isTablet():Bool
		return #if android mobile.AndroidAPI.isTablet() #else false #end;

	public static function vibrate(milliseconds:Int = 50)
	{
		#if android
		mobile.AndroidAPI.vibrate(milliseconds);
		#end
	}

	public static function toast(message:String)
	{
		#if android
		mobile.AndroidAPI.toast(message);
		#else
		trace(message);
		#end
	}

	public static function getLastCrash():String
		return CrashReport.lastReport;

	public static function getStoragePath():String
		return #if sys Sys.getCwd() #else '' #end;

	#if LUA_ALLOWED
	public static function implement(funk:psychlua.FunkinLua)
	{
		var lua = funk.lua;
		Lua_helper.add_callback(lua, 'isAndroid', function() return isAndroid());
		Lua_helper.add_callback(lua, 'isTablet', function() return isTablet());
		Lua_helper.add_callback(lua, 'deviceVibrate', function(?milliseconds:Int = 50) vibrate(milliseconds));
		Lua_helper.add_callback(lua, 'deviceToast', function(message:String) toast(message));
		Lua_helper.add_callback(lua, 'getLastCrash', function() return getLastCrash());
		Lua_helper.add_callback(lua, 'getStoragePath', function() return getStoragePath());
	}
	#end
}
