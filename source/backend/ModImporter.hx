package backend;

#if MODS_ALLOWED
import haxe.Json;
import sys.FileSystem;
import sys.io.File;

class ModImporter
{
	static var force:Bool = false;
	static var colors:Map<String, Array<Int>> = [];
	static final stages:Map<String, String> = ['mainStage' => 'stage', 'spookyMansion' => 'spooky', 'phillyTrain' => 'philly', 'limoRide' => 'limo',
		'mallXmas' => 'mall', 'mallEvil' => 'mallEvil', 'school' => 'school', 'schoolEvil' => 'schoolEvil', 'tankmanBattlefield' => 'tank',
		'stage' => 'stage', 'spooky' => 'spooky', 'philly' => 'philly', 'limo' => 'limo', 'mall' => 'mall', 'tank' => 'tank'];

	public static function run(again:Bool = false)
	{
		force = again;
		for(folder in Mods.getModDirectories())
		{
			var root = Paths.mods(folder) + '/';
			var vslice = FileSystem.exists(root + '_polymod_meta.json');
			var codename = isCodename(root);
			var marker = root + (codename && !vslice ? '.psych_imported_v6' : '.psych_imported');
			if(!again && FileSystem.exists(marker)) continue;
			force = again || (codename && !vslice && (FileSystem.exists(root + '.psych_imported') || FileSystem.exists(root + '.psych_imported_v2') || FileSystem.exists(root + '.psych_imported_v3') || FileSystem.exists(root + '.psych_imported_v4') || FileSystem.exists(root + '.psych_imported_v5')));
			if(vslice ? !ClientPrefs.data.importVSlice : (!codename || !ClientPrefs.data.importCodename)) continue;
			var errors:Array<String> = [];
			if(vslice) importVSlice(root, errors);
			else
			{
				importCodename(root, errors);
				#if HSCRIPT_ALLOWED guard('scripts', errors, () -> api.mods.ModChecker.scan(root, errors)); #end
			}
			if(!FileSystem.exists(root + 'pack.json')) write(root + 'pack.json', {name: folder, description: vslice ? 'Imported V-Slice mod' : 'Imported Codename Engine mod'});
			File.saveContent(marker, errors.join('\n'));
			for(error in errors) trace(error);
		}
	}

	static function list(path:String):Array<String>
		return FileSystem.exists(path) && FileSystem.isDirectory(path) ? FileSystem.readDirectory(path) : [];

	static function isCodename(root:String):Bool
	{
		for(song in list(root + 'songs'))
			if(FileSystem.exists(root + 'songs/$song/charts')) return true;
		return false;
	}

	static function read(path:String):Dynamic
		return Json.parse(File.getContent(path));

