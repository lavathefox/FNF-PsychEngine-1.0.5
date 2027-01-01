package api.mods;

class CodenameShims
{
	public static final names:Array<String> = ['FunkinSprite', 'FunkinText', 'CustomShader', 'ModState', 'ModSwitchMenu', 'CoolUtil', 'Options',
		'Framerate', 'Logs', 'Charter', 'Conductor', 'Paths', 'PlayState', 'Alphabet', 'Character', 'Note', 'PauseSubState', 'GameOverSubstate', 'MainMenuState', 'FreeplayState', 'StoryMenuState'];

	static var framerateData:Dynamic;

	static final charterData:Dynamic = {instance: null, startHere: false, startTime: 0.0, autoSaved: false, undos: null};

	public static function framerate():Dynamic
	{
		if(framerateData == null)
		{
			var label = () -> {text: '', visible: true, alpha: 1.0, x: 0.0, y: 0.0};
			framerateData = {
				instance: null,
				debugMode: 0,
				offset: flixel.math.FlxPoint.get(),
				codenameBuildField: label(),
				fpsCounter: {visible: true, alpha: 1.0, fpsNum: label(), fpsLabel: label()},
				memoryCounter: {visible: true, alpha: 1.0, memoryText: label(), memoryPeakText: label()}
			};
		}
		framerateData.instance = Main.fpsVar;
		return framerateData;
	}

	public static function charter():Dynamic
		return charterData;

	public static function logs():Dynamic
	{
		var write = (prefix:String, message:Dynamic) -> {
			var text = prefix + Std.string(message);
			if(ModLog.once(text)) Sys.println(text);
		};
		return {
			trace: (message:Dynamic, ?level:Dynamic, ?color:Dynamic) -> write('', message),
			traceColored: (parts:Array<Dynamic>, ?level:Dynamic) -> write('', [for(part in parts) Std.string(part.text ?? part)].join('')),
			infos: (message:Dynamic, ?color:Dynamic) -> write('INFO: ', message),
			verbose: (message:Dynamic, ?color:Dynamic) -> write('VERBOSE: ', message),
			warn: (message:Dynamic, ?color:Dynamic) -> write('WARNING: ', message),
			error: (message:Dynamic, ?color:Dynamic) -> write('ERROR: ', message)
		};
	}
}
