package scripting;

#if HSCRIPT_ALLOWED
import psychlua.HScript;
import psychlua.LuaUtils;
import crowplexus.hscript.Expr;
import crowplexus.hscript.Tools;
import api.mods.CodenameCompat;
import api.mods.CodenameCompat.StrumLine;
import api.mods.CodenameCompat.StrumLineGroup;
import objects.Note;
import states.PlayState;
import haxe.Json;

@:access(crowplexus.iris.Iris)
class Codename
{
	var shared:Map<String, Dynamic> = [];
	var scripts:Array<HScript> = [];
	var loaded:Array<String> = [];
	var owners:Array<Dynamic> = [];
	var lines:Array<StrumLine>;
	var created:Bool = false;
	var posted:Bool = false;
	var cameraLine:Int = -1;
	static final extensions:Array<String> = ['.hx', '.hscript', '.hsc', '.hxs'];
	var roots:Array<String> = [];
	var play:PlayState;

	public static function load(play:PlayState):Codename
	{
		var runtime = new Codename(play);
		if(runtime.roots.length == 0) return null;
		runtime.loadAll();
		return runtime;
	}

	function new(play:PlayState)
	{
		this.play = play;
		var mods:Array<String> = [];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0) mods.push(Mods.currentModDirectory);
		for(mod in mods)
		{
			var root = Paths.mods('$mod/');
			if(supported(root)) roots.push(root);
		}
	}

	function supported(root:String):Bool
	{
		for(dir in ['songs', 'data/events', 'data/notes', 'data/stages', 'data/characters'])
			for(file in list(root + dir))
				if(isScript(file) || (dir == 'songs' && (FileSystem.exists(root + 'songs/$file/charts') || FileSystem.exists(root + 'songs/$file/scripts')))) return true;
		return false;
	}

	function isScript(file:String):Bool
	{
		for(extension in extensions)
			if(file.toLowerCase().endsWith(extension)) return true;
		return false;
	}

	function list(path:String):Array<String>
	{
		if(!FileSystem.exists(path) || !FileSystem.isDirectory(path)) return [];
		var files = FileSystem.readDirectory(path);
		files.sort(Reflect.compare);
		return files;
	}

	function folder(path:String, deep:Bool = false)
		for(file in list(path))
		{
			var full = '$path/$file';
			if(FileSystem.isDirectory(full))
			{
				if(deep && difficultyFolder(file)) folder(full, true);
			}
			else if(isScript(file)) add(full);
		}

	function difficultyFolder(file:String):Bool
	{
		var name = Paths.formatToSongPath(file);
		if(name == Paths.formatToSongPath(Difficulty.getString(false))) return true;
		for(difficulty in Difficulty.list)
			if(Paths.formatToSongPath(difficulty) == name) return false;
		return true;
	}

	function addNamed(base:String, ?parent:Dynamic)
		for(extension in extensions) add(base + extension, parent);

	function loadAll()
	{
		var song = Paths.formatToSongPath(play.songName);
		var stage = PlayState.curStage.startsWith('cne-') ? PlayState.curStage.substr(4) : PlayState.curStage;
		lines = [
			new StrumLine(cast play.opponentStrums.members, play.dad, true),
			new StrumLine(cast play.playerStrums.members, play.boyfriend, false),
			new StrumLine([], play.gf, true)
		];
		Reflect.setField(PlayState.SONG, 'meta', CodenameCompat.meta(roots, song));
		for(root in roots)
		{
			folder(root + 'songs');
			for(dir in list(root + 'songs'))
				if(Paths.formatToSongPath(dir) == song) folder(root + 'songs/$dir/scripts', true);
			addNamed(root + 'data/stages/$stage');
		}
		characterScripts();
		created = true;
		call('create');
	}

	function characterScripts()
	{
		for(i => character in [play.dad, play.boyfriend, play.gf]) lines[i].setCharacter(character);
		for(root in roots)
			for(character in [play.gf, play.dad, play.boyfriend])
				if(character != null) addNamed(root + 'data/characters/${character.curCharacter}', character);
	}

	function loadChart()
	{
		var types:Array<String> = [];
		for(note in @:privateAccess play.unspawnNotes)
			if(note.noteType != null && note.noteType.length > 0 && !types.contains(note.noteType)) types.push(note.noteType);
		for(root in roots)
		{
			for(type in types) addNamed(root + 'data/notes/$type');
			for(event in play.eventNotes)
				if(event.event.startsWith('CNE:')) addNamed(root + 'data/events/' + event.event.substr(4));
		}
	}

	public function add(path:String, ?parent:Dynamic)
	{
		for(i => file in loaded)
			if(file == path && owners[i] == parent) return;
		if(!FileSystem.exists(path) || !api.mods.ModScript.runnable(path)) return;
		loaded.push(path);
		owners.push(parent);
		try
		{
			var added = api.mods.ModScript.load(path, parent ?? play, shared, script -> {
				expose(script);
				if(parent != null) script.set('character', parent);
			});
			scripts.push(added);
			if(created) run(added, 'create');
			if(posted) run(added, 'postCreate');
		}
		catch(e:Dynamic)
			report(path, e);
	}

	function expose(script:HScript)
	{
		script.set('stage', {getSprite: (name:String) -> MusicBeatState.getVariables().get(name)});
		script.set('strumLines', new StrumLineGroup(lines));
		script.set('cpuStrums', play.opponentStrums);
		script.set('executeEvent', api.mods.CodenameAPI.executeEvent);
		script.set('importScript', (path:String) -> {
			for(root in roots)
				if(isScript(path)) add(root + path);
				else addNamed(root + path);
		});
		script.set('disableScript', () -> {
			scripts.remove(script);
		});
	}

	function report(path:String, error:Dynamic)
	{
		var text = 'ERROR: $path: $error';
		if(!api.mods.ModLog.once(text)) return;
		trace(text);
		play.addTextToDebug(text, FlxColor.RED);
	}

	public function call(name:String, ?args:Array<Dynamic>)
		for(script in scripts.copy()) run(script, name, args);

	function run(script:HScript, name:String, ?args:Array<Dynamic>)
	{
		if(!script.exists(name)) return;
		try script.call(name, args) catch(e:Dynamic)
		{
			report(script.origin, e);
			if(name == 'update' || name == 'postUpdate') scripts.remove(script);
		}
	}

	function event(data:Dynamic):Dynamic
	{
		data.cancelled = false;
		data.cancel = function(?stop:Bool) data.cancelled = true;
		data.preventDefault = data.cancel;
		return data;
	}

	function cancellable(name:String, data:Dynamic):Bool
	{
		call(name, [event(data)]);
		return data.cancelled != true;
	}

	function noteData(note:Note, player:Bool):Dynamic
	{
		var data:Dynamic = event({note: note, noteType: note.noteType, direction: note.noteData, player: player,
			character: note.gfNote ? play.gf : player ? play.boyfriend : play.dad, healthGain: note.hitHealth,
			animSuffix: note.animSuffix, animCancelled: false});
		data.characters = [data.character];
		data.preventAnim = function() data.animCancelled = true;
		data.cancelAnim = data.preventAnim;
		return data;
	}

	function hit(note:Note, player:Bool):Bool
	{
		var data = noteData(note, player);
		call('onNoteHit', [data]);
		if(data.cancelled != true) call(player ? 'onPlayerHit' : 'onDadHit', [data]);
		if(data.cancelled == true)
		{
			note.wasGoodHit = true;
			if(!note.isSustainNote) play.invalidateNote(note);
			return false;
		}
		if(data.animCancelled == true) note.noAnimation = true;
		note.animSuffix = data.animSuffix;
		if(player) note.hitHealth = data.healthGain;
		return true;
	}

	public function miss(note:Note):Bool
		return cancellable('onPlayerMiss', noteData(note, true));

	function createNotes()
	{
		for(note in @:privateAccess play.unspawnNotes)
		{
			var data:Dynamic = event({note: note, noteType: note.noteType, strumLineID: note.mustPress ? 1 : 0, strumID: note.noteData, noteSprite: note.texture});
			var previous:String = note.texture;
			call('onNoteCreation', [data]);
			if(data.noteSprite != previous) note.texture = data.noteSprite;
		}
	}

	public function dispatch(name:String, args:Array<Dynamic>):Dynamic
	{
		var allowed = true;
		switch(name)
		{
			case 'onCreatePost':
				loadChart();
				createNotes();
				for(note in @:privateAccess play.unspawnNotes) call('onPostNoteCreation', [event({note: note, strumLineID: note.mustPress ? 1 : 0, strumID: note.noteData})]);
				for(line => strums in [play.opponentStrums, play.playerStrums])
					for(id => strum in strums.members) call('onPostStrumCreation', [event({strum: strum, player: line, strumID: id})]);
				posted = true;
				call('postCreate');
			case 'onUpdate': call('update', args);
			case 'onUpdatePost': call('postUpdate', args);
			case 'onStepHit': call('stepHit', [@:privateAccess play.curStep]);
			case 'onBeatHit': call('beatHit', [@:privateAccess play.curBeat]);
			case 'onSectionHit': call('measureHit', [@:privateAccess play.curSection]);
			case 'onSongStart':
				call('onStartSong');
				call('onSongStart');
			case 'onCountdownStarted': call('onPostStartCountdown');
			case 'onResume': call('onSubstateClose', [event({})]);
			case 'onUpdateScore': call('onRatingUpdate', [event({})]);
			case 'onCountdownTick': allowed = cancellable('onCountdown', {tick: args[0], swagCounter: args[1]});
			case 'onStartCountdown': allowed = cancellable('onStartCountdown', {});
			case 'onEndSong': allowed = cancellable('onSongEnd', {});
			case 'onPause': allowed = cancellable('onGamePause', {});
			case 'onGameOver': allowed = cancellable('onGameOver', {});
			case 'onMoveCamera':
				var line = ['dad', 'boyfriend', 'gf'].indexOf(args[0]);
				if(line != cameraLine)
				{
					cameraLine = line;
					call('onEvent', [event({event: {name: 'Camera Movement', params: [line], time: Conductor.songPosition}})]);
				}
				allowed = cancellable('onCameraMove', {position: play.camFollow, target: args[0]});
			case 'onEvent':
				var title:String = args[0];
				var params:Array<Dynamic> = [args[1], args[2]];
				if(title.startsWith('CNE:'))
				{
					title = title.substr(4);
					for(root in roots) addNamed(root + 'data/events/$title');
					try params = Json.parse(args[1]) catch(e:Dynamic) report(title, e);
				}
				else if(title == 'Change Character') characterScripts();
				call('onEvent', [event({event: {name: title, params: params, time: args[3]}})]);
			case 'goodNoteHitPre': allowed = hit(args[0], true);
			case 'opponentNoteHitPre': allowed = hit(args[0], false);
		}
		return allowed ? null : LuaUtils.Function_Stop;
	}

	public function destroy()
	{
		call('destroy');
		substates.PauseSubState.script = '';
		for(script in scripts) script.destroy();
		scripts = [];
	}
}

