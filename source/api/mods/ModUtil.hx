package api.mods;

@:keep
class ModUtil
{
	public static function flxeaseFromString(ease:String, ?suffix:String = ''):Float->Float
	{
		if(ease == null || ease.toLowerCase() == 'linear') return FlxEase.linear;
		var found:Dynamic = Reflect.field(FlxEase, ease + (suffix ?? ''));
		return found ?? FlxEase.linear;
	}

	public static function bound(value:Float, min:Float, max:Float):Float
		return FlxMath.bound(value, min, max);

	public static function lerp(from:Float, to:Float, ratio:Float):Float
		return fpsLerp(from, to, ratio);

	public static function last(array:Array<Dynamic>):Dynamic
		return array == null || array.length == 0 ? null : array[array.length - 1];

	public static function quantize(value:Float, snap:Float):Float
		return Math.fround(value * snap) / snap;

	public static function fpsLerp(from:Float, to:Float, ratio:Float):Float
		return FlxMath.lerp(from, to, FlxMath.bound(ratio * 60 * FlxG.elapsed, 0, 1));

	public static function addZeros(text:String, length:Int):String
		return StringTools.lpad(text, '0', length);

	public static function timeToStr(milliseconds:Float):String
		return flixel.util.FlxStringUtil.formatTime(Math.max(0, milliseconds) / 1000);

	public static function capitalize(text:String):String
		return CoolUtil.capitalize(text);

	public static function coolTextFile(path:String):Array<String>
	{
		var found = ModScript.find(path);
		return CoolUtil.coolTextFile(found ?? path);
	}

	public static function parseJson(path:String):Dynamic
	{
		var found = ModScript.find(path);
		#if sys
		if(found != null) return haxe.Json.parse(File.getContent(found));
		#end
		return null;
	}

	public static function getColorFromString(color:String):FlxColor
		return CoolUtil.colorFromString(color);

	public static function playMenuSFX(?menu:Int = 0, ?volume:Float = 1)
	{
		var name = switch(menu)
		{
			case 1: 'confirmMenu';
			case 2: 'cancelMenu';
			default: 'scrollMenu';
		}
		FlxG.sound.play(Paths.sound(name), volume);
	}

	public static function playMusic(name:String, ?volume:Float = 1, ?looped:Bool = true)
		FlxG.sound.playMusic(Paths.music(name), volume, looped);

	public static function openURL(url:String)
		CoolUtil.browserLoad(url);
}
