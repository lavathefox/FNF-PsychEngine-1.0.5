package mobile;

#if mobile
import openfl.Lib;
import openfl.display.Sprite;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.GradientType;
import openfl.events.TouchEvent;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.PlayState;

class Hitbox extends Sprite
{
	public static var preview:Bool = false;
	static final lanes:Array<String> = ['note_left', 'note_down', 'note_up', 'note_right'];
	static final sides:Array<String> = ['left', 'down', 'up', 'right'];

	var zones:Array<{id:String, area:Rectangle, view:Sprite}> = [];
	var touches:Map<Int, Array<String>> = [];
	var images:Array<BitmapData> = [];
	var layout:String = '';
	var active:Bool = false;

	public static function init()
	{
		var hitbox = new Hitbox();
		Lib.current.stage.addChild(hitbox);
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_BEGIN, (e:TouchEvent) -> hitbox.touch(e.touchPointID, e.stageX, e.stageY));
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_MOVE, (e:TouchEvent) -> if(hitbox.touches.exists(e.touchPointID)) hitbox.touch(e.touchPointID, e.stageX, e.stageY));
		Lib.current.stage.addEventListener(TouchEvent.TOUCH_END, (e:TouchEvent) -> hitbox.end(e.touchPointID));
		FlxG.signals.preUpdate.add(hitbox.step);
	}

	static function folders():Array<String>
	{
		var list:Array<String> = [];
		#if MODS_ALLOWED
		var mods = [Mods.currentModDirectory];
		for(mod in Mods.parseList().enabled) if(!mods.contains(mod)) mods.push(mod);
		for(mod in mods) if(mod != null && mod.length > 0) list.push(Paths.mods('$mod/images/hitbox/'));
		list.push(Paths.mods('images/hitbox/'));
		#end
		return list;
	}

	public static function imageNames():Array<String>
	{
		var list:Array<String> = ['Default'];
		#if MODS_ALLOWED
		var root = Paths.mods('images/hitbox/');
		if(!FileSystem.exists(root)) FileSystem.createDirectory(root);
		for(folder in folders())
		{
			if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			for(file in FileSystem.readDirectory(folder))
			{
				if(!file.toLowerCase().endsWith('.png')) continue;
				var name = file.substr(0, file.length - 4);
				for(side in sides) if(name.endsWith('_$side')) name = name.substr(0, name.length - side.length - 1);
				if(!list.contains(name)) list.push(name);
			}
		}
		#end
		return list;
	}

	static function load(file:String):BitmapData
	{
		for(folder in folders())
			if(FileSystem.exists(folder + file + '.png'))
				return api.android.SafeBitmap.load(folder + file + '.png');
		return null;
	}

	function new()
	{
		super();
	}

	function step()
	{
		var data = ClientPrefs.data;
		var playing = TouchControls.playing();
		active = playing && data.hitboxEnabled;
		var show = data.hitboxEnabled && (playing || preview) && !TouchControls.hidden();
		var pause = playing && data.hitboxPause && !TouchControls.hidden();
		var key = ([show, active, pause, stage.stageWidth, stage.stageHeight, data.hitboxStyle, data.hitboxImage, data.hitboxColor,
			data.hitboxPosition, data.hitboxSize, data.hitboxAlpha, data.hitboxPressAlpha, Mods.currentModDirectory,
			data.noteLayout, data.vsliceTouch, backend.NoteLayout.vslice(), PlayState.instance != null ? PlayState.instance.playerStrums.length : 0]:Array<Dynamic>).join('|');
		if(!active && !pause) releaseAll();
		if(key != layout)
		{
			layout = key;
			build(show, pause);
		}
		if(show && arrows()) arrowZones();
	}

	static function arrows():Bool
		return backend.NoteLayout.vslice() && ClientPrefs.data.vsliceTouch == 'Arrows';

	function arrowZones()
	{
		var play = PlayState.instance;
		if(play == null || FlxG.state != play || play.playerStrums.length < 4) return;
		var strums = play.playerStrums.members;
		var gap = strums[1].x - strums[0].x;
		var scaleX = FlxG.scaleMode.scale.x;
		var scaleY = FlxG.scaleMode.scale.y;
		for(i => id in lanes)
		{
			var strum = strums[i];
			var left = FlxG.game.x + (strum.x + strum.width / 2 - gap / 2) * scaleX;
			var top = FlxG.game.y + (strum.y - strum.height * 0.75) * scaleY;
			var area = new Rectangle(left, top, gap * scaleX, stage.stageHeight - top);
			var found = false;
			for(entry in zones)
				if(entry.id == id)
				{
					entry.area.copyFrom(area);
					found = true;
				}
			if(!found) zone(id, area, 0);
		}
	}

	function clear()
	{
		zones = [];
		removeChildren();
		for(image in images) image.dispose();
		images = [];
	}

	function zone(id:String, area:Rectangle, idle:Float):Sprite
	{
		var view = new Sprite();
		view.x = area.x;
		view.y = area.y;
		view.alpha = idle;
		addChild(view);
		zones.push({id: id, area: area, view: view});
		return view;
	}

	function build(show:Bool, pause:Bool)
	{
		clear();
		var data = ClientPrefs.data;
		var w:Float = stage.stageWidth;
		var h:Float = stage.stageHeight;
		if(show && arrows()) arrowZones();
		else if(show)
		{
			var height = h * data.hitboxSize;
			var top = data.hitboxPosition == 'Top';
			var width = w / 4;
			var full = data.hitboxImage == 'Default' ? null : load(data.hitboxImage);
			if(full != null) images.push(full);
			for(i => id in lanes)
			{
				var view = zone(id, new Rectangle(i * width, top ? 0 : h - height, width, height), data.hitboxAlpha);
				var image = data.hitboxImage == 'Default' ? null : load(data.hitboxImage + '_' + sides[i]);
				if(image == null && full != null)
				{
					var slice = Std.int(full.width / 4);
					image = new BitmapData(slice, full.height, true, 0);
					image.copyPixels(full, new Rectangle(i * slice, 0, slice, full.height), new Point());
				}
				if(image != null)
				{
					images.push(image);
					var bitmap = new Bitmap(image);
					bitmap.smoothing = data.antialiasing;
					bitmap.width = width;
					bitmap.height = height;
					view.addChild(bitmap);
				}
				else draw(view, i, width, height, top);
			}
		}
		if(pause)
		{
			var size = h * 0.11;
			var view = zone('pause', new Rectangle(w - size * 1.3, size * 0.2, size, size), 0.5);
			var image = pauseImage();
			if(image != null)
			{
				images.push(image);
				var bitmap = new Bitmap(image);
				bitmap.smoothing = data.antialiasing;
				bitmap.width = size;
				bitmap.height = size;
				view.addChild(bitmap);
			}
			else
			{
				view.graphics.beginFill(0x000000, 0.7);
				view.graphics.drawCircle(size / 2, size / 2, size / 2);
				view.graphics.endFill();
				view.graphics.beginFill(0xFFFFFF);
				view.graphics.drawRoundRect(size * 0.31, size * 0.27, size * 0.14, size * 0.46, size * 0.08);
				view.graphics.drawRoundRect(size * 0.55, size * 0.27, size * 0.14, size * 0.46, size * 0.08);
				view.graphics.endFill();
			}
		}
		for(ids in touches) for(id in ids) highlight(id, true);
	}

	static function pauseImage():BitmapData
	{
		#if MODS_ALLOWED
		var mods = [Mods.currentModDirectory];
		for(mod in Mods.parseList().enabled) if(!mods.contains(mod)) mods.push(mod);
		for(mod in mods)
			if(mod != null && mod.length > 0 && FileSystem.exists(Paths.mods('$mod/images/mobile/pause.png')))
				return api.android.SafeBitmap.load(Paths.mods('$mod/images/mobile/pause.png'));
		if(FileSystem.exists(Paths.mods('images/mobile/pause.png')))
			return api.android.SafeBitmap.load(Paths.mods('images/mobile/pause.png'));
		#end
		return null;
	}

	function draw(view:Sprite, lane:Int, width:Float, height:Float, top:Bool)
	{
		var data = ClientPrefs.data;
		if(data.hitboxStyle == 'Invisible') return;
		var color:Int = 0xFFFFFF;
		if(data.hitboxColor == 'Arrow Colors') color = data.arrowRGB[lane][0] & 0xFFFFFF;
		var g = view.graphics;
		switch(data.hitboxStyle)
		{
			case 'Solid':
				g.beginFill(color);
			case 'Outline':
				g.lineStyle(6, color);
			default:
				var matrix = new Matrix();
				matrix.createGradientBox(width, height, Math.PI / 2);
				g.beginGradientFill(GradientType.LINEAR, [color, color], top ? [1, 0] : [0, 1], [0, 255], matrix);
		}
		g.drawRect(3, 3, width - 6, height - 6);
		g.endFill();
	}

	function touch(point:Int, x:Float, y:Float)
	{
		var found:String = null;
		for(zone in zones)
			if((active || zone.id == 'pause') && zone.area.contains(x, y)) found = zone.id;
		if(found == null) return;
		var ids = touches.get(point);
		if(ids == null) touches.set(point, ids = []);
		else if(ids.contains(found) || found == 'pause' || ids.contains('pause')) return;
		for(id in ids.copy())
		{
			if(sustaining(id)) continue;
			ids.remove(id);
			up(id);
		}
		ids.push(found);
		down(found);
	}

	function sustaining(id:String):Bool
	{
		var play = PlayState.instance;
		var index = lanes.indexOf(id);
		if(play == null || index < 0) return false;
		for(note in play.notes.members)
			if(note != null && note.exists && note.mustPress && note.isSustainNote && note.noteData == index
				&& note.parent != null && note.parent.wasGoodHit && !note.wasGoodHit && !note.tooLate)
				return true;
		return false;
	}

	function down(id:String)
	{
		if(!TouchControls.press(id)) return;
		highlight(id, true);
		#if android
		if(id != 'pause' && ClientPrefs.data.hitboxVibration > 0) AndroidAPI.vibrate(ClientPrefs.data.hitboxVibration);
		#end
		lane(id, true);
	}

	function up(id:String)
	{
		if(!TouchControls.release(id)) return;
		highlight(id, false);
		lane(id, false);
	}

	function releaseAll()
	{
		for(point in [for(point in touches.keys()) point]) end(point);
	}

	function end(point:Int)
	{
		var ids = touches.get(point);
		if(ids == null) return;
		touches.remove(point);
		for(id in ids) up(id);
	}

	function highlight(id:String, down:Bool)
	{
		for(zone in zones)
			if(zone.id == id && (id == 'pause' || !arrows())) zone.view.alpha = id == 'pause' ? (down ? 1 : 0.5) : (down ? ClientPrefs.data.hitboxPressAlpha : ClientPrefs.data.hitboxAlpha);
	}

	@:access(states.PlayState)
	function lane(id:String, down:Bool)
	{
		var index = lanes.indexOf(id);
		if(index < 0 || PlayState.instance == null || FlxG.state != PlayState.instance) return;
		if(down) PlayState.instance.keyPressed(index);
		else PlayState.instance.keyReleased(index);
	}
}
#end
