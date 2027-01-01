package mobile;

#if android
import states.TitleState;

class CopyState extends flixel.FlxState
{
	var label:FlxText;
	var queue:Array<String>;
	var total:Int = 0;
	var failed:Int = 0;
	var root:String;
	var marker:String;
	var asked:Bool = false;

	override function create()
	{
		super.create();
		FlxG.android.preventDefaultKeys = [flixel.input.android.FlxAndroidKey.BACK];
		AndroidAPI.setupScreen();
		label = new FlxText(40, 260, FlxG.width - 80, '', 32);
		label.alignment = CENTER;
		add(label);
		if(AndroidAPI.hasStorageAccess()) prepare(AndroidAPI.externalRoot());
		else label.text = 'Tap to allow file access and create the PsychEngineNew folder.\nPress Back to use the app private folder instead.';
	}

	function prepare(path:String)
	{
		asked = false;
		if(!AndroidAPI.useRoot(path) && path != AndroidAPI.privateRoot())
		{
			label.text = 'Could not create the folder:\n$path\n${AndroidAPI.lastError}\n\nTap to try again.\nPress Back to use the app private folder instead.';
			return;
		}
		root = path;
		var meta = FlxG.stage.application.meta;
		marker = meta.get('version') + '-' + meta.get('build');
		var done = FileSystem.exists(root + '.installed') && File.getContent(root + '.installed') == marker;
		queue = [for(id in openfl.Assets.list()) if((id.startsWith('assets/') || id.startsWith('mods/') || id == 'modsList.txt') && !(FileSystem.exists(root + id) && (done || !id.startsWith('assets/')))) id];
		total = queue.length;
	}

	function copy(id:String)
	{
		try
		{
			var path = root + id;
			var folder = path.substr(0, path.lastIndexOf('/'));
			if(!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
			var bytes = lime.utils.Assets.getBytes(id);
			if(bytes != null) File.saveBytes(path, bytes);
			else failed++;
		}
		catch(e:Dynamic)
		{
			failed++;
			trace('Copy failed for $id: $e');
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if(queue == null)
		{
			if(asked && AndroidAPI.hasStorageAccess()) prepare(AndroidAPI.externalRoot());
			else if(FlxG.android.justReleased.BACK) prepare(AndroidAPI.privateRoot());
			else if(FlxG.mouse.justPressed)
			{
				if(AndroidAPI.hasStorageAccess()) prepare(AndroidAPI.externalRoot());
				else
				{
					asked = true;
					AndroidAPI.requestStorageAccess();
				}
			}
			return;
		}
		var start = haxe.Timer.stamp();
		while(queue.length > 0 && haxe.Timer.stamp() - start < 0.03) copy(queue.shift());
		label.text = 'Installing files: ${total - queue.length} / $total';
		if(queue.length == 0)
		{
			if(!FileSystem.exists(root + '.installed') || File.getContent(root + '.installed') != marker)
				AndroidAPI.toast('Game folder: $root');
			if(failed == 0) File.saveContent(root + '.installed', marker);
			else AndroidAPI.toast('$failed files could not be copied');
			AndroidAPI.setupScreen();
			#if LUA_ALLOWED Mods.pushGlobalMods(); #end
			Mods.loadTopMod();
			var report = api.android.CrashReport.take();
			FlxG.switchState(report != null ? new api.android.CrashState(report, () -> new TitleState()) : new TitleState());
		}
	}
}
#end