	static function folderFor(path:String)
	{
		var folder = path.substr(0, path.lastIndexOf('/'));
		if(!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
	}

	static function write(path:String, data:Dynamic)
	{
		if(FileSystem.exists(path) && !force) return;
		folderFor(path);
		File.saveContent(path, Json.stringify(data, '\t'));
	}

	static function copy(from:String, to:String)
	{
		if(!FileSystem.exists(from)) return;
		if(FileSystem.isDirectory(from))
		{
			for(file in FileSystem.readDirectory(from)) copy('$from/$file', '$to/$file');
		}
		else if(!FileSystem.exists(to))
		{
			folderFor(to);
			File.copy(from, to);
		}
	}

	static function guard(label:String, errors:Array<String>, task:Void->Void)
	{
		try task() catch(e:Dynamic) errors.push('$label: $e');
	}

	static function songPath(name:String):String
		return Paths.formatToSongPath(name);

	static function saveChart(root:String, id:String, difficulty:String, notes:Array<Array<Dynamic>>, changes:Array<{t:Float, bpm:Float}>, focus:Array<{t:Float, player:Bool}>, info:Dynamic, events:Array<Dynamic>)
	{
		changes.sort((a, b) -> Reflect.compare(a.t, b.t));
		focus.sort((a, b) -> Reflect.compare(a.t, b.t));
		notes.sort((a, b) -> Reflect.compare((a[0]:Float), (b[0]:Float)));
		var end:Float = 0;
		for(note in notes) end = Math.max(end, (note[0]:Float) + (note[2]:Float));
		var sections:Array<Dynamic> = [];
		var time:Float = 0;
		var bpm:Float = changes.length > 0 ? changes[0].bpm : 100;
		var first = bpm;
		var index = 0;
		var mustHit = false;
		while(time <= end)
		{
			var previous = bpm;
			for(change in changes) if(change.t <= time + 10) bpm = change.bpm;
			var next = time + 240000 / bpm;
			for(event in focus) if(event.t < time + (next - time) / 2) mustHit = event.player;
			var inside:Array<Dynamic> = [];
			while(index < notes.length && (notes[index][0]:Float) < next - 1) inside.push(notes[index++]);
			sections.push({sectionNotes: inside, sectionBeats: 4, mustHitSection: mustHit, changeBPM: bpm != previous, bpm: bpm, gfSection: false, altAnim: false});
			time = next;
		}
		var suffix = difficulty.toLowerCase() == 'normal' ? '' : '-' + difficulty.toLowerCase();
		write(root + 'data/$id/$id$suffix.json', {format: 'psych_v1', song: id, notes: sections, events: ClientPrefs.data.importEvents ? events : [], bpm: first, speed: info.speed, needsVoices: info.voices,
			player1: info.player, player2: info.opponent, gfVersion: info.girlfriend, stage: stageName(root, info.stage), offset: 0});
	}

	static final hardcoded:Array<String> = ['stage', 'spooky', 'philly', 'limo', 'mall', 'mallEvil', 'school', 'schoolEvil', 'tank', 'phillyStreets', 'phillyBlazin'];

	static function stageName(root:String, name:String):String
	{
		if(FileSystem.exists(root + 'data/stages/$name.xml'))
			return hardcoded.contains(name) ? 'cne-$name' : name;
		if(FileSystem.exists(root + 'data/stages/$name.hx') || FileSystem.exists(root + 'stages/$name.json'))
			return name;
		return stages.get(name) ?? 'stage';
	}

	static function files(path:String, extension:String, prefix:String = ''):Array<String>
	{
		var result:Array<String> = [];
		for(file in list(path + prefix))
		{
			if(FileSystem.isDirectory(path + prefix + file)) result = result.concat(files(path, extension, '$prefix$file/'));
			else if(file.endsWith(extension)) result.push(prefix + file);
		}
		return result;
	}

	static function exists(root:String, path:String):Bool
		return api.mods.ModAssets.insensitive(root + path) != null;

	static function animate(root:String, key:String):Bool
		return exists(root, 'images/$key/Animation.json');

	static function resolveSheets(root:String, key:String):Array<String>
	{
		var folder = api.mods.ModAssets.insensitive(root + 'images/$key');
		if(folder == null || !FileSystem.isDirectory(folder) || animate(root, key)) return [key];
		var sheets:Array<String> = [];
		for(file in list(folder))
		{
			if(!file.toLowerCase().endsWith('.png')) continue;
			var base = file.substr(0, file.length - 4);
			if(['xml', 'txt', 'json'].filter(extension -> exists(root, 'images/$key/$base.$extension')).length > 0) sheets.push('$key/$base');
		}
		sheets.sort(Reflect.compare);
		return sheets.length > 0 ? sheets : [key];
	}

	static function sheets(root:String, node:Xml, key:String):String
	{
		var extra:Array<String> = [];
		for(child in node.elements())
		{
			if(child.nodeName != 'spritesheet' && child.nodeName != 'sheet') continue;
			var path = child.get('path') ?? (child.firstChild() != null ? child.firstChild().nodeValue : null);
			if(path != null) extra.push(StringTools.trim(path));
		}
		var keys = extra.length == 0 ? [key] : (exists(root, 'images/$key.png') || exists(root, 'images/$key') ? [key] : []).concat(extra);
		var result:Array<String> = [];
		for(item in keys)
			for(sheet in resolveSheets(root, item))
				if(!result.contains(sheet)) result.push(sheet);
		return result.join(',');
	}

	static function event(time:Float, name:String, first:Dynamic = '', second:Dynamic = ''):Array<Dynamic>
		return [time, [[name, Std.string(first), Std.string(second)]]];

	static function target(name:String):String
		return switch(name) {
			case 'bf' | 'boyfriend': 'bf';
			case 'gf' | 'girlfriend': 'gf';
			default: 'dad';
		}

	static function vsliceEvents(source:Array<Dynamic>, speed:Float, bpm:Float):Array<Dynamic>
	{
		var result:Array<Dynamic> = [];
		for(item in source)
		{
			var v:Dynamic = item.v;
			if(v == null) continue;
			if(item.e == 'PlayAnimation' && v.anim != null)
				result.push(event(item.t, 'Play Animation', v.anim, target(v.target)));
			else if(item.e == 'ScrollSpeed' && v.scroll != null)
				result.push(event(item.t, 'Change Scroll Speed', v.absolute == true ? v.scroll / speed : v.scroll, (v.duration ?? 4) * 15 / bpm));
		}
		return result;
	}

	static function codenameEvents(source:Array<Dynamic>, lines:Array<Dynamic>, speed:Float, bpm:Float):Array<Dynamic>
	{
		var result:Array<Dynamic> = [];
		for(item in source)
		{
			var p:Array<Dynamic> = item.params;
			if(p == null) p = [];
			if(item.name == 'Camera Movement' || item.name == 'BPM Change') continue;
			if(['Play Animation', 'Scroll Speed Change', 'Add Camera Zoom'].contains(item.name) && p.length < 2) continue;
			switch(item.name)
			{
				case 'Play Animation':
					var line:Dynamic = lines[p[0]];
					if(line != null) result.push(event(item.time, 'Play Animation', p[1], line.type == 1 ? 'bf' : line.type == 2 ? 'gf' : 'dad'));
				case 'Scroll Speed Change':
					var duration:Float = p[0] == true && p.length > 2 ? p[2] * 15 / bpm : 0;
					result.push(event(item.time, 'Change Scroll Speed', (p[1]:Float) / speed, duration));
				case 'Add Camera Zoom':
					if(p[1] == 'camHUD') result.push(event(item.time, 'Add Camera Zoom', 0, p[0]));
					else result.push(event(item.time, 'Add Camera Zoom', p[0], 0));
				default:
					result.push(event(item.time, 'CNE:' + item.name, Json.stringify(p)));
			}
		}
		return result;
	}

	static function week(root:String, file:String, name:String, songs:Array<String>, icons:Map<String, String>, difficulties:Array<String>)
	{
		if(songs.length == 0) return;
		write(root + 'weeks/$file.json', {songs: [for(song in songs) ([song, icons.get(song) ?? 'face', colors.get(song) ?? [146, 113, 253]]:Array<Dynamic>)], weekCharacters: ['dad', 'bf', 'gf'],
			weekBackground: 'stage', weekName: name, storyName: name, weekBefore: '', difficulties: difficulties.join(', '), startUnlocked: true,
			hiddenUntilUnlocked: false, hideStoryMode: false, hideFreeplay: false, freeplayColor: [146, 113, 253]});
	}

	static function importVSlice(root:String, errors:Array<String>)
	{
		guard('images', errors, () -> copy(root + 'shared/images', root + 'images'));
		colors = [];
		var icons:Map<String, String> = [];
		var difficulties:Array<String> = [];
		var imported:Array<String> = [];
		for(id in list(root + 'data/songs'))
			guard(id, errors, () -> {
				var base = root + 'data/songs/$id/$id';
				var meta:Dynamic = read('$base-metadata.json');
				var chart:Dynamic = read('$base-chart.json');
				var who:Dynamic = meta.playData.characters;
				var song = songPath(id);
				var focus:Array<{t:Float, player:Bool}> = [];
				var events:Array<Dynamic> = chart.events ?? [];
				for(event in events)
					if(event.e == 'FocusCamera')
					{
						var target:Dynamic = event.v;
						var char:Dynamic = Std.isOfType(target, Int) || Std.isOfType(target, String) ? target : target.char;
						focus.push({t: event.t, player: Std.string(char) == '0'});
					}
				var changes:Array<{t:Float, bpm:Float}> = [for(change in (meta.timeChanges:Array<Dynamic>)) {t: (change.t:Float), bpm: (change.bpm:Float)}];
				for(difficulty in (meta.playData.difficulties:Array<String>))
				{
					var source:Array<Dynamic> = Reflect.field(chart.notes, difficulty);
					if(source == null) continue;
					var notes:Array<Array<Dynamic>> = [for(note in source) [note.t, note.d, note.l ?? 0, note.k ?? '']];
					var speed:Float = Reflect.field(chart.scrollSpeed, difficulty) ?? Reflect.field(chart.scrollSpeed, 'default') ?? 1;
					saveChart(root, song, difficulty, notes, changes, focus, {speed: speed,
						voices: FileSystem.exists(root + 'songs/$id/Voices-${who.player}.ogg'), player: who.player, opponent: who.opponent, girlfriend: who.girlfriend, stage: meta.playData.stage}, vsliceEvents(events, speed, changes[0].bpm));
					var label = difficulty.charAt(0).toUpperCase() + difficulty.substr(1);
					if(!difficulties.contains(label)) difficulties.push(label);
				}
				copy(root + 'songs/$id/Inst.ogg', root + 'songs/$song/Inst.ogg');
				copy(root + 'songs/$id/Voices-${who.player}.ogg', root + 'songs/$song/Voices-Player.ogg');
				copy(root + 'songs/$id/Voices-${who.opponent}.ogg', root + 'songs/$song/Voices-Opponent.ogg');
				icons.set(song, who.opponent);
				imported.push(song);
			});
		for(file in list(root + 'data/characters'))
			if(file.endsWith('.json'))
				guard(file, errors, () -> {
					var char:Dynamic = read(root + 'data/characters/$file');
					var images:Array<String> = [clean(char.assetPath)];
					var animations:Array<Dynamic> = [];
					for(anim in (char.animations:Array<Dynamic>))
					{
						if(anim.assetPath != null && !images.contains(clean(anim.assetPath))) images.push(clean(anim.assetPath));
						animations.push({anim: anim.name, name: anim.prefix, fps: anim.frameRate ?? 24, loop: anim.looped ?? false, indices: anim.frameIndices ?? [], offsets: anim.offsets ?? [0, 0]});
					}
					character(root, file, images.join(','), animations, {scale: char.scale ?? 1, sing: char.singTime ?? 4, icon: char.healthIcon != null ? char.healthIcon.id : file.substr(0, file.length - 5),
						position: char.offsets ?? [0, 0], camera: char.cameraOffsets ?? [0, 0], flip: char.flipX ?? false, pixel: char.isPixel ?? false, color: [161, 161, 161]});
				});
		var used:Array<String> = [];
		for(file in list(root + 'data/levels'))
			if(file.endsWith('.json'))
				guard(file, errors, () -> {
					var level:Dynamic = read(root + 'data/levels/$file');
					var songs = [for(song in (level.songs:Array<String>)) if(imported.contains(songPath(song))) songPath(song)];
					used = used.concat(songs);
					week(root, file.substr(0, file.length - 5), level.name ?? file, songs, icons, difficulties);
				});
		week(root, 'imported-' + songPath(root.split('/')[root.split('/').length - 2]), 'Imported Songs', imported.filter(song -> !used.contains(song)), icons, difficulties);
	}

	static function clean(path:String):String
		return path.substr(path.indexOf(':') + 1);

	static function character(root:String, file:String, image:String, animations:Array<Dynamic>, info:Dynamic)
	{
		var name = file.substr(0, file.lastIndexOf('.'));
		write(root + 'characters/$name.json', {animations: animations, image: image, scale: info.scale, sing_duration: info.sing, healthicon: info.icon, position: info.position,
			camera_position: info.camera, flip_x: info.flip, no_antialiasing: info.pixel, healthbar_colors: info.color, vocals_file: null});
	}

	static function element(path:String):Xml
	{
		var xml = Xml.parse(File.getContent(path));
		for(child in xml.elements()) return child;
		return null;
	}

	static function number(node:Xml, name:String, fallback:Float):Float
	{
		var value = Std.parseFloat(node.get(name) ?? '');
		return Math.isNaN(value) ? fallback : value;
	}

	static function indices(text:String):Array<Int>
	{
		var result:Array<Int> = [];
		if(text == null || text.length == 0) return result;
		for(part in text.split(','))
		{
			var range = part.split('..');
			var from = Std.parseInt(range[0]);
			var to = range.length > 1 ? Std.parseInt(range[1]) : from;
			if(from == null || to == null) continue;
			var step = to < from ? -1 : 1;
			while(from != to + step)
			{
				result.push(from);
				from += step;
			}
		}
		return result;
	}

	static function codenameStage(root:String, file:String)
	{
		var node = element(root + 'data/stages/$file');
		var folder = node.get('folder') ?? '';
		if(folder.length > 0 && !folder.endsWith('/')) folder += '/';
		var positions:Map<String, Array<Float>> = ['boyfriend' => [770, 100], 'gf' => [400, 130], 'dad' => [100, 100]];
		var cameras:Map<String, Array<Float>> = ['boyfriend' => [0, 0], 'gf' => [0, 0], 'dad' => [0, 0]];
		var objects:Array<Dynamic> = [];
		var found:Array<String> = [];
		function parse(parent:Xml, filters:Int)
			for(item in parent.elements())
			{
				var tag = item.nodeName.toLowerCase();
				var who = switch(tag) {
					case 'boyfriend' | 'bf' | 'player': 'boyfriend';
					case 'girlfriend' | 'gf': 'gf';
					case 'dad' | 'opponent': 'dad';
					default: null;
				}
				if(who != null)
				{
					positions.set(who, [number(item, 'x', positions.get(who)[0]), number(item, 'y', positions.get(who)[1])]);
					cameras.set(who, [number(item, 'camxoffset', 0), number(item, 'camyoffset', 0)]);
					objects.push({type: who});
					found.push(who);
					continue;
				}
				if(tag.indexOf('memory') != -1)
				{
					parse(item, tag.indexOf('low') != -1 ? 1 : 2);
					continue;
				}
				if(tag != 'sprite' && tag != 'spr' && tag != 'sparrow' && tag != 'solid' && tag != 'box') continue;
				var solid = tag == 'solid' || tag == 'box';
				var scroll = number(item, 'scroll', 1);
				var scale = number(item, 'scale', 1);
				var image = solid ? '' : sheets(root, item, folder + (item.get('sprite') ?? item.get('name')));
				var flash = !solid && animate(root, image);
				var animations:Array<Dynamic> = [for(anim in item.elementsNamed('anim')) {anim: anim.get('name'), name: anim.get('anim'), fps: Std.int(number(anim, 'fps', 24)),
					loop: anim.get('loop') == 'true' || item.get('type') == 'loop', indices: indices(anim.get('indices')), offsets: [number(anim, 'x', 0), number(anim, 'y', 0)]}];
				var animated = !solid && (animations.length > 0 || image.indexOf(',') != -1 || ['xml', 'txt', 'json'].filter(extension -> exists(root, 'images/$image.$extension')).length > 0);
				objects.push({type: solid ? 'square' : flash ? 'animateSprite' : animated ? 'animatedSprite' : 'sprite', keepHitbox: !solid && item.get('updateHitbox') != 'true', loop: item.get('type') == 'loop', name: item.get('name') ?? 'object${objects.length}', image: solid ? null : image,
					x: number(item, 'x', 0), y: number(item, 'y', 0), scroll: [number(item, 'scrollx', scroll), number(item, 'scrolly', scroll)],
					scale: solid ? [number(item, 'width', 1), number(item, 'height', 1)] : [number(item, 'scalex', scale), number(item, 'scaley', scale)],
					color: item.get('color') ?? '#FFFFFF', alpha: number(item, 'alpha', 1), angle: number(item, 'angle', 0), flipX: item.get('flipX') == 'true', flipY: item.get('flipY') == 'true',
					antialiasing: item.get('antialiasing') != 'false', animations: animations, firstAnimation: animations.length > 0 ? animations[0].anim : null, filters: filters});
			}
		parse(node, 3);
		for(who in ['gf', 'dad', 'boyfriend']) if(!found.contains(who)) objects.push({type: who});
		write(root + 'stages/' + stageName(root, file.substr(0, file.length - 4)) + '.json', {directory: '', defaultZoom: number(node, 'zoom', 1.05), stageUI: 'normal',
			boyfriend: positions.get('boyfriend'), girlfriend: positions.get('gf'), opponent: positions.get('dad'), hide_girlfriend: false,
			camera_boyfriend: cameras.get('boyfriend'), camera_opponent: cameras.get('dad'), camera_girlfriend: cameras.get('gf'), camera_speed: 1, objects: objects});
	}

	static function iconOf(root:String, name:String):String
	{
		var path = root + 'data/characters/$name.xml';
		if(!FileSystem.exists(path)) return name;
		try return element(path).get('icon') ?? name catch(e:Dynamic) return name;
	}

	static function freeplayIcon(root:String, wanted:Array<Dynamic>, opponent:String):String
	{
		for(name in wanted)
		{
			if(name == null || name == 'face') continue;
			for(path in ['$name', 'icon-$name', '$name/icon'])
				if(api.mods.ModAssets.insensitive(root + 'images/icons/$path.png') != null) return name;
		}
		return iconOf(root, opponent);
	}

	static function importCodename(root:String, errors:Array<String>)
	{
		colors = [];
		var icons:Map<String, String> = [];
		var difficulties:Array<String> = [];
		var imported:Array<String> = [];
		for(file in list(root + 'data/stages'))
			if(file.endsWith('.xml'))
				guard(file, errors, () -> codenameStage(root, file));
		for(folder in list(root + 'songs'))
		{
			if(!FileSystem.exists(root + 'songs/$folder/charts')) continue;
			guard(folder, errors, () -> {
				var source = root + 'songs/$folder';
				var song = songPath(folder);
				var shared:Dynamic = FileSystem.exists('$source/meta.json') ? read('$source/meta.json') : {bpm: 100};
				for(file in list('$source/charts'))
				{
					if(!file.endsWith('.json')) continue;
					var chart:Dynamic = read('$source/charts/$file');
					var meta:Dynamic = chart.meta ?? shared;
					var types:Array<Dynamic> = chart.noteTypes ?? [];
					var notes:Array<Array<Dynamic>> = [];
					var names:Array<String> = ['dad', 'bf', 'gf'];
					var suffixes:Array<String> = ['', '', ''];
					for(line in (chart.strumLines:Array<Dynamic>))
					{
						var kind:Int = line.type;
						if(line.characters != null && line.characters.length > 0 && kind >= 0 && kind < 3) names[kind] = line.characters[0];
						if(line.vocalsSuffix != null && kind >= 0 && kind < 3) suffixes[kind] = line.vocalsSuffix;
						if(kind > 1) continue;
						for(note in (line.notes:Array<Dynamic>))
						{
							var type:Int = note.type ?? 0;
							notes.push([note.time, (note.id % 4) + (kind == 1 ? 0 : 4), note.sLen ?? 0, type > 0 && type <= types.length ? types[type - 1] : '']);
						}
					}
					var focus:Array<{t:Float, player:Bool}> = [];
					var changes:Array<{t:Float, bpm:Float}> = [{t: 0, bpm: meta.bpm ?? 100}];
					var events:Array<Dynamic> = chart.events ?? [];
					if(FileSystem.exists('$source/events.json'))
					{
						var extra:Array<Dynamic> = read('$source/events.json').events ?? [];
						events = events.concat(extra);
						events.sort((a, b) -> Reflect.compare((a.time:Float), (b.time:Float)));
					}
					for(event in events)
					{
						if(event.name == 'Camera Movement')
						{
							var line:Dynamic = (chart.strumLines:Array<Dynamic>)[event.params[0]];
							if(line != null) focus.push({t: event.time, player: line.type == 1});
						}
						else if(event.name == 'BPM Change') changes.push({t: event.time, bpm: event.params[0]});
					}
					var difficulty = file.substr(0, file.length - 5);
					saveChart(root, song, difficulty, notes, changes, focus, {speed: chart.scrollSpeed ?? 1, voices: list('$source/song').filter(name -> name.startsWith('Voices')).length > 0,
						player: names[1], opponent: names[0], girlfriend: names[2], stage: chart.stage ?? 'stage'}, codenameEvents(events, chart.strumLines, chart.scrollSpeed ?? 1, meta.bpm ?? 100));
					var label = difficulty.charAt(0).toUpperCase() + difficulty.substr(1);
					if(!difficulties.contains(label)) difficulties.push(label);
					icons.set(song, freeplayIcon(root, [meta.icon, shared.icon], names[0]));
					var tint:Dynamic = meta.color ?? shared.color;
					if(tint != null)
					{
						var value:Null<Int> = Std.isOfType(tint, String) ? Std.parseInt('0x' + StringTools.replace(tint, '#', '')) : Std.int(tint);
						if(value != null) colors.set(song, [(value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF]);
					}
					for(side in [{kind: 1, label: 'Player'}, {kind: 0, label: 'Opponent'}])
					{
						var suffix = suffixes[side.kind].length > 0 ? suffixes[side.kind] : '-' + names[side.kind];
						copy('$source/song/Voices$suffix.ogg', root + 'songs/$song/Voices-${side.label}.ogg');
					}
				}
				imported.push(song);
			});
		}
		for(file in files(root + 'data/characters/', '.xml'))
				guard(file, errors, () -> {
					var char = element(root + 'data/characters/$file');
					var name = file.substr(0, file.length - 4);
					var animations:Array<Dynamic> = [for(anim in char.elementsNamed('anim')) {anim: anim.get('name'), name: anim.get('anim'), fps: number(anim, 'fps', number(char, 'defFps', 24)),
						loop: anim.get('loop') == 'true', indices: indices(anim.get('indices')), offsets: [number(anim, 'x', 0), number(anim, 'y', 0)]}];
					var color = Std.parseInt('0x' + (char.get('color') ?? '#A1A1A1').replace('#', ''));
					character(root, file, sheets(root, char, 'characters/' + (char.get('sprite') ?? name)), animations, {scale: number(char, 'scale', 1), sing: number(char, 'holdTime', 4), icon: char.get('icon') ?? name,
						position: [number(char, 'x', 0), number(char, 'y', 0)], camera: [number(char, 'camx', 0), number(char, 'camy', 0)], flip: char.get('flipX') == 'true',
						pixel: char.get('antialiasing') == 'false', color: [(color >> 16) & 0xFF, (color >> 8) & 0xFF, color & 0xFF]});
				});
		var used:Array<String> = [];
		for(file in list(root + 'data/weeks/weeks'))
			if(file.endsWith('.xml'))
				guard(file, errors, () -> {
					var node = element(root + 'data/weeks/weeks/$file');
					var songs = [for(entry in node.elementsNamed('song')) songPath(StringTools.trim(entry.firstChild().nodeValue))].filter(song -> imported.contains(song));
					used = used.concat(songs);
					var name = file.substr(0, file.length - 4);
					week(root, name, node.get('name') ?? name, songs, icons, difficulties);
				});
		week(root, 'imported-' + songPath(root.split('/')[root.split('/').length - 2]), 'Imported Songs', imported.filter(song -> !used.contains(song)), icons, difficulties);
	}
}
#end