class CodenameInterp extends CustomInterp
{
	static final aliases:Map<String, String> = ['misses' => 'songMisses', 'accuracy' => 'ratingPercent', 'scrollSpeed' => 'songSpeed', 'cpuStrums' => 'opponentStrums'];
	var shared:Map<String, Dynamic>;
	var statics:Map<String, Dynamic>;
	public var play:PlayState;

	public function new(shared:Map<String, Dynamic>, statics:Map<String, Dynamic>)
	{
		super();
		this.shared = shared;
		this.statics = statics;
	}

	function read(id:String):Dynamic
	{
		if(id == 'inst') return FlxG.sound.music;
		return Reflect.getProperty(parentInstance, aliases.get(id));
	}

	override function resolve(id:String):Dynamic
	{
		if(locals.exists(id) || variables.exists(id) || imports.exists(id)) return super.resolve(id);
		if(shared.exists(id)) return shared.get(id);
		if(statics.exists(id)) return statics.get(id);
		if(id == 'inst' || aliases.exists(id)) return read(id);
		var stored = MusicBeatState.getVariables();
		if(stored.exists(id)) return stored.get(id);
		if(play != null && api.mods.CompatFields.globals.contains(id) && !_instanceFields.contains(id))
			return api.mods.CompatFields.global(id, play);
		if(play != null && parentInstance != play && !_instanceFields.contains(id) && Type.getInstanceFields(PlayState).contains(id))
			return Reflect.getProperty(play, id);
		return super.resolve(id);
	}

