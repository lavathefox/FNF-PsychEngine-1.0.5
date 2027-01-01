package objects;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class HealthIcon extends FlxSprite
{
	public var sprTracker:FlxSprite;
	private var isPlayer:Bool = false;
	private var char:String = '';

	public function new(char:String = 'face', isPlayer:Bool = false, ?allowGPU:Bool = true)
	{
		super();
		this.isPlayer = isPlayer;
		changeIcon(char, allowGPU);
		scrollFactor.set();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (sprTracker != null)
			setPosition(sprTracker.x + sprTracker.width + 12, sprTracker.y - 30);
	}

	public static function findPath(char:String):String
	{
		if(char == null || char.length == 0) return null;
		for(name in ['icons/$char', 'icons/icon-$char', 'icons/$char/icon'])
			if(Paths.fileExists('images/$name.png', IMAGE)) return name;
		return null;
	}

	public static function resolve(character:String, song:String):String
	{
		var wanted:String = character != null ? StringTools.trim(character) : '';
		if(wanted != 'face')
		{
			var found = fromCharacter(wanted);
			if(found != null) return found;
		}

		var opponent = fromCharacter(opponentOf(song));
		if(opponent != null) return opponent;

		var songName = Paths.formatToSongPath(song);
		return findPath(songName) != null ? songName : 'face';
	}

	static function fromCharacter(character:String):String
	{
		if(character == null || character.length == 0) return null;
		if(findPath(character) != null) return character;

		var data:Dynamic = readJson(Paths.getPath('characters/$character.json', TEXT));
		var icon:String = data != null ? data.healthicon : null;
		return findPath(icon) != null ? icon : null;
	}

	static function opponentOf(song:String):String
	{
		#if sys
		var folder:String = Paths.getPath('data/${Paths.formatToSongPath(song)}', TEXT);
		if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) return null;

		for(file in FileSystem.readDirectory(folder))
		{
			var lower = file.toLowerCase();
			if(!lower.endsWith('.json') || lower.startsWith('events')) continue;

			var chart:Dynamic = readJson('$folder/$file');
			if(chart == null) continue;
			if(chart.song != null && !Std.isOfType(chart.song, String)) chart = chart.song;
			if(chart.player2 != null) return chart.player2;
		}
		#end
		return null;
	}

	static function readJson(path:String):Dynamic
	{
		try
		{
			#if sys
			if(FileSystem.exists(path)) return tjson.TJSON.parse(File.getContent(path));
			#end
			if(openfl.utils.Assets.exists(path, TEXT)) return tjson.TJSON.parse(openfl.utils.Assets.getText(path));
		}
		catch(e:Dynamic) trace('Invalid JSON "$path": $e');
		return null;
	}

	static function loadIcon(name:String, allowGPU:Bool):flixel.graphics.FlxGraphic
	{
		#if MODS_ALLOWED
		var file:String = Paths.getPath('images/$name.png', IMAGE);
		if(file.startsWith('mods/'))
		{
			if(Paths.currentTrackedAssets.exists(file))
			{
				Paths.localTrackedAssets.push(file);
				return Paths.currentTrackedAssets.get(file);
			}
			var bitmap = api.android.SafeBitmap.load(file);
			if(bitmap != null) return Paths.cacheBitmap(file, null, bitmap, allowGPU);
		}
		#end
		return Paths.image(name, allowGPU);
	}

	private var iconOffsets:Array<Float> = [0, 0];
	public function changeIcon(char:String, ?allowGPU:Bool = true) {
		if(this.char != char) {
			var name:String = findPath(char) ?? 'icons/icon-face';

			var graphic = loadIcon(name, allowGPU);
			if(graphic == null) graphic = Paths.image('icons/icon-face', allowGPU);
			if(graphic == null)
			{
				makeGraphic(150, 150, FlxColor.TRANSPARENT);
				this.char = char;
				return;
			}
			var iSize:Float = Math.max(1, Math.round(graphic.width / graphic.height));
			loadGraphic(graphic, true, Math.floor(graphic.width / iSize), Math.floor(graphic.height));
			iconOffsets[0] = (width - 150) / iSize;
			iconOffsets[1] = (height - 150) / iSize;
			updateHitbox();

			animation.add(char, [for(i in 0...frames.frames.length) i], 0, false, isPlayer);
			animation.play(char);
			this.char = char;

			if(char.endsWith('-pixel'))
				antialiasing = false;
			else
				antialiasing = ClientPrefs.data.antialiasing;
		}
	}

	public var autoAdjustOffset:Bool = true;
	override function updateHitbox()
	{
		super.updateHitbox();
		if(autoAdjustOffset)
		{
			offset.x = iconOffsets[0];
			offset.y = iconOffsets[1];
		}
	}

	public function getCharacter():String {
		return char;
	}
}
