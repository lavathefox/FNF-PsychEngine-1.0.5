package api.mods;

#if sys
import haxe.crypto.Md5;
import haxe.io.Bytes;
import lime.media.AudioBuffer;
import openfl.media.Sound;
import sys.FileSystem;
import sys.io.File;
#if desktop
import sys.io.Process;
#end

class ModAudio
{
	static var failed:Map<String, String> = [];

	public static function load(path:String):Sound
	{
		var stamp = stampOf(path);
		if(failed.get(path) == stamp) return null;

		var sound:Sound = null;
		try
		{
			var bytes = File.getBytes(path);
			sound = decode(bytes);
			if(sound == null) sound = decode(fromFirstPage(bytes));
			if(sound == null) sound = decode(convert(path, stamp));
		}
		catch(e:Dynamic) trace(e);

		if(sound == null)
		{
			failed.set(path, stamp);
			report('Could not load "$path": ${describe(path)}');
		}
		else failed.remove(path);
		return sound;
	}

	static function stampOf(path:String):String
	{
		try
		{
			var stat = FileSystem.stat(path);
			return '${stat.size}-${stat.mtime.getTime()}';
		}
		catch(e:Dynamic) return 'missing';
	}

	static function decode(bytes:Bytes):Sound
	{
		if(bytes == null || bytes.length < 4) return null;
		var buffer = AudioBuffer.fromBytes(bytes);
		if(buffer == null || buffer.data == null || buffer.data.length == 0) return null;
		return Sound.fromAudioBuffer(buffer);
	}

	static function fromFirstPage(bytes:Bytes):Bytes
	{
		for(i in 1...bytes.length - 3)
			if(bytes.get(i) == 'O'.code && bytes.get(i + 1) == 'g'.code && bytes.get(i + 2) == 'g'.code && bytes.get(i + 3) == 'S'.code)
				return bytes.sub(i, bytes.length - i);
		return null;
	}

	static function convert(path:String, stamp:String):Bytes
	{
		#if desktop
		var folder = 'cache/audio';
		var target = '$folder/${Md5.encode('$path|$stamp')}.wav';
		if(!FileSystem.exists(target))
		{
			FileSystem.createDirectory(folder);
			var process = new Process('ffmpeg', ['-nostdin', '-y', '-loglevel', 'quiet', '-i', path, '-vn', '-c:a', 'pcm_s16le', '-ac', '2', '-ar', '44100', target]);
			var code = process.exitCode();
			process.close();
			if(code != 0)
			{
				if(FileSystem.exists(target)) FileSystem.deleteFile(target);
				return null;
			}
		}
		return File.getBytes(target);
		#else
		return null;
		#end
	}

	static function describe(path:String):String
	{
		try
		{
			var bytes = File.getBytes(path);
			if(bytes.length == 0) return 'the file is empty.';
			var length = bytes.length < 64 ? bytes.length : 64;
			var head = [for(i in 0...length) String.fromCharCode(32 > bytes.get(i) || bytes.get(i) > 126 ? 46 : bytes.get(i))].join('');
			var advice = #if desktop ' Put ffmpeg next to the game to convert it automatically, or convert it to OGG Vorbis.' #else ' Convert it to OGG Vorbis.' #end;
			if(head.indexOf('OpusHead') != -1) return 'it uses Opus.$advice';
			if(head.startsWith('ID3')) return 'it is an MP3 renamed to .ogg.$advice';
			if(head.indexOf('ftyp') != -1) return 'it is an M4A/MP4 file.$advice';
			if(head.startsWith('version https://git-lfs')) return 'it is a Git LFS pointer, not the real audio.';
			return 'the format is unsupported.$advice';
		}
		catch(e:Dynamic) return 'the file cannot be read.';
	}

	static function report(message:String)
	{
		trace(message);
		if(ModLog.once(message) && PlayState.instance != null && FlxG.state == PlayState.instance)
			PlayState.instance.addTextToDebug(message, FlxColor.RED);
	}
}
#end
