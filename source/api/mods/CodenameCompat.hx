package api.mods;

#if HSCRIPT_ALLOWED
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.tweens.FlxTween.FlxTweenType;
import flixel.util.FlxAxes;
import openfl.display.BlendMode;
import psychlua.HScript;
import states.PlayState;

@:keep
class StrumLine
{
	public var members:Array<Dynamic>;
	public var characters:Array<Dynamic>;
	public var cpu:Bool;

	public function new(members:Array<Dynamic>, character:Dynamic, cpu:Bool)
	{
		this.members = members;
		this.characters = [];
		this.cpu = cpu;
		setCharacter(character);
	}

	public function setCharacter(character:Dynamic)
	{
		characters.resize(0);
		if(character != null) characters.push(character);
	}

	public function iterator()
		return members.iterator();

	public function forEach(callback:Dynamic->Void)
		for(member in members) callback(member);
}

@:keep
class StrumLineGroup
{
	public var members:Array<StrumLine>;
	public var length(get, never):Int;

	public function new(members:Array<StrumLine>)
		this.members = members;

	function get_length():Int
		return members.length;

	public function iterator()
		return members.iterator();

	public function forEach(callback:StrumLine->Void)
		for(member in members) callback(member);
}

class CodenameCompat
{
	public static function expose(script:HScript)
	{
		script.set('Reflect', Reflect);
		script.set('FlxAxes', {NONE: FlxAxes.NONE, X: FlxAxes.X, Y: FlxAxes.Y, XY: FlxAxes.XY});
		script.set('FlxTextAlign', {LEFT: FlxTextAlign.LEFT, CENTER: FlxTextAlign.CENTER, RIGHT: FlxTextAlign.RIGHT, JUSTIFY: FlxTextAlign.JUSTIFY});
		script.set('FlxTextBorderStyle', {NONE: FlxTextBorderStyle.NONE, SHADOW: FlxTextBorderStyle.SHADOW,
			OUTLINE: FlxTextBorderStyle.OUTLINE, OUTLINE_FAST: FlxTextBorderStyle.OUTLINE_FAST});
		script.set('FlxTweenType', {PERSIST: FlxTweenType.PERSIST, LOOPING: FlxTweenType.LOOPING, PINGPONG: FlxTweenType.PINGPONG,
			ONESHOT: FlxTweenType.ONESHOT, BACKWARD: FlxTweenType.BACKWARD});
		script.set('BlendMode', {ADD: BlendMode.ADD, ALPHA: BlendMode.ALPHA, DARKEN: BlendMode.DARKEN, DIFFERENCE: BlendMode.DIFFERENCE,
			ERASE: BlendMode.ERASE, HARDLIGHT: BlendMode.HARDLIGHT, INVERT: BlendMode.INVERT, LAYER: BlendMode.LAYER, LIGHTEN: BlendMode.LIGHTEN,
			MULTIPLY: BlendMode.MULTIPLY, NORMAL: BlendMode.NORMAL, OVERLAY: BlendMode.OVERLAY, SCREEN: BlendMode.SCREEN, SUBTRACT: BlendMode.SUBTRACT});
		script.set('PauseSubState', substates.PauseSubState);
		script.set('GameOverSubstate', substates.GameOverSubstate);
		script.set('MainMenuState', states.MainMenuState);
		script.set('FreeplayState', states.FreeplayState);
		script.set('StoryMenuState', states.StoryMenuState);
	}

	public static function makeSolid(sprite:FlxSprite, width:Float, height:Float, color:FlxColor):FlxSprite
	{
		sprite.makeGraphic(1, 1, color);
		sprite.scale.set(width, height);
		sprite.updateHitbox();
		return sprite;
	}

	public static function events(play:PlayState):Array<Dynamic>
	{
		return [for(event in play.eventNotes) {
			var name:String = event.event;
			var params:Array<Dynamic> = [event.value1, event.value2];
			if(name.startsWith('CNE:'))
			{
				name = name.substr(4);
				try params = haxe.Json.parse(event.value1) catch(e:Dynamic) ModScript.report(name, e);
			}
			{name: name, params: params, time: event.strumTime};
		}];
	}

	public static function meta(roots:Array<String>, song:String):Dynamic
	{
		var data:Dynamic = null;
		#if sys
		for(root in roots)
		{
			if(!FileSystem.exists(root + 'songs')) continue;
			for(folder in FileSystem.readDirectory(root + 'songs'))
			{
				var path = root + 'songs/$folder/meta.json';
				if(data != null || Paths.formatToSongPath(folder) != song || !FileSystem.exists(path)) continue;
				try data = haxe.Json.parse(File.getContent(path)) catch(e:Dynamic) ModScript.report(path, e);
			}
		}
		#end
		if(data == null) data = {};
		if(data.name == null) data.name = song;
		if(data.displayName == null) data.displayName = data.name;
		if(data.bpm == null) data.bpm = Conductor.bpm;
		return data;
	}
}
#end
