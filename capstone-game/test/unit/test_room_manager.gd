# Authored by Codex (GPT-5) on 2026-02-10.
extends GutTest

func _make_room_scene() -> PackedScene:
	var room = Node3D.new()
	var packed = PackedScene.new()
	var err = packed.pack(room)
	assert_eq(err, OK, "PackedScene.pack should succeed for room stub")
	return packed

func _make_player() -> Node3D:
	var player = Node3D.new()
	player.name = "TestPlayer"
	player.add_to_group("player")
	add_child_autofree(player)
	return player

func test_advance_room_spawns_and_tracks_room():
	_make_player()
	var manager = RoomManager.new()
	manager.start_on_ready = false
	manager.room_scene = _make_room_scene()
	add_child_autofree(manager)
	
	var room = await manager.advance_room()
	assert_ne(room, null, "advance_room should return a room")
	assert_eq(manager.get_room_count(), 1, "Room count should be 1 after first advance")
	assert_eq(manager.get_current_room(), room, "Current room should be the spawned room")
	assert_eq(room.name, "TerrainRoom_0", "First room should use index 0 naming")

func test_cleanup_keeps_only_latest_room():
	_make_player()
	var manager = RoomManager.new()
	manager.start_on_ready = false
	manager.room_scene = _make_room_scene()
	manager.max_rooms_to_keep = 1
	add_child_autofree(manager)
	
	manager.advance_room()
	var second = await manager.advance_room()
	
	assert_eq(manager.get_room_count(), 1, "Old rooms should be cleaned up")
	assert_eq(manager.get_current_room(), second, "Current room should be the most recent")
	assert_eq(second.name, "TerrainRoom_1", "Second room should use index 1 naming")