	function external(e:Expr):String
	{
		return switch(Tools.expr(e))
		{
			case EIdent(id) if(!locals.exists(id) && (shared.exists(id) || statics.exists(id) || aliases.exists(id) || (!variables.exists(id) && _instanceFields.contains(id)))): id;
			default: null;
		}
	}

	function write(id:String, value:Dynamic):Dynamic
	{
		if(shared.exists(id)) shared.set(id, value);
		else if(statics.exists(id)) statics.set(id, value);
		else Reflect.setProperty(parentInstance, aliases.exists(id) ? aliases.get(id) : id, value);
		return value;
	}

	override function get(o:Dynamic, f:String):Dynamic
	{
		if(Std.isOfType(o, api.mods.CustomShader))
		{
			var value:Dynamic = (cast o:api.mods.CustomShader).hget(f);
			if(value != null) return value;
		}
		if(api.mods.CompatFields.handles(o, f)) return api.mods.CompatFields.get(o, f);
		return super.get(o, f);
	}

	override function set(o:Dynamic, f:String, v:Dynamic):Dynamic
	{
		if(Std.isOfType(o, api.mods.CustomShader)) return (cast o:api.mods.CustomShader).hset(f, v);
		if(api.mods.CompatFields.handles(o, f)) return api.mods.CompatFields.set(o, f, v);
		return super.set(o, f, v);
	}

