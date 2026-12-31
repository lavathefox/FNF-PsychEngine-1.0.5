package api.mods;

#if HSCRIPT_ALLOWED
import psychlua.HScript;
import scripting.Codename.CodenameInterp;
import states.PlayState;

@:access(crowplexus.iris.Iris)
class ModScript
{
	public static var statics:Map<String, Dynamic> = [];

	public static function load(path:String, parent:Dynamic, shared:Map<String, Dynamic>, ?setup:HScript->Void):HScript
	{
		var script = new HScript(null, path, null, true);
		var interp = new CodenameInterp(shared, statics);
		interp.parentInstance = parent;
		interp.play = PlayState.instance;
		interp.showPosOnLog = false;
		for(key => value in script.interp.variables) interp.variables.set(key, value);
		script.interp = interp;
		var exported:Array<String> = [];
		script.scriptCode = prepare(script.scriptCode, shared, exported);
		CodenameAPI.expose(script);
		if(setup != null) setup(script);
		script.execute();
		for(name in exported) shared.set(name, script.interp.variables.get(name));
		return script;
	}

	public static function hasCode(code:String):Bool
		return ~/[;{}=]|\bfunction\b/.match(code);

	public static function runnable(path:String):Bool
	{
		if(path.toLowerCase().endsWith('.ui.hx')) return false;
		#if sys
		return hasCode(File.getContent(path));
		#else
		return true;
		#end
	}

	static function typeChecks(code:String):String
	{
		var pattern = ~/("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\/\/[^\n]*|\/\*[\s\S]*?\*\/)|\b([A-Za-z_]\w*(?:\.\w+)*)[ \t]+is[ \t]+((?:\w+\.)*[A-Z]\w*)\b/g;
		return pattern.map(code, reg -> reg.matched(2) == null ? reg.matched(0) : 'Std.isOfType(${reg.matched(2)}, ${reg.matched(3)})');
	}

	public static function prepare(code:String, shared:Map<String, Dynamic>, exported:Array<String>):String
	{
		code = typeChecks(code);
		code = ~/^[ \t]*import[ \t]+funkin\.[^;\r\n]*;/gm.replace(code, '');
		code = ~/^([ \t]*)(public|static)[ \t]+(?:(?:public|static)[ \t]+)?var[ \t]+(\w+)([ \t]*:[ \t]*[\w\.<>, ]+?)?[ \t]*(=|;)/gm.map(code, function(reg:EReg)
		{
			var name = reg.matched(3);
			var assigns = reg.matched(5) == '=';
			var target = reg.matched(2) == 'static' ? statics : shared;
			var exists = target.exists(name);
			if(!exists) target.set(name, null);
			if(!assigns) return reg.matched(1);
			return reg.matched(1) + (exists && target == statics ? 'var __kept =' : '$name =');
		});
		return ~/^([ \t]*)(public|static)[ \t]+(?:(?:public|static)[ \t]+)?function[ \t]+(\w+)/gm.map(code, function(reg:EReg)
		{
			if(reg.matched(2) == 'public') exported.push(reg.matched(3));
			return reg.matched(1) + 'function ' + reg.matched(3);
		});
	}

	public static function roots(ownOnly:Bool = false):Array<String>
	{
		var result:Array<String> = [];
		#if MODS_ALLOWED
		var mods:Array<String> = [];
		var current = Mods.currentModDirectory;
		if(!ownOnly && (current == null || current.length == 0)) current = Mods.parseList().enabled[0];
		if(current != null && current.length > 0) mods.push(current);
		if(!ownOnly) for(mod in Mods.getGlobalMods()) if(!mods.contains(mod)) mods.push(mod);
		for(mod in mods) result.push(Paths.mods('$mod/'));
		#end
		return result;
	}

	public static function find(path:String):String
	{
		#if sys
		for(root in roots())
			if(FileSystem.exists(root + path)) return root + path;
		#end
		return null;
	}

	public static function report(path:String, error:Dynamic)
	{
		var text = 'ERROR: $path: $error';
		if(!ModLog.once(text)) return;
		trace(text);
		if(PlayState.instance != null && FlxG.state == PlayState.instance) PlayState.instance.addTextToDebug(text, FlxColor.RED);
	}

	public static function call(script:HScript, name:String, ?args:Array<Dynamic>):Bool
	{
		if(script == null || !script.exists(name)) return true;
		try script.call(name, args) catch(e:Dynamic)
		{
			report(script.origin, e);
			return false;
		}
		return true;
	}
}
#end
