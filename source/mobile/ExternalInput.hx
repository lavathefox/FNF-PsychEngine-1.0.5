package mobile;

#if mobile
class ExternalInput
{
	static inline final INTERVAL:Float = 0.5;

	public static var connected(default, null):Bool = false;
	static var timer:Float = 0;

	public static function hideTouch():Bool
		return connected && ClientPrefs.data.touchAutoHide;

	public static function update()
	{
		timer -= FlxG.elapsed;
		if(timer > 0) return;
		timer = INTERVAL;
		connected = check();
	}

	static function check():Bool
	{
		#if android
		return AndroidAPI.hasExternalInput();
		#else
		return FlxG.gamepads.numActiveGamepads > 0;
		#end
	}
}
#end
