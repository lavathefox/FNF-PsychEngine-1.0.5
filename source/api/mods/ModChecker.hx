package api.mods;

#if (MODS_ALLOWED && HSCRIPT_ALLOWED)
class ModChecker
{
	public static function scan(root:String, errors:Array<String>)
	{
		var report:Array<String> = [];
		walk(root, '', report);
		var path = root + 'codename_report.txt';
		if(report.length == 0)
		{
			if(FileSystem.exists(path)) FileSystem.deleteFile(path);
			return;
		}
		File.saveContent(path, report.join('\n'));
		errors.push('${report.length} script warnings, see codename_report.txt');
	}

	static function walk(root:String, folder:String, report:Array<String>)
	{
		for(file in FileSystem.readDirectory(root + folder))
		{
			var path = folder + file;
			if(FileSystem.isDirectory(root + path)) walk(root, '$path/', report);
			else if(file.toLowerCase().endsWith('.hx') && !file.toLowerCase().endsWith('.ui.hx')) check(root + path, path, report);
		}
	}

	static function check(full:String, path:String, report:Array<String>)
	{
		var code = File.getContent(full);
		if(!ModScript.hasCode(code))
		{
			report.push('$path: skipped, the file has no script code');
			return;
		}
		var imports = ~/^[ \t]*import[ \t]+(funkin\.[\w\.]+)/;
		for(line in code.split('\n'))
			if(imports.match(line) && !CodenameShims.names.contains(imports.matched(1).split('.').pop()))
				report.push('$path: unsupported Codename import: ${imports.matched(1)}');
		try
		{
			var parser = new crowplexus.hscript.Parser();
			parser.allowTypes = parser.allowMetadata = parser.allowJSON = true;
			parser.parseString(ModScript.prepare(code, [], []), path);
		}
		catch(e:Dynamic)
			report.push('$path: parse error: $e');
	}
}
#end
