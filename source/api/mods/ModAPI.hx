package api.mods;

#if HSCRIPT_ALLOWED
import psychlua.LuaUtils;
import states.PlayState;

class ModAPI
{
	public static final version:String = '2.0';

	public static function modName():String
		return Mods.currentModDirectory;

	public static function hasMod(name:String):Bool
		return Mods.parseList().enabled.contains(name);

	public static function getPath(path:String):String
		return ModScript.find(path);

	public static function exists(path:String):Bool
		return ModScript.find(path) != null;

	public static function readText(path:String):String
	{
		var found = ModScript.find(path);
		return found == null ? null : File.getContent(found);
	}

	public static function readJson(path:String):Dynamic
		return ModUtil.parseJson(path);

	public static function sprite(?x:Float = 0, ?y:Float = 0, ?image:String, ?camera:String):ModSprite
	{
		var result = new ModSprite(x, y);
		if(image != null) result.loadSprite(image);
		result.antialiasing = ClientPrefs.data.antialiasing;
		return cast place(result, camera);
	}

	public static function text(?x:Float = 0, ?y:Float = 0, value:String = '', ?size:Int = 16, ?camera:String):FlxText
	{
		var result = new FlxText(x, y, 0, value, size);
		result.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		return cast place(result, camera ?? 'hud');
	}

	static function place(object:flixel.FlxObject, camera:String):flixel.FlxObject
	{
		if(camera != null && PlayState.instance != null) object.cameras = [LuaUtils.cameraFromString(camera)];
		FlxG.state.add(object);
		return object;
	}

	public static function setHud(visible:Bool)
	{
		if(PlayState.instance != null) PlayState.instance.camHUD.visible = visible;
	}

	public static function setIcon(player:Bool, name:String)
	{
		var play = PlayState.instance;
		if(play != null) (player ? play.iconP1 : play.iconP2).changeIcon(name);
	}

	public static function changeCharacter(target:String, name:String)
	{
		if(PlayState.instance != null) PlayState.instance.triggerEvent('Change Character', target, name, Conductor.songPosition);
	}

	public static function zoom(?game:Float = 0.015, ?hud:Float = 0.03)
	{
		var play = PlayState.instance;
		if(play == null || !ClientPrefs.data.camZooms) return;
		FlxG.camera.zoom += game;
		play.camHUD.zoom += hud;
	}

	public static function flash(?color:FlxColor = FlxColor.WHITE, ?duration:Float = 0.5)
	{
		if(ClientPrefs.data.flashing) FlxG.camera.flash(color, duration);
	}

	public static function delay(seconds:Float, callback:Void->Void)
		return new flixel.util.FlxTimer().start(seconds, _ -> callback());

	public static function log(message:Dynamic)
	{
		var value = 'MOD: $message';
		if(ModLog.once(value) && PlayState.instance != null) PlayState.instance.addTextToDebug(value, FlxColor.CYAN);
	}
}
#end
