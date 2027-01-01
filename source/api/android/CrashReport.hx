package api.android;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class CrashReport
{
	static inline final FOLDER = 'crash';
	static inline final SESSION = 'crash/session.txt';
	static inline final LAST = 'crash/last.txt';

	static var activity:String = null;
	static var hooked:Bool = false;
	public static var lastReport(default, null):String = '';

	public static function init()
	{
		if(hooked) return;
		hooked = true;
		#if cpp
		untyped __global__.__hxcpp_set_critical_error_handler(critical);
		#end
		FlxG.signals.focusLost.add(() -> remove(SESSION));
		FlxG.signals.focusGained.add(() -> if(activity != null) write(SESSION, activity));
	}

	static function critical(message:String)
	{
		save('Critical error while ${activity ?? "in the menus"}:\n$message');
	}

	public static function begin(text:String)
	{
		activity = text;
		write(SESSION, text);
	}

	public static function end()
	{
		activity = null;
		remove(SESSION);
	}

	public static function save(message:String)
	{
		lastReport = message;
		write(LAST, message);
		remove(SESSION);
	}

	public static function take():String
	{
		var report:String = read(LAST);
		var session:String = read(SESSION);
		if(report == null && session != null)
		{
			var cause:String = #if android mobile.AndroidAPI.exitCause() #else '' #end;
			if(cause != 'user')
				report = 'The game closed unexpectedly while $session.\n\n' + (cause == '' ? 'No Haxe error was raised and the system did not report a cause.' : cause);
		}
		remove(LAST);
		remove(SESSION);
		if(report != null) lastReport = report;
		return report;
	}

	static function write(path:String, text:String)
	{
		#if sys
		try
		{
			if(!FileSystem.exists(FOLDER)) FileSystem.createDirectory(FOLDER);
			File.saveContent(path, text);
		}
		catch(e:Dynamic) trace(e);
		#end
	}

	static function read(path:String):String
	{
		#if sys
		try
		{
			if(FileSystem.exists(path)) return File.getContent(path);
		}
		catch(e:Dynamic) trace(e);
		#end
		return null;
	}

	static function remove(path:String)
	{
		#if sys
		try
		{
			if(FileSystem.exists(path)) FileSystem.deleteFile(path);
		}
		catch(e:Dynamic) trace(e);
		#end
	}
}
