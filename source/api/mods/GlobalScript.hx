package api.mods;

#if HSCRIPT_ALLOWED
import psychlua.HScript;
import scripting.Codename.CodenameInterp;

@:access(crowplexus.iris.Iris)
class GlobalScript
{
	static var scripts:Array<HScript> = [];
	static var key:String = null;
	static var started:Bool = false;

	public static function init()
	{
		if(started) return;
		started = true;
		FlxG.signals.preStateSwitch.add(() -> call('preStateSwitch'));
		FlxG.signals.preStateCreate.add(state -> if(isGameplay(state)) refresh());
		FlxG.signals.postStateSwitch.add(() -> {
			refresh();
			attach();
			call('postStateSwitch');
		});
		FlxG.signals.preUpdate.add(() -> {
			if(FlxG.keys.justPressed.F6) refresh(true);
			call('update', [FlxG.elapsed]);
		});
		FlxG.signals.postUpdate.add(() -> call('postUpdate', [FlxG.elapsed]));
	}

	static function isGameplay(state:flixel.FlxState):Bool
		return Std.isOfType(state, states.PlayState) || Std.isOfType(state, states.LoadingState);

	public static function refresh(force:Bool = false)
	{
		#if MODS_ALLOWED
		var paths:Array<String> = [for(root in ModScript.roots(isGameplay(FlxG.state))) if(FileSystem.exists(root + 'data/global.hx')) root + 'data/global.hx'];
		var next = paths.join('|');
		if(!force && next == key) return;
		key = next;
		call('destroy');
		for(script in scripts) script.destroy();
		scripts = [];
		for(path in paths)
		{
			try scripts.push(ModScript.load(path, FlxG.state, [])) catch(e:Dynamic) ModScript.report(path, e);
		}
		call('new');
		#end
	}

	static function attach()
	{
		for(script in scripts)
		{
			var interp:CodenameInterp = cast script.interp;
			interp.parentInstance = FlxG.state;
			interp.play = states.PlayState.instance;
			script.set('game', FlxG.state);
		}
	}

	public static function call(name:String, ?args:Array<Dynamic>)
	{
		for(script in scripts.copy())
			if(!ModScript.call(script, name, args)) scripts.remove(script);
	}
}
#end
