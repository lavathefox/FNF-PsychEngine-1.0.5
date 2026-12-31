package api.mods;

#if sys
import openfl.media.Sound;

class ModAudio
{
	static var failed:Map<String, Bool> = [];

	public static function load(path:String):Sound
	{
		if(failed.exists(path)) return null;
		try return Sound.fromFile(path)
		catch(e:Dynamic)
		{
			failed.set(path, true);
			report('Could not load "$path": ${describe(path)}');
			return null;
		}
	}

	static function describe(path:String):String
	{
		try
		{
			var bytes = File.getBytes(path);
			if(bytes.length == 0) return 'the file is empty.';
			var length = bytes.length < 64 ? bytes.length : 64;
			var head = [for(i in 0...length) String.fromCharCode(32 > bytes.get(i) || bytes.get(i) > 126 ? 46 : bytes.get(i))].join('');
			if(head.indexOf('OpusHead') != -1) return 'it uses Opus. Convert it to OGG Vorbis.';
			if(head.startsWith('ID3')) return 'it is an MP3 renamed to .ogg. Convert it to OGG Vorbis.';
			if(head.indexOf('ftyp') != -1) return 'it is an M4A/MP4 file. Convert it to OGG Vorbis.';
			if(head.startsWith('version https://git-lfs')) return 'it is a Git LFS pointer, not the real audio.';
		}
		catch(e:Dynamic) return 'the file cannot be read.';
		return 'the file is corrupted or unsupported. Convert it to OGG Vorbis.';
	}

	static function report(message:String)
	{
		trace(message);
		if(ModLog.once(message) && PlayState.instance != null && FlxG.state == PlayState.instance)
			PlayState.instance.addTextToDebug(message, FlxColor.RED);
	}
}
#end
