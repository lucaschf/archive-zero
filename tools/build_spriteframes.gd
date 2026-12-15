extends SceneTree
## Builds one SpriteFrames resource per character from the packed sheets.
##
## Reads every assets/sprites/characters/<char>/*/<sheet>.anims.json written by
## tools/pack_all.py and writes assets/sprites/characters/<char>/<char>_frames.tres.
##
## Run (after `godot --headless --path . --import` so the sheet PNGs are imported):
##   godot --headless --path . --script res://tools/build_spriteframes.gd            # every character
##   godot --headless --path . --script res://tools/build_spriteframes.gd -- kaia    # one character
##
## Pivot. The AnimatedSprite2D using these frames must have centered = false. Each
## animation stores, in the resource metadata "anim_info", the offset that puts the
## feet pivot of its first frame on the node origin, plus the cell width (needed to
## mirror the offset when flip_h is on). Animations with "pivot": "hands" also get a
## per-frame shift (AtlasTexture.margin) so the hands stay at the same height
## across frames instead of the feet. "pivot": "source" keeps each frame at the height
## it has in the Gemini image (relative to the animation's first frame), for climbs
## where the ledge stays fixed but no body part does.
##
## Output is deterministic: sub-resource ids are derived from sheet + frame index and
## the resource UID is kept between runs.

const CHAR_ROOT: String = "res://assets/sprites/characters"
## Sheets that are not body animations (dialogue portraits) are left out.
const EXCLUDED_SUFFIXES: PackedStringArray = ["_portraits"]
const HAND_ALPHA: int = 128


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var chars: PackedStringArray = args if not args.is_empty() else _list_dirs(CHAR_ROOT)
	var failed: int = 0
	for character: String in chars:
		if not _build(character):
			failed += 1
	quit(1 if failed else 0)


func _build(character: String) -> bool:
	var char_dir: String = CHAR_ROOT.path_join(character)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var info: Dictionary = {}
	var redo: PackedStringArray = []

	for sheet_dir: String in _list_dirs(char_dir):
		var skip: bool = false
		for suffix: String in EXCLUDED_SUFFIXES:
			if sheet_dir.ends_with(suffix):
				skip = true
		if skip:
			continue
		var json_path: String = char_dir.path_join(sheet_dir).path_join(sheet_dir + ".anims.json")
		if not FileAccess.file_exists(json_path):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		var sheet_path: String = char_dir.path_join(sheet_dir).path_join(str(data["sheet"]))
		var texture: Texture2D = load(sheet_path)
		if texture == null:
			push_error("cannot load %s (run --import first)" % sheet_path)
			return false
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(sheet_path))
		var cell := Vector2(float(data["frame_size"][0]), float(data["frame_size"][1]))
		var pivot := Vector2(float(data["pivot"]["x"]), float(data["pivot"]["y"]))
		if str(data.get("status", "ok")) != "ok":
			redo.append(sheet_dir)

		for anim: Dictionary in data["animations"]:
			var anim_name := StringName(anim["name"])
			var indexes: Array = anim["frames"]
			var pivot_mode: String = str(anim.get("pivot", "feet"))
			var hands: bool = pivot_mode == "hands"
			var shifts: Array[float] = []
			shifts.resize(indexes.size())
			shifts.fill(0.0)
			if hands:
				var top0: int = _top_row(image, int(indexes[0]), cell)
				for i: int in indexes.size():
					shifts[i] = float(top0 - _top_row(image, int(indexes[i]), cell))
			elif pivot_mode == "source" and data.has("src_bottom"):
				# Keep each frame at the height Gemini drew it, relative to the first frame:
				# for climbs, where the ledge is fixed but no body part stays still.
				var bottoms: Array = data["src_bottom"]
				var b0: float = float(bottoms[int(indexes[0])])
				for i: int in indexes.size():
					shifts[i] = roundf(float(bottoms[int(indexes[i])]) - b0)
			# Optional manual per-frame correction (px, negative = up) when Gemini drew a frame
			# at the wrong height; see art/manifest.json.
			var adjust: Array = anim.get("y_adjust", [])
			for i: int in mini(adjust.size(), indexes.size()):
				shifts[i] += float(adjust[i])
			var min_shift: float = shifts.min()
			var span: float = float(shifts.max()) - min_shift
			# Optional per-frame horizontal correction (px, negative = left) to keep the torso
			# from wobbling sideways in cycles where each figure was cropped by its own mask.
			var shifts_x: Array[float] = []
			shifts_x.resize(indexes.size())
			shifts_x.fill(0.0)
			var adjust_x: Array = anim.get("x_adjust", [])
			for i: int in mini(adjust_x.size(), indexes.size()):
				shifts_x[i] = float(adjust_x[i])
			var min_x: float = shifts_x.min()
			var span_x: float = float(shifts_x.max()) - min_x

			# Optional per-frame duration (relative, 1.0 = one tick at "fps"): keeps both steps of a
			# run cycle equally long when Gemini gave one leg more frames than the other.
			var durations: Array = anim.get("durations", [])
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, float(anim.get("fps", 10)))
			frames.set_animation_loop(anim_name, bool(anim.get("loop", false)))
			for i: int in indexes.size():
				var idx: int = int(indexes[i])
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2(Vector2(idx * cell.x, 0.0), cell)
				if span > 0.0 or span_x > 0.0:
					atlas.margin = Rect2(shifts_x[i] - min_x, shifts[i] - min_shift, span_x, span)
				atlas.resource_scene_unique_id = "%s_%s_%02d" % [anim_name, sheet_dir.trim_prefix(character + "_"), i]
				frames.add_frame(anim_name, atlas, float(durations[i]) if i < durations.size() else 1.0)
			info[anim_name] = {
				"offset": Vector2(-pivot.x + min_x, -pivot.y + min_shift),
				"width": cell.x + span_x,
				# A feet-pinned cycle with manual corrections moves the feet on purpose.
				"pivot": "feet+adjust" if pivot_mode == "feet" and (adjust.size() > 0 or adjust_x.size() > 0) else pivot_mode,
			}

	frames.set_meta(&"anim_info", info)
	frames.set_meta(&"redo_sheets", redo)
	var out_path: String = char_dir.path_join(character + "_frames.tres")
	var old_uid: int = ResourceLoader.get_resource_uid(out_path) if FileAccess.file_exists(out_path) else ResourceUID.INVALID_ID
	var err: Error = ResourceSaver.save(frames, out_path)
	if err != OK:
		push_error("save failed %s: %s" % [out_path, error_string(err)])
		return false
	if old_uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(out_path, old_uid)
	print("%s: %d animations -> %s%s" % [character, frames.get_animation_names().size(), out_path,
		("  redo: " + ", ".join(redo)) if not redo.is_empty() else ""])
	return true


## First row (cell-local y) that has a solid pixel: the raised hands on ladder/ledge frames.
func _top_row(image: Image, index: int, cell: Vector2) -> int:
	var x0: int = int(index * cell.x)
	for y: int in int(cell.y):
		for x: int in range(x0, x0 + int(cell.x)):
			if image.get_pixel(x, y).a8 >= HAND_ALPHA:
				return y
	return 0


func _list_dirs(path: String) -> PackedStringArray:
	var dirs: PackedStringArray = DirAccess.get_directories_at(path)
	dirs.sort()
	return dirs
