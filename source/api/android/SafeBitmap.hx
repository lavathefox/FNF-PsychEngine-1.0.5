package api.android;

import openfl.display.BitmapData;
import openfl.utils.Assets;

class SafeBitmap
{
	public static function load(path:String):BitmapData
	{
		if(path == null) return null;
		try
		{
			#if sys
			if(sys.FileSystem.exists(path))
			{
				var bitmap = BitmapData.fromBytes(sys.io.File.getBytes(path));
				if(bitmap != null) return bitmap;
			}
			#end
			if(Assets.exists(path, IMAGE)) return Assets.getBitmapData(path, false);
		}
		catch(e:Dynamic) trace('Could not load image "$path": $e');
		return null;
	}
}
