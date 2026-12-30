package api.mods;

import psychlua.ModchartSprite;

class ModSprite extends ModchartSprite
{
	public function loadSprite(path:String):ModSprite
	{
		if(Paths.fileExists('images/$path.xml', TEXT)) frames = Paths.getSparrowAtlas(path);
		else if(Paths.fileExists('images/$path.txt', TEXT)) frames = Paths.getPackerAtlas(path);
		else loadGraphic(Paths.image(path));
		return this;
	}

	public function addAnim(name:String, prefix:String, ?fps:Float = 24, ?loop:Bool = false, ?forced:Bool = false, ?indices:Array<Int>, ?x:Float = 0, ?y:Float = 0)
	{
		if(indices != null && indices.length > 0) animation.addByIndices(name, prefix, indices, '', fps, loop);
		else animation.addByPrefix(name, prefix, fps, loop);
		addOffset(name, x, y);
	}

	public function hasAnim(name:String):Bool
		return animation.getByName(name) != null;

	public function getAnimName():String
		return animation.curAnim == null ? null : animation.curAnim.name;

	public function stopAnim()
		animation.stop();
}
