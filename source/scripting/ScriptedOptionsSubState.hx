package scripting;

import options.Option;
import options.BaseOptionsMenu;
#if HSCRIPT_ALLOWED
import api.mods.ModLog;
import psychlua.HScript;
#end

class ScriptedOptionsSubState extends BaseOptionsMenu
{
	public function new(path:String)
	{
		title = CustomStates.fileName(path).replace('OptionsCategory', '');
		rpcTitle = '$title Settings Menu';
		var parts = path.split('/');
		var mod = parts[1] == 'custom_states' ? '' : parts[1];
		var list:Array<Option> = [];
		var define = function(name:String, description:String, key:String, type:String, defaultValue:Dynamic, ?choices:Array<String>, ?min:Float, ?max:Float, ?step:Float)
		{
			var kind:OptionType = switch(type.toLowerCase())
			{
				case 'int': INT;
				case 'float': FLOAT;
				case 'percent': PERCENT;
				case 'string': STRING;
				default: BOOL;
			}
			if(kind == STRING && (choices == null || choices.length == 0)) choices = [Std.string(defaultValue)];
			var option = new Option(name, description, key, kind, choices);
			option.defaultValue = defaultValue;
			option.getValue = () -> CustomStates.getOption(key, mod) ?? defaultValue;
			option.setValue = (value:Dynamic) -> CustomStates.setOption(key, value, mod);
			if(min != null) option.minValue = min;
			if(max != null) option.maxValue = max;
			if(step != null) option.changeValue = step;
			if(kind == STRING) option.curOption = Std.int(Math.max(0, choices.indexOf(option.getValue())));
			list.push(option);
		};
		#if LUA_ALLOWED
		if(path.toLowerCase().endsWith('.lua'))
		{
			var script = new MenuLua(null);
			script.callbacks.set('addOption', define);
			Lua.add_callback_function(script.lua, 'addOption');
			if(script.run(path)) script.call('onCreate', []);
			script.destroy();
		}
		#end
		#if HSCRIPT_ALLOWED
		if(path.toLowerCase().endsWith('.hx'))
		{
			try
			{
				var script = new HScript(null, path, null, true);
				script.set('addOption', define);
				script.execute();
				if(script.exists('onCreate')) script.call('onCreate');
				script.destroy();
			}
			catch(e:Dynamic)
			{
				ModLog.once('ERROR: $path: $e');
				trace('Script error in $path: $e');
			}
		}
		#end
		if(list.length == 0) define('No Options', 'This category has no options.', 'empty', 'bool', false);
		for(option in list) addOption(option);
		super();
	}
}
