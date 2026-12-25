extends RefCounted
## What part of the screen a canvas item can show, in its own coordinates,
## so scenery out of sight can skip drawing it. Each frame the scope's
## frame is set before the stage presents, so a piece can decide in
## present() whether to redraw at all and in _draw() what to draw. The
## photograph after a result reframes a frozen stage without presenting
## it, so the city redraws its culled pieces for each new crop
## (viaduct_city.invalidate_view()).


## The screen's rectangle in an item's own coordinates, grown by a margin
## in those coordinates.
static func shown(item: CanvasItem, margin := 0.) -> Rect2:
	var to_screen := item.get_global_transform_with_canvas()
	return (to_screen.affine_inverse() * item.get_viewport_rect()).grow(margin)
