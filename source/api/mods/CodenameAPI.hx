package api.mods;

#if HSCRIPT_ALLOWED
import psychlua.HScript;
import states.PlayState;

class CodenameAPI
{
	public static function expose(script:HScript)
	{
		ModLog.hook();
		CodenameCompat.expose(script);
		script.set('FunkinSprite', ModSprite);
		script.set('FunkinText', flixel.text.FlxText);
		script.set('CustomShader', CustomShader);
		script.set('ModState', ModState);
		script.set('ModSwitchMenu', ModSwitchMenu);
		script.set('Framerate', CodenameShims.framerate());
		script.set('Logs', CodenameShims.logs());
		script.set('Charter', CodenameShims.charter());
		script.set('window', lime.app.Application.current.window);
		script.set('CoolUtil', ModUtil);
		script.set('ModUtil', ModUtil);
		script.set('ModSave', ModSave);
		script.set('ModAPI', ModAPI);
		script.set('ModEvents', ModEvents);
		script.set('FlxPoint', {
			get: (?x:Float, ?y:Float) -> flixel.math.FlxPoint.get(x ?? 0, y ?? 0),
			weak: (?x:Float, ?y:Float) -> flixel.math.FlxPoint.weak(x ?? 0, y ?? 0)
		});
		script.set('FlxGroup', flixel.group.FlxGroup);
		script.set('FlxSpriteGroup', flixel.group.FlxSpriteGroup);
		script.set('FlxSound', flixel.sound.FlxSound);
		script.set('FlxTrail', flixel.addons.effects.FlxTrail);
		script.set('FlxBackdrop', flixel.addons.display.FlxBackdrop);
		script.set('Json', haxe.Json);
		script.set('Math', Math);
		script.set('Std', Std);
		script.set('Options', options());
	}

	static function options():Dynamic
	{
		return {
			gameplayShaders: ClientPrefs.data.shaders,
			downscroll: ClientPrefs.data.downScroll,
			antialiasing: ClientPrefs.data.antialiasing,
			ghostTapping: ClientPrefs.data.ghostTapping,
			flashingMenu: ClientPrefs.data.flashing,
			lowMemoryMode: ClientPrefs.data.lowQuality,
			autoPause: ClientPrefs.data.autoPause,
			camZoomOnBeat: ClientPrefs.data.camZooms,
			framerate: ClientPrefs.data.framerate,
			songOffset: ClientPrefs.data.noteOffset,
			colorHealthBar: true,
			splashesEnabled: ClientPrefs.data.splashAlpha > 0
		};
	}

	public static function executeEvent(name:String, ?params:Array<Dynamic>)
	{
		var play = PlayState.instance;
		if(play == null) return;
		if(play.codename != null)
		{
			var path = ModScript.find('data/events/$name.hx');
			if(path != null) play.codename.add(path);
		}
		play.triggerEvent('CNE:$name', haxe.Json.stringify(params ?? []), '', Conductor.songPosition);
	}
}
#end
