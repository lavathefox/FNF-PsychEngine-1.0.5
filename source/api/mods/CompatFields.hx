package api.mods;

import flixel.FlxBasic;
import haxe.ds.ObjectMap;
import states.PlayState;

class CompatFields
{
	static final fields:Array<String> = ['forceIsOnScreen', 'zoomFactor', 'initialZoom', 'extra', 'beatInterval', 'beatOffset',
		'skipNegativeBeats', 'interruptAnims', 'spriteAnimType', 'debugMode', 'splashOffsetX', 'splashOffsetY'];

	public static final globals:Array<String> = ['healthBarBG', 'timeBarBG', 'missesTxt', 'accuracyTxt', 'timeBarTxt', 'downscroll', 'maxHealth'];

	static var store:ObjectMap<Dynamic, Map<String, Dynamic>> = new ObjectMap();

	public static function handles(object:Dynamic, field:String):Bool
	{
		if(!fields.contains(field) || object == null || !Std.isOfType(object, FlxBasic)) return false;
		var names = Type.getInstanceFields(Type.getClass(object));
		return !names.contains(field) && !names.contains('set_$field');
	}

	public static function get(object:Dynamic, field:String):Dynamic
	{
		var values = store.get(object);
		if(values != null && values.exists(field)) return values.get(field);
		return switch(field)
		{
			case 'extra': set(object, field, new Map<String, Dynamic>());
			case 'zoomFactor' | 'initialZoom' | 'beatInterval': 1;
			case 'beatOffset' | 'splashOffsetX' | 'splashOffsetY': 0;
			default: false;
		}
	}

	public static function set(object:Dynamic, field:String, value:Dynamic):Dynamic
	{
		var values = store.get(object);
		if(values == null) store.set(object, values = new Map<String, Dynamic>());
		values.set(field, value);
		return value;
	}

	public static function global(id:String, play:PlayState):Dynamic
	{
		return switch(id)
		{
			case 'healthBarBG': play.healthBar.bg;
			case 'timeBarBG': play.timeBar.bg;
			case 'missesTxt' | 'accuracyTxt': play.scoreTxt;
			case 'timeBarTxt': Reflect.getProperty(play, 'timeTxt');
			case 'downscroll': ClientPrefs.data.downScroll;
			case 'maxHealth': 2;
			default: null;
		}
	}

	public static function clear()
		store = new ObjectMap();
}
