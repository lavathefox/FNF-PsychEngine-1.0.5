package mobile;

#if mobile
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.TouchEvent;
import openfl.geom.Rectangle;
import flixel.system.scaleModes.FillScaleMode;
import flixel.system.scaleModes.RatioScaleMode;
import states.PlayState;
import scripting.ScriptedState;
import scripting.ScriptedOptionsSubState;

class TouchControls extends Sprite
{
	public static var external:Bool = false;

	static var held:Map<String, Int> = [];
	static var pending:Map<String, Bool> = [];
	static var pendingRelease:Map<String, Bool> = [];
	static var pressedNow:Map<String, Bool> = [];
	static var releasedNow:Map<String, Bool> = [];

	var buttons:Array<{id:String, area:Rectangle}> = [];
	var touches:Map<Int, String> = [];
	var layout:String = '';
	var filled:Bool = false;

	public static function pressed(id:String):Bool
		return held.exists(id) && held.get(id) > 0;

	public static function justPressed(id:String):Bool
		return pressedNow.exists(id);

	public static function justReleased(id:String):Bool
		return releasedNow.exists(id);

	public static function press(id:String):Bool
	{
		held.set(id, (held.exists(id) ? held.get(id) : 0) + 1);
		if(held.get(id) != 1) return false;
		pending.set(id, true);
		return true;
	}

	public static function release(id:String):Bool
	{
		if(!pressed(id)) return false;
		held.set(id, held.get(id) - 1);
		if(held.get(id) > 0) return false;
		pendingRelease.set(id, true);
		return true;
	}

	public static function playing():Bool
	{
		var play = PlayState.instance;
		return play != null && FlxG.state == play && play.subState == null && !play.inCutscene;
	}

	public static function init()
	{
		var controls = new TouchControls();
		Lib.current.stage.addChild(controls);
		openfl.ui.Multitouch.inputMode = openfl.ui.MultitouchInputMode.TOUCH_POINT;
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_BEGIN, (e:TouchEvent) -> {
			external = false;
			controls.touch(e.touchPointID, e.stageX, e.stageY);
			if(!controls.touches.exists(e.touchPointID)) Gestures.begin(e.touchPointID, e.stageX, e.stageY);
		});
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_MOVE, (e:TouchEvent) -> {
			if(controls.touches.exists(e.touchPointID)) controls.touch(e.touchPointID, e.stageX, e.stageY);
			else Gestures.move(e.touchPointID, e.stageX, e.stageY);
		});
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_END, (e:TouchEvent) -> {
			controls.end(e.touchPointID);
			Gestures.end(e.touchPointID);
		});
		FlxG.signals.preUpdate.add(controls.step);
		#if android
		FlxG.signals.focusGained.add(AndroidAPI.setupScreen);
		AndroidAPI.setupScreen();
		#end
		Hitbox.init();
	}

	public static inline function hidden():Bool
		return external && ClientPrefs.data.autoHideTouch;

	function new()
	{
		super();
	}

	function step()
	{
		if(FlxG.keys.firstJustPressed() > 0 || FlxG.gamepads.anyJustPressed(ANY)) external = true;
		Gestures.step();
		pressedNow = pending;
		releasedNow = pendingRelease;
		pending = [];
		pendingRelease = [];
		if(filled != ClientPrefs.data.fillScreen)
		{
			filled = ClientPrefs.data.fillScreen;
			FlxG.scaleMode = filled ? new FillScaleMode() : new RatioScaleMode();
		}
		var scripted = Std.isOfType(FlxG.state, ScriptedState) || Std.isOfType(FlxG.state.subState, ScriptedOptionsSubState);
		var free = !playing() && !hidden();
		var pad = free && (ClientPrefs.data.virtualPad || scripted);
		var back = free && !pad && !(Std.isOfType(FlxG.state, states.TitleState) && FlxG.state.subState == null);
		var key = '$pad $back ${stage.stageWidth} ${stage.stageHeight} ${ClientPrefs.data.touchAlpha} ${ClientPrefs.data.touchScale}';
		if(key != layout)
		{
			layout = key;
			build(pad, back);
		}
	}

	function build(pad:Bool, back:Bool)
	{
		for(point in [for(point in touches.keys()) point]) end(point);
		buttons = [];
		graphics.clear();
		var w:Float = stage.stageWidth;
		var h:Float = stage.stageHeight;
		var s = h * 0.13 * ClientPrefs.data.touchScale;
		function button(id:String, x:Float, y:Float, color:Int, size:Float)
		{
			buttons.push({id: id, area: new Rectangle(x, y, size, size)});
			graphics.lineStyle(3, color, ClientPrefs.data.touchAlpha);
			graphics.beginFill(color, ClientPrefs.data.touchAlpha * 0.6);
			graphics.drawRoundRect(x, y, size, size, 24);
			graphics.endFill();
		}
		if(back)
		{
			var size = s * 0.8;
			var x = w - size * 1.4;
			var y = h - size * 1.4;
			button('back', x, y, 0xF9393F, size);
			graphics.lineStyle(6, 0xFFFFFF, ClientPrefs.data.touchAlpha);
			graphics.moveTo(x + size * 0.58, y + size * 0.25);
			graphics.lineTo(x + size * 0.35, y + size * 0.5);
			graphics.lineTo(x + size * 0.58, y + size * 0.75);
		}
		if(!pad) return;
		button('ui_left', s * 0.3, h - s * 2.2, 0xC24B99, s);
		button('ui_down', s * 1.35, h - s * 1.15, 0x00FFFF, s);
		button('ui_up', s * 1.35, h - s * 3.25, 0x12FA05, s);
		button('ui_right', s * 2.4, h - s * 2.2, 0xF9393F, s);
		button('accept', w - s * 1.4, h - s * 1.5, 0x12FA05, s);
		button('back', w - s * 2.6, h - s * 1.5, 0xF9393F, s);
	}

	function touch(point:Int, x:Float, y:Float)
	{
		var found:String = null;
		for(button in buttons) if(button.area.contains(x, y)) found = button.id;
		if(touches.get(point) == found) return;
		end(point);
		if(found == null) return;
		touches.set(point, found);
		press(found);
	}

	function end(point:Int)
	{
		var id = touches.get(point);
		if(id == null) return;
		touches.remove(point);
		release(id);
	}
}
#end
