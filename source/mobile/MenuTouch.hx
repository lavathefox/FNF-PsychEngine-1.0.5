package mobile;

#if mobile
import flixel.FlxBasic;
import flixel.FlxState;
import flixel.input.touch.FlxTouch;
import flixel.math.FlxRect;
import mobile.TouchLayout;
import states.PlayState;

class MenuTouch
{
	static inline final TAP_DISTANCE:Float = 45;
	static inline final STEP_X:Float = 110;
	static inline final STEP_Y:Float = 70;

	static var anchors:Map<Int, FlxPoint> = [];
	static var starts:Map<Int, FlxPoint> = [];
	static var dragged:Array<Int> = [];

	static inline function xOf(touch:FlxTouch):Float
		return @:privateAccess touch._globalScreenX;

	static inline function yOf(touch:FlxTouch):Float
		return @:privateAccess touch._globalScreenY;

	static function forget(id:Int)
	{
		for(points in [anchors, starts])
		{
			if(!points.exists(id)) continue;
			points.get(id).put();
			points.remove(id);
		}
		dragged.remove(id);
	}

	public static function topState():FlxState
	{
		var state:FlxState = FlxG.state;
		while(state != null && state.subState != null) state = state.subState;
		return state;
	}

	public static function layout():TouchLayout
	{
		var state:FlxState = FlxG.state;
		while(state != null && state.subState != null && !Std.isOfType(state.subState, CustomFadeTransition)) state = state.subState;
		return layoutOf(state);
	}

	static function layoutOf(state:FlxState):TouchLayout
	{
		var layout:TouchLayout = NONE;
		if(Std.isOfType(state, MusicBeatState)) layout = cast(state, MusicBeatState).touchLayout;
		else if(Std.isOfType(state, MusicBeatSubstate)) layout = cast(state, MusicBeatSubstate).touchLayout;
		else if(Std.isOfType(state, flixel.FlxSubState)) layout = PAD;
		if(layout == PAD && Type.getClassName(Type.getClass(FlxG.state)).indexOf('.editors.') != -1) return TAP(HIDDEN);
		return layout;
	}

	public static function update()
	{
		if(ExternalInput.hideTouch())
		{
			for(id in [for(id in anchors.keys()) id]) forget(id);
			return;
		}
		var swipes = layoutOf(topState()).match(SWIPE(_));
		var active:Array<Int> = [];
		for(touch in FlxG.touches.list)
		{
			if(touch.released && !touch.justReleased) continue;
			var id = touch.touchPointID;
			active.push(id);
			var anchor = anchors.get(id);
			if(anchor == null || touch.justPressed)
			{
				forget(id);
				anchors.set(id, FlxPoint.get(xOf(touch), yOf(touch)));
				starts.set(id, FlxPoint.get(xOf(touch), yOf(touch)));
				continue;
			}
			if(TouchControls.owns(id)) continue;
			drag(id, anchor, xOf(touch) - anchor.x, yOf(touch) - anchor.y, swipes);
		}
		for(id in [for(id in anchors.keys()) id])
			if(!active.contains(id)) forget(id);
	}

	static function drag(id:Int, anchor:FlxPoint, x:Float, y:Float, swipes:Bool)
	{
		var vertical = Math.abs(y) >= Math.abs(x);
		var distance = vertical ? y : x;
		var size = vertical ? STEP_Y : STEP_X;
		if(Math.abs(distance) < size) return;
		var direction = distance < 0 ? -1 : 1;
		if(vertical) anchor.y += direction * size;
		else anchor.x += direction * size;
		if(!dragged.contains(id)) dragged.push(id);
		if(!swipes) return;
		if(vertical) TouchControls.tap(direction < 0 ? 'ui_down' : 'ui_up');
		else TouchControls.tap(direction < 0 ? 'ui_right' : 'ui_left');
	}

	static function isTap(touch:FlxTouch):Bool
	{
		if(!touch.justReleased || dragged.contains(touch.touchPointID) || TouchControls.owns(touch.touchPointID)) return false;
		var start = starts.get(touch.touchPointID);
		if(start == null) return true;
		var x = xOf(touch) - start.x;
		var y = yOf(touch) - start.y;
		return x * x + y * y <= TAP_DISTANCE * TAP_DISTANCE;
	}

	static function boundsOf(sprite:FlxSprite, camera:FlxCamera):FlxRect
	{
		if(!Std.isOfType(sprite, FlxSpriteGroup)) return sprite.getScreenBounds(null, camera);
		var total:FlxRect = null;
		var group:FlxSpriteGroup = cast sprite;
		for(member in group.members)
		{
			if(member == null || !member.exists || !member.visible) continue;
			var bounds = boundsOf(member, camera);
			if(bounds == null) continue;
			if(total == null) total = bounds;
			else
			{
				total.union(bounds);
				bounds.put();
			}
		}
		return total;
	}

	static function over(touch:FlxTouch, object:FlxBasic, camera:FlxCamera):Bool
	{
		if(!Std.isOfType(object, FlxSprite)) return touch.overlaps(object, camera);
		var bounds = boundsOf(cast object, camera);
		if(bounds == null) return false;
		var point = touch.getScreenPosition(camera);
		var inside = bounds.containsPoint(point);
		point.put();
		bounds.put();
		return inside;
	}

	static function cameraOf(object:FlxBasic, owner:FlxState):FlxCamera
	{
		@:privateAccess var own = object._cameras;
		if(own != null && own.length > 0) return own[0];
		var cameras = owner.cameras;
		return cameras != null && cameras.length > 0 ? cameras[0] : FlxG.camera;
	}

	public static function tapped(owner:FlxState, ?object:FlxBasic):Bool
	{
		if(ExternalInput.hideTouch() || owner != topState()) return false;
		for(touch in FlxG.touches.list)
			if(isTap(touch) && (object == null || over(touch, object, cameraOf(object, owner)))) return true;
		return false;
	}

	public static function holding():Bool
	{
		if(ExternalInput.hideTouch() || topState() != FlxG.state) return false;
		for(touch in FlxG.touches.list)
			if(touch.pressed && !TouchControls.owns(touch.touchPointID)) return true;
		return false;
	}

	public static function index(owner:FlxState, items:Array<FlxBasic>):Int
	{
		for(i => item in items)
			if(item != null && item.exists && item.visible && tapped(owner, item)) return i;
		return -1;
	}

	public static function list(owner:FlxState, items:Array<FlxBasic>, selected:Int, change:Int->Void)
	{
		var picked = index(owner, items);
		if(picked == -1) return;
		if(picked == selected) TouchControls.tap('accept');
		else change(picked - selected);
	}

	public static function halves(owner:FlxState, leftSelected:Bool)
	{
		if(!tapped(owner)) return;
		for(touch in FlxG.touches.list)
			if(isTap(touch))
			{
				TouchControls.tap((xOf(touch) < FlxG.width / 2) == leftSelected ? 'accept' : 'ui_left');
				return;
			}
	}
}
#end
