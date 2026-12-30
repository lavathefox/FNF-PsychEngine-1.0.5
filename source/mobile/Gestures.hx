package mobile;

#if mobile
import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.Alphabet;
import states.PlayState;
import states.MainMenuState;
import states.StoryMenuState;
import states.FreeplayState;

class Gestures
{
	static var point:Int = -1;
	static var startX:Float = 0;
	static var startY:Float = 0;
	static var lastX:Float = 0;
	static var lastY:Float = 0;
	static var startTime:Float = 0;
	static var moved:Bool = false;
	static var axis:Int = 0;
	static var holding:Bool = false;
	static var owner:Dynamic;
	static var queue:Array<String> = [];
	static var pulse:String;
	static var target:Alphabet;
	static var tries:Int = 0;
	static var tapped:Bool = false;

	static function current():Dynamic
	{
		var state:Dynamic = FlxG.state;
		while(state != null && state.subState != null) state = state.subState;
		return state;
	}

	static function cutscene():Bool
	{
		var play = PlayState.instance;
		return play != null && FlxG.state == play && play.subState == null && play.inCutscene;
	}

	static function allowed():Bool
	{
		var state = current();
		if(state == null || TouchControls.playing()) return false;
		var name = Type.getClassName(Type.getClass(state));
		return !name.startsWith('states.editors.') && name != 'states.ModsMenuState' && name != 'options.NoteOffsetState' && name != 'options.NotesColorSubState';
	}

	public static function begin(id:Int, x:Float, y:Float)
	{
		if(point != -1 || !allowed()) return;
		point = id;
		startX = lastX = x;
		startY = lastY = y;
		startTime = haxe.Timer.stamp();
		moved = false;
		axis = 0;
		target = null;
		queue = [];
		owner = current();
		if(cutscene())
		{
			holding = true;
			TouchControls.press('accept');
		}
	}

	public static function move(id:Int, x:Float, y:Float)
	{
		if(id != point || holding) return;
		var step = FlxG.stage.stageHeight * 0.09;
		if(!moved)
		{
			if(Math.abs(x - startX) < step * 0.5 && Math.abs(y - startY) < step * 0.5) return;
			moved = true;
			axis = Math.abs(x - startX) > Math.abs(y - startY) ? 1 : 2;
		}
		if(axis == 1)
		{
			while(Math.abs(x - lastX) >= step)
			{
				queue.push(x > lastX ? 'ui_right' : 'ui_left');
				lastX += x > lastX ? step : -step;
			}
		}
		else while(Math.abs(y - lastY) >= step)
		{
			queue.push(y > lastY ? 'ui_up' : 'ui_down');
			lastY += y > lastY ? step : -step;
		}
	}

	public static function end(id:Int)
	{
		if(id != point) return;
		point = -1;
		if(holding)
		{
			holding = false;
			TouchControls.release('accept');
		}
		else if(!moved && haxe.Timer.stamp() - startTime < 0.6) tapped = true;
	}

	public static function step()
	{
		if(pulse != null)
		{
			TouchControls.release(pulse);
			pulse = null;
			return;
		}
		if(owner != current())
		{
			queue = [];
			target = null;
			tapped = false;
			return;
		}
		if(tapped)
		{
			tapped = false;
			tap();
		}
		if(target != null) chase();
		if(pulse == null && queue.length > 0) send(queue.shift());
	}

	static function send(id:String)
	{
		pulse = id;
		TouchControls.press(id);
	}

	@:access(states.FreeplayState)
	static function distance(item:Alphabet):Int
		return Std.isOfType(current(), FreeplayState) ? item.targetY - FreeplayState.curSelected : item.targetY;

	static function chase()
	{
		var delta = distance(target);
		if(delta == 0 || tries++ > 60 || !target.exists) target = null;
		else send(delta > 0 ? 'ui_down' : 'ui_up');
	}

	static function over(sprite:FlxSprite, pad:Float = 0):Bool
	{
		if(sprite == null || !sprite.exists || !sprite.visible || sprite.alpha <= 0) return false;
		var x = (startX - FlxG.game.x) / FlxG.scaleMode.scale.x;
		var y = (startY - FlxG.game.y) / FlxG.scaleMode.scale.y;
		var position = sprite.getScreenPosition(null, FlxG.camera);
		var result = x >= position.x - pad && x <= position.x + sprite.width + pad && y >= position.y - pad && y <= position.y + sprite.height + pad;
		position.put();
		return result;
	}

	static function find(list:Array<FlxBasic>):Alphabet
	{
		var found:Alphabet = null;
		for(basic in list)
		{
			if(basic == null || !basic.exists || !basic.visible) continue;
			if(Std.isOfType(basic, Alphabet))
			{
				var item:Alphabet = cast basic;
				if(item.isMenuItem && over(item, 16)) found = item;
			}
			else if(Std.isOfType(basic, FlxTypedGroup))
			{
				var inner = find(cast (cast basic : FlxTypedGroup<FlxBasic>).members);
				if(inner != null) found = inner;
			}
		}
		return found;
	}

	static function tap()
	{
		var state:Dynamic = current();
		if(Std.isOfType(state, MainMenuState)) mainMenu(cast state);
		else if(Std.isOfType(state, StoryMenuState)) storyMenu(cast state);
		else
		{
			var item = find(cast state.members);
			if(item != null)
			{
				if(distance(item) == 0) send('accept');
				else
				{
					target = item;
					tries = 0;
				}
				return;
			}
			var name = Type.getClassName(Type.getClass(state));
			if(name == 'substates.GameOverSubstate' || name == 'states.FlashingState' || name == 'substates.OutdatedSubState' || name == 'substates.ResetScoreSubState')
				send('accept');
		}
	}

	@:access(states.MainMenuState)
	static function mainMenu(menu:MainMenuState)
	{
		if(menu.selectedSomethin) return;
		if(over(menu.leftItem) || over(menu.rightItem))
		{
			var column:MainMenuColumn = over(menu.leftItem) ? LEFT : RIGHT;
			if(MainMenuState.curColumn == column) send('accept');
			else
			{
				MainMenuState.curColumn = column;
				menu.changeItem();
			}
			return;
		}
		for(index => item in menu.menuItems.members)
		{
			if(!over(item)) continue;
			if(MainMenuState.curColumn == CENTER && MainMenuState.curSelected == index) send('accept');
			else
			{
				MainMenuState.curColumn = CENTER;
				MainMenuState.curSelected = index;
				menu.changeItem();
			}
			return;
		}
	}

	@:access(states.StoryMenuState)
	static function storyMenu(menu:StoryMenuState)
	{
		if(menu.selectedWeek || menu.movedBack) return;
		if(over(menu.leftArrow, 20)) menu.changeDifficulty(-1);
		else if(over(menu.rightArrow, 20)) menu.changeDifficulty(1);
		else for(index => item in menu.grpWeekText.members)
		{
			if(!over(item, 10)) continue;
			if(index == StoryMenuState.curWeek) send('accept');
			else menu.changeWeek(index - StoryMenuState.curWeek);
			return;
		}
	}
}
#end