	override function fcall(o:Dynamic, f:String, args:Array<Dynamic>):Dynamic
	{
		if(Std.isOfType(o, flixel.FlxCamera) && (f == 'addShader' || f == 'removeShader'))
		{
			var camera:flixel.FlxCamera = cast o;
			var filters:Array<openfl.filters.BitmapFilter> = camera.filters == null ? [] : camera.filters.copy();
			if(f == 'addShader') filters.push(new openfl.filters.ShaderFilter(args[0]));
			else filters = filters.filter(item -> !Std.isOfType(item, openfl.filters.ShaderFilter) || (cast item:openfl.filters.ShaderFilter).shader != args[0]);
			camera.filters = filters;
			return null;
		}
		if(f == 'makeSolid' && Std.isOfType(o, flixel.FlxSprite))
			return CodenameCompat.makeSolid(cast o, args[0], args[1], args.length > 2 ? args[2] : FlxColor.WHITE);
		if(f == 'setIcon' && Std.isOfType(o, objects.HealthIcon))
		{
			(cast o:objects.HealthIcon).changeIcon(args[0]);
			return null;
		}
		if(f == 'createFilledBar' && Std.isOfType(o, objects.Bar))
		{
			(cast o:objects.Bar).setColors(args[0], args[1]);
			return null;
		}
		return super.fcall(o, f, args);
	}

	override function assign(e1:Expr, e2:Expr):Dynamic
	{
		var id = external(e1);
		return id == null ? super.assign(e1, e2) : write(id, expr(e2));
	}

	override function evalAssignOp(op, fop, e1, e2):Dynamic
	{
		var id = external(e1);
		return id == null ? super.evalAssignOp(op, fop, e1, e2) : write(id, fop(expr(e1), expr(e2)));
	}

	override function increment(e:Expr, prefix:Bool, delta:Int):Dynamic
	{
		var id = external(e);
		if(id == null) return super.increment(e, prefix, delta);
		var old:Dynamic = resolve(id);
		var value:Dynamic = write(id, old + delta);
		return prefix ? value : old;
	}
}
#end
