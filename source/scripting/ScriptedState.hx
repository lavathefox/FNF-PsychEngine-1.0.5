package scripting;

#if HSCRIPT_ALLOWED
import api.mods.ModLog;
import psychlua.HScript;
#end

class ScriptedState extends MusicBeatState
{
	static var lastName:String;
	static var lastPath:String;

	public var stateName:String;
	public var scriptPath:String;
	#if LUA_ALLOWED var lua:MenuLua; #end
	#if HSCRIPT_ALLOWED var hscript:HScript; #end

	public function new(?name:String, ?path:String)
	{
		super();
		if(name != null)
		{
			lastName = name;
			lastPath = path;
		}
		stateName = lastName;
		scriptPath = lastPath;
	}

	override function create()
	{
		var parts = scriptPath.split('/');
		Mods.currentModDirectory = parts[1] == 'custom_states' ? '' : parts[1];
		persistentUpdate = persistentDraw = true;
		if(FlxG.sound.music == null || !FlxG.sound.music.playing) FlxG.sound.playMusic(Paths.music('freakyMenu'), 0.8);
		super.create();
		var loaded = false;
		#if LUA_ALLOWED
		if(scriptPath.toLowerCase().endsWith('.lua'))
		{
			lua = new MenuLua(this);
			loaded = lua.run(scriptPath);
		}
		#end
		#if HSCRIPT_ALLOWED
		if(scriptPath.toLowerCase().endsWith('.hx'))
		{
			try
			{
				hscript = new HScript(null, scriptPath, null, true);
				for(key => value in api()) hscript.set(key, value);
				hscript.execute();
				loaded = true;
			}
			catch(e:Dynamic)
			{
				ModLog.once('ERROR: $scriptPath: $e');
				trace('Script error in $scriptPath: $e');
			}
		}
		#end
		if(!loaded)
		{
			CustomStates.failed.push(scriptPath);
			CustomStates.switchTo(stateName);
			return;
		}
		call('onCreate');
		call('onCreatePost');
	}

	function api():Map<String, Dynamic>
	{
		return [
			'switchState' => CustomStates.switchTo,
			'resetState' => () -> MusicBeatState.resetState(),
			'openOptions' => CustomStates.openOptions,
			'startSong' => (song:String, ?difficulty:Int) -> CustomStates.startSong(song, difficulty ?? 1),
			'loadWeek' => (week:String, ?difficulty:Int) -> CustomStates.loadWeek(week, difficulty ?? 1),
			'getWeeks' => CustomStates.weeks,
			'getSongs' => CustomStates.songs,
			'getModOption' => CustomStates.getOption,
			'setModOption' => CustomStates.setOption,
			'debugPrint' => (text:Dynamic) -> trace(text)
		];
	}

	public function call(name:String, ?args:Array<Dynamic>)
	{
		#if LUA_ALLOWED if(lua != null) lua.call(name, args ?? []); #end
		#if HSCRIPT_ALLOWED if(hscript != null && hscript.exists(name)) hscript.call(name, args); #end
	}

	override function update(elapsed:Float)
	{
		if(FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;
		call('onUpdate', [elapsed]);
		super.update(elapsed);
		call('onUpdatePost', [elapsed]);
		if(FlxG.keys.justPressed.F4)
		{
			CustomStates.bypass = true;
			CustomStates.switchTo('MainMenuState');
		}
	}

	override function stepHit()
	{
		super.stepHit();
		call('onStepHit', [curStep]);
	}

	override function beatHit()
	{
		super.beatHit();
		call('onBeatHit', [curBeat]);
	}

	override function destroy()
	{
		call('onDestroy');
		#if LUA_ALLOWED
		if(lua != null) lua.destroy();
		lua = null;
		#end
		#if HSCRIPT_ALLOWED
		if(hscript != null) hscript.destroy();
		hscript = null;
		#end
		super.destroy();
	}
}
