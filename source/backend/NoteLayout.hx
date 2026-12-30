package backend;

import objects.Note;
import objects.StrumNote;
import states.PlayState;

class NoteLayout
{
	#if mobile
	static var owner:PlayState;
	static var locked:Bool = false;
	#end

	public static function vslice():Bool
	{
		var wanted = ClientPrefs.data.noteLayout == 'V-Slice';
		#if mobile
		var play = PlayState.instance;
		if(play != null && FlxG.state == play)
		{
			if(owner != play)
			{
				owner = play;
				locked = wanted && !mobile.TouchControls.hidden();
			}
			return locked;
		}
		return wanted && !mobile.TouchControls.hidden();
		#else
		return wanted;
		#end
	}

	public static inline function down():Bool
		return vslice() || ClientPrefs.data.downScroll;

	public static inline function middle():Bool
		return !vslice() && ClientPrefs.data.middleScroll;

	static function spacing():Float
		return Note.swagWidth * ClientPrefs.data.vsliceScale * ClientPrefs.data.vsliceSpacing;

	public static function strum(arrow:StrumNote, lane:Int, player:Int)
	{
		if(!vslice()) return;
		var factor = player == 1 ? ClientPrefs.data.vsliceScale : ClientPrefs.data.vsliceOpponentScale;
		arrow.layoutScale = factor;
		arrow.scale.x *= factor;
		arrow.scale.y *= factor;
		arrow.updateHitbox();
		arrow.playAnim('static', true);
		arrow.downScroll = player == 1;
		if(player == 1)
		{
			var gap = Math.min(spacing(), FlxG.width / 4);
			arrow.x = (FlxG.width - gap * 4) / 2 + gap * lane + (gap - Note.swagWidth * factor) / 2;
			arrow.y = FlxG.height - Note.swagWidth * factor - 30;
		}
		else
		{
			arrow.x = 30 + Note.swagWidth * factor * lane;
			arrow.y = 30;
		}
	}

	public static function notes(list:Array<Note>)
	{
		if(!vslice()) return;
		for(note in list)
			if(!note.isSustainNote) resize(note);
		for(note in list)
		{
			if(!note.isSustainNote) continue;
			resize(note);
			if(note.mustPress) continue;
			note.flipY = false;
			if(!PlayState.isPixelStage && note.parent != null) note.correctionOffset = note.parent.height / 2;
		}
	}

	static function resize(note:Note)
	{
		var factor = note.mustPress ? ClientPrefs.data.vsliceScale : ClientPrefs.data.vsliceOpponentScale;
		note.layoutScale = factor;
		note.scale.x *= factor;
		if(!note.isSustainNote || (note.animation.curAnim != null && note.animation.curAnim.name.endsWith('end'))) note.scale.y *= factor;
		note.updateHitbox();
		note.offsetX *= factor;
		note.correctionOffset *= factor;
	}
}
