extends Node
class_name LagosInteriorVisibilityController

@export var player_path: NodePath
@export var imported_city_root_path: NodePath
@export_range(0.5, 8.0, 0.1) var enter_distance: float = 2.3
@export_range(8.0, 80.0, 0.5) var exit_distance: float = 30.0

var _player: Node3D
var _buildings: Array[Dictionary] = []
var _active_root: Node3D
var _active_host: Node3D


func _ready() -> void:
    _player = get_node_or_null(player_path) as Node3D
    var city_root := get_node_or_null(imported_city_root_path)
    if _player == null:
        push_error("LagosInteriorVisibilityController: assign player_path to the player Node3D.")
        set_process(false)
        return
    if city_root == null:
        push_error("LagosInteriorVisibilityController: assign imported_city_root_path to the imported Lagos GLB root.")
        set_process(false)
        return

    for node in city_root.find_children("INT_ROOT_*", "Node3D", true, false):
        var interior_root := node as Node3D
        var host_name: String = interior_root.name.trim_prefix("INT_ROOT_")
        var entry := interior_root.get_node_or_null("INT_ENTRY_" + host_name) as Node3D
        var host := city_root.find_child(host_name, true, false) as Node3D
        if entry == null:
            push_warning("Interior root has no entry marker: " + interior_root.name)
            continue
        interior_root.visible = false
        _buildings.append({
            "root": interior_root,
            "entry": entry,
            "host": host
        })


func _process(_delta: float) -> void:
    if _player == null:
        return

    if _active_root != null:
        # Godot is Y-up: ignore vertical separation so tower residents are not
        # ejected from an interior merely because they are on an upper floor.
        var horizontal_delta := Vector2(
            _player.global_position.x - _active_root.global_position.x,
            _player.global_position.z - _active_root.global_position.z
        )
        if horizontal_delta.length() > exit_distance:
            _deactivate_current()
        return

    for building in _buildings:
        var entry: Node3D = building["entry"] as Node3D
        if _player.global_position.distance_to(entry.global_position) <= enter_distance:
            _activate(building)
            return


func _activate(building: Dictionary) -> void:
    _active_root = building["root"] as Node3D
    _active_host = building["host"] as Node3D
    _active_root.visible = true
    if _active_host != null:
        _active_host.visible = false


func _deactivate_current() -> void:
    if _active_root != null:
        _active_root.visible = false
    if _active_host != null:
        _active_host.visible = true
    _active_root = null
    _active_host = null
