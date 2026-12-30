package mobile;

#if android
import lime.system.JNI;

class AndroidAPI
{
	static inline final CLASS = 'com/psychengine/mobile/PsychAPI';

	static var externalInput:Dynamic;

	static function method(name:String, signature:String):Dynamic
		return JNI.createStaticMethod(CLASS, name, signature);

	public static function hasStorageAccess():Bool
		return method('hasStorageAccess', '()Z')();

	public static function requestStorageAccess()
		method('requestStorageAccess', '()V')();

	public static function externalRoot():String
		return method('externalRoot', '()Ljava/lang/String;')() + '/.PsychEngineNew/';

	public static function privateRoot():String
		return method('privateRoot', '()Ljava/lang/String;')() + '/.PsychEngineNew/';

	public static function setupScreen()
		method('setupScreen', '()V')();

	public static function vibrate(milliseconds:Int)
		method('vibrate', '(I)V')(milliseconds);

	public static function toast(message:String)
		method('toast', '(Ljava/lang/String;)V')(message);

	public static function hasExternalInput():Bool
	{
		if(externalInput == null) externalInput = method('hasExternalInput', '()Z');
		return externalInput();
	}

	public static function isTablet():Bool
		return method('isTablet', '()Z')();

	public static function useRoot(root:String):Bool
	{
		try
		{
			if(!FileSystem.exists(root + 'mods')) FileSystem.createDirectory(root + 'mods');
			if(!FileSystem.exists(root + 'assets')) FileSystem.createDirectory(root + 'assets');
			File.saveContent(root + '.nomedia', '');
			Sys.setCwd(root);
			return true;
		}
		catch(e:Dynamic)
		{
			trace('Cannot use $root: $e');
			return false;
		}
	}
}
#end
