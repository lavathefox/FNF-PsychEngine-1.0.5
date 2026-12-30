package api.mods;

#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end

class ModState extends MusicBeatState
{
	static var lastName:String;

	public var stateName:String;
	#if HSCRIPT_ALLOWED var script:HScript; #end

	public function new(?name:String)
	{
		super();
		if(name != null) lastName = name;
		stateName = lastName;
	}

	override function create()
	{
		persistentUpdate = persistentDraw = true;
		super.create();
		#if HSCRIPT_ALLOWED
		var path = ModScript.find('data/states/$stateName.hx');
		if(path != null)
		{
			try script = ModScript.load(path, this, []) catch(e:Dynamic) ModScript.report(path, e);
		}
		#end
		if(!loaded())
		{
			MusicBeatState.switchState(new states.MainMenuState());
			return;
		}
		run('create');
		run('postCreate');
	}

	function loaded():Bool
		return #if HSCRIPT_ALLOWED script != null #else false #end;

	function run(name:String, ?args:Array<Dynamic>)
	{
		#if HSCRIPT_ALLOWED
		if(!ModScript.call(script, name, args)) script = null;
		#end
	}

	override function update(elapsed:Float)
	{
		if(FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;
		run('update', [elapsed]);
		super.update(elapsed);
		run('postUpdate', [elapsed]);
		if(FlxG.keys.justPressed.F4 #if android || FlxG.android.justReleased.BACK #end) MusicBeatState.switchState(new states.MainMenuState());
		else if(FlxG.keys.justPressed.F6) MusicBeatState.switchState(new ModState(stateName));
	}

	override function stepHit()
	{
		super.stepHit();
		run('stepHit', [curStep]);
	}

	override function beatHit()
	{
		super.beatHit();
		run('beatHit', [curBeat]);
	}

	override function destroy()
	{
		run('destroy');
		#if HSCRIPT_ALLOWED
		if(script != null) script.destroy();
		script = null;
		#end
		super.destroy();
	}
}
