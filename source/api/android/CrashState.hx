package api.android;

import flixel.FlxState;

class CrashState extends FlxState
{
	var report:String;
	var next:Void->FlxState;
	var wait:Float = 0.5;

	public function new(report:String, next:Void->FlxState)
	{
		super();
		this.report = report;
		this.next = next;
	}

	override function create()
	{
		super.create();
		if(FlxG.sound.music != null) FlxG.sound.music.stop();
		FlxG.camera.bgColor = 0xFF1A1020;
		var title = new FlxText(40, 30, FlxG.width - 80, 'The game hit an error', 40);
		title.color = 0xFFFF6B6B;
		add(title);
		var body = new FlxText(40, 100, FlxG.width - 80, report.length > 1400 ? report.substr(0, 1400) + '...' : report, 20);
		add(body);
		var hint = new FlxText(40, FlxG.height - 60, FlxG.width - 80, 'Tap or press ENTER to continue', 24);
		hint.alignment = CENTER;
		add(hint);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if(wait > 0)
		{
			wait -= elapsed;
			return;
		}
		var pressed = FlxG.mouse.justPressed || FlxG.keys.justPressed.ENTER;
		#if FLX_TOUCH
		for(touch in FlxG.touches.justStarted()) pressed = true;
		#end
		if(pressed)
		{
			FlxG.camera.bgColor = 0xFF000000;
			FlxG.switchState(next());
		}
	}
}
