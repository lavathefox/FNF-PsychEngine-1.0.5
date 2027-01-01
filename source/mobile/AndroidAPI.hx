package mobile;

#if android
import lime.system.JNI;

class AndroidAPI
{
	static inline final CLASS = 'com/psychengine/mobile/PsychAPI';

	public static inline final FOLDER = 'PsychEngineNew';
	public static var lastError:String = '';

	static function method(name:String, signature:String):Dynamic
		return JNI.createStaticMethod(CLASS, name, signature);

	public static function hasStorageAccess():Bool
		return method('hasStorageAccess', '()Z')();

	public static function requestStorageAccess()
		method('requestStorageAccess', '()V')();

	public static function externalRoot():String
		return method('externalRoot', '()Ljava/lang/String;')() + '/$FOLDER/';

	public static function privateRoot():String
		return method('privateRoot', '()Ljava/lang/String;')() + '/$FOLDER/';

	public static function exitCause():String
		return method('exitCause', '()Ljava/lang/String;')();

	public static function setupScreen()
		method('setupScreen', '()V')();

	public static function vibrate(milliseconds:Int)
		method('vibrate', '(I)V')(milliseconds);

	public static function toast(message:String)
		method('toast', '(Ljava/lang/String;)V')(message);

	public static function isTablet():Bool
		return method('isTablet', '()Z')();

	static function migrate(root:String)
	{
		var target = haxe.io.Path.removeTrailingSlashes(root);
		var old = target.substr(0, target.lastIndexOf('/') + 1) + '.' + FOLDER;
		try
		{
			if(!FileSystem.exists(target) && FileSystem.exists(old)) FileSystem.rename(old, target);
		}
		catch(e:Dynamic) trace('Cannot move $old: $e');
	}

	public static function useRoot(root:String):Bool
	{
		try
		{
			migrate(root);
			if(!FileSystem.exists(root + 'mods')) FileSystem.createDirectory(root + 'mods');
			if(!FileSystem.exists(root + 'assets')) FileSystem.createDirectory(root + 'assets');
			File.saveContent(root + '.nomedia', '');
			Sys.setCwd(root);
			return true;
		}
		catch(e:Dynamic)
		{
			lastError = Std.string(e);
			trace('Cannot use $root: $e');
			return false;
		}
	}
}
#end
