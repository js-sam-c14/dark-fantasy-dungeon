extends RefCounted
class_name Art

static func apply(sprite: Sprite2D, path: String, height: float, fallback: Color, linear: bool = true) -> void:
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex = load(path)
	else:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(fallback)
		tex = ImageTexture.create_from_image(img)
	sprite.texture = tex
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if linear else CanvasItem.TEXTURE_FILTER_NEAREST
	var th := maxf(float(tex.get_height()), 1.0)
	sprite.scale = Vector2.ONE * (height / th)
