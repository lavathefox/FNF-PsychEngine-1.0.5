package api.mods;

import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import openfl.display.ShaderParameterType;

class CustomShader extends ErrorHandledRuntimeShader
{
	var values:Map<String, Dynamic> = [];

	public function new(name:String)
	{
		super(name, source(name, 'frag'), source(name, 'vert'));
	}

	static function source(name:String, extension:String):String
	{
		if(!ClientPrefs.data.shaders) return null;
		var path = 'shaders/$name.$extension';
		return Paths.fileExists(path, TEXT) ? Paths.getTextFromFile(path) : null;
	}

	public function hset(name:String, value:Dynamic):Dynamic
	{
		values.set(name, value);
		if(!ClientPrefs.data.shaders) return value;
		var parameter:Dynamic = Reflect.field(data, name);
		if(Std.isOfType(value, openfl.display.BitmapData)) setSampler2D(name, value);
		else if(Std.isOfType(value, Bool)) setBool(name, value);
		else if(Std.isOfType(value, Array)) setFloatArray(name, [for(item in (value:Array<Dynamic>)) (item:Float)]);
		else if(parameter != null)
		{
			var type:ShaderParameterType = Reflect.getProperty(parameter, 'type');
			if(type == ShaderParameterType.INT) setInt(name, Std.int(value));
			else setFloat(name, value);
		}
		return value;
	}

	public function hget(name:String):Dynamic
		return values.get(name);
}
