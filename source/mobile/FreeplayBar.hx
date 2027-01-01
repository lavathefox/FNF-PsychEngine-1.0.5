package mobile;

#if mobile
import flixel.group.FlxSpriteGroup;

class FreeplayBar extends FlxSpriteGroup
{
	static final ids:Array<String> = ['listen', 'changers', 'reset'];
	static final labels:Array<String> = ['LISTEN', 'CHANGERS', 'RESET'];
	var buttons:Array<FlxSprite> = [];

	public function new()
	{
		super();
		for(i in 0...ids.length)
		{
			var x = FlxG.width - 190;
			var y = 100 + i * 80;
			var button = new FlxSprite(x, y).makeGraphic(170, 64, 0xFF000000);
			button.alpha = 0.6;
			add(button);
			buttons.push(button);
			var label = new FlxText(x, y + 18, 170, labels[i], 24);
			label.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER);
			add(label);
		}
		scrollFactor.set();
	}

	public function poll():String
	{
		for(touch in FlxG.touches.justStarted())
			for(i => button in buttons)
				if(touch.overlaps(button, camera))
				{
					api.android.DeviceAPI.vibrate(20);
					return ids[i];
				}
		return null;
	}
}
#end
