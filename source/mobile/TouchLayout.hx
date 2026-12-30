package mobile;

enum TouchLayout
{
	NONE;
	PAD;
	TAP(back:BackCorner);
	SWIPE(back:BackCorner);
}

enum BackCorner
{
	HIDDEN;
	BOTTOM_LEFT;
	BOTTOM_RIGHT;
	TOP_RIGHT;
}
