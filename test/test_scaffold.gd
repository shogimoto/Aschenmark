extends GutTest
## Smoke test for the project scaffold. Proves that GUT runs and that the
## basic project configuration is intact.


func test_project_name_is_aschenmark() -> void:
	var project_name: String = ProjectSettings.get_setting("application/config/name")
	assert_eq(project_name, "Aschenmark")


func test_main_scene_is_configured_and_loads() -> void:
	var main_scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_true(ResourceLoader.exists(main_scene_path), "Main scene should exist at %s" % main_scene_path)

	var packed_scene: PackedScene = load(main_scene_path)
	assert_not_null(packed_scene, "Main scene should load")

	var instance: Node = packed_scene.instantiate()
	assert_not_null(instance, "Main scene should instantiate")
	instance.free()
