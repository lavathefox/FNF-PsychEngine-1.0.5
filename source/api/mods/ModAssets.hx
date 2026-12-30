package api.mods;

#if MODS_ALLOWED
class ModAssets
{
	static var cache:Map<String, Array<String>> = [];

	public static function clear()
		cache = [];

	public static function insensitive(path:String):String
	{
		if(FileSystem.exists(path)) return path;
		var parts = [for(part in path.split('/')) if(part.length > 0) part];
		if(parts.length < 2 || parts[0] != 'mods') return null;
		var current = 'mods';
		for(i in 1...parts.length)
		{
			var files = cache.get(current);
			if(files == null)
			{
				if(!FileSystem.exists(current) || !FileSystem.isDirectory(current)) return null;
				files = FileSystem.readDirectory(current);
				cache.set(current, files);
			}
			var wanted = parts[i].toLowerCase();
			var found:String = null;
			for(file in files)
				if(file.toLowerCase() == wanted)
				{
					found = file;
					break;
				}
			if(found == null) return null;
			current += '/$found';
		}
		return current;
	}

	public static function hasImage(key:String):Bool
		return Paths.fileExists('images/$key.png', IMAGE) || Paths.fileExists('images/$key/Animation.json', TEXT);

	public static function characterImage(image:String):String
		return [for(key in image.split(',')) locate(StringTools.trim(key))].join(',');

	static function locate(key:String):String
	{
		if(hasImage(key)) return key;
		var name = key.substr(key.lastIndexOf('/') + 1);
		for(candidate in ['characters/$name', name, 'characters/$name/$name', 'characters/$name/spritesheet'])
			if(hasImage(candidate)) return candidate;

		var folder = Paths.modFolders('images/$key');
		if(FileSystem.exists(folder) && FileSystem.isDirectory(folder))
		{
			var sheets:Array<String> = [];
			for(file in FileSystem.readDirectory(folder))
			{
				if(!file.toLowerCase().endsWith('.png')) continue;
				var base = file.substr(0, file.length - 4);
				for(extension in ['xml', 'txt', 'json'])
					if(FileSystem.exists('$folder/$base.$extension'))
					{
						sheets.push('$key/$base');
						break;
					}
			}
			sheets.sort(Reflect.compare);
			if(sheets.length > 0) return sheets.join(',');
		}
		return key;
	}
}
#end
