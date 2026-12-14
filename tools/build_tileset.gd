extends SceneTree
## Builds one TileSet per environment from assets/environments/<env>/environment.json
## (written by tools/env_pack.py): assets/environments/<env>/<env>_tileset.tres.
##
## Collision (physics layer 0 = world, collision layer 1):
##   opaque tiles   -> full square
##   platform tiles -> one-way strip PLATFORM_THICKNESS px tall at the top of the tile
##   decor tiles    -> none (back walls, pillars, ladders: drawn on a background layer)
##
## Tile coordinates in the atlas follow the order of the manifest. Output is
## deterministic and keeps the resource UID between runs.
##
## Usage: $G --headless --path . --script res://tools/build_tileset.gd

const ENV_ROOT: String = "res://assets/environments"
const PLATFORM_THICKNESS: float = 24.0


func _init() -> void:
	var ok: bool = true
	for env: String in DirAccess.get_directories_at(ENV_ROOT):
		var json_path: String = ENV_ROOT.path_join(env).path_join("environment.json")
		if FileAccess.file_exists(json_path):
			ok = _build(env, json_path) and ok
	quit(0 if ok else 1)


func _build(env: String, json_path: String) -> bool:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	for asset_name: String in meta["assets"]:
		var asset: Dictionary = meta["assets"][asset_name]
		if str(asset["type"]) != "tiles":
			continue
		var size: int = int(asset["tile_size"])
		var texture: Texture2D = load(ENV_ROOT.path_join(env).path_join(str(asset["file"])))
		if texture == null:
			push_error("cannot load %s (run --import first)" % asset["file"])
			return false
		var tileset := TileSet.new()
		tileset.tile_size = Vector2i(size, size)
		tileset.add_physics_layer()
		tileset.set_physics_layer_collision_layer(0, 1)
		tileset.set_physics_layer_collision_mask(0, 0)

		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(size, size)
		source.use_texture_padding = true
		source.resource_name = asset_name
		tileset.add_source(source, 0)

		var half: float = size / 2.0
		var names: PackedStringArray = []
		for tile: Dictionary in asset["tiles"]:
			var coords := Vector2i(int(tile["cell"][0]), int(tile["cell"][1]))
			source.create_tile(coords)
			var data: TileData = source.get_tile_data(coords, 0)
			names.append("%s=%d,%d" % [tile["name"], coords.x, coords.y])
			if str(tile["kind"]) == "decor":
				continue
			data.add_collision_polygon(0)
			var points: PackedVector2Array
			if str(tile["kind"]) == "platform":
				points = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half),
					Vector2(half, -half + PLATFORM_THICKNESS), Vector2(-half, -half + PLATFORM_THICKNESS)])
				data.set_collision_polygon_one_way(0, 0, true)
			else:
				points = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half),
					Vector2(half, half), Vector2(-half, half)])
			data.set_collision_polygon_points(0, 0, points)
		tileset.set_meta(&"tile_names", names)

		var out_path: String = ENV_ROOT.path_join(env).path_join(env + "_tileset.tres")
		var old_uid: int = ResourceLoader.get_resource_uid(out_path) if FileAccess.file_exists(out_path) else ResourceUID.INVALID_ID
		var err: Error = ResourceSaver.save(tileset, out_path)
		if err != OK:
			push_error("save failed %s: %s" % [out_path, error_string(err)])
			return false
		if old_uid != ResourceUID.INVALID_ID:
			ResourceSaver.set_uid(out_path, old_uid)
		print("%s: %d tiles -> %s" % [env, names.size(), out_path])
	return true
