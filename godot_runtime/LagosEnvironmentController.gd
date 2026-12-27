extends Node3D
class_name LagosEnvironmentController

@export_range(60.0, 3600.0, 1.0) var full_day_seconds: float = 1200.0
@export_range(0.0, 24.0, 0.1) var initial_hour: float = 8.0
@export var auto_cycle: bool = true
@export var enable_ssao: bool = true
@export var enable_ssr_on_forward_plus: bool = true
@export var enable_volumetric_fog_on_forward_plus: bool = true
@export var enable_glow: bool = true

var _world: WorldEnvironment
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _hour: float = 8.0
var _render_method: String = "mobile"
var _apply_clock: float = 0.0


func _ready() -> void:
    _hour = fposmod(initial_hour, 24.0)
    _world = get_node_or_null("WorldEnvironment") as WorldEnvironment
    _sun = get_node_or_null("SunKey") as DirectionalLight3D
    _moon = get_node_or_null("MoonFill") as DirectionalLight3D

    if _world == null:
        _world = WorldEnvironment.new()
        _world.name = "WorldEnvironment"
        add_child(_world)
    if _sun == null:
        _sun = DirectionalLight3D.new()
        _sun.name = "SunKey"
        add_child(_sun)
    if _moon == null:
        _moon = DirectionalLight3D.new()
        _moon.name = "MoonFill"
        add_child(_moon)

    _environment = _world.environment
    if _environment == null:
        _environment = Environment.new()
        _world.environment = _environment

    _create_sky()
    _configure_environment()
    _configure_renderer_features()
    _apply_time_of_day(_hour)


func _process(delta: float) -> void:
    if not auto_cycle:
        return
    _apply_clock += delta
    if _apply_clock < 0.10:
        return
    var step: float = _apply_clock
    _apply_clock = 0.0
    _hour = fposmod(_hour + (24.0 * step / maxf(full_day_seconds, 1.0)), 24.0)
    _apply_time_of_day(_hour)


func set_time_of_day(hour: float) -> void:
    _hour = fposmod(hour, 24.0)
    _apply_time_of_day(_hour)


func get_time_of_day() -> float:
    return _hour


func _create_sky() -> void:
    var sky := Sky.new()
    _sky_material = ProceduralSkyMaterial.new()
    _sky_material.use_debanding = true
    _sky_material.sun_angle_max = 1.0
    _sky_material.sun_curve = 0.12
    sky.sky_material = _sky_material
    _environment.sky = sky
    _environment.background_mode = Environment.BG_SKY
    _environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    _environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG


func _configure_environment() -> void:
    _environment.tonemap_mode = Environment.TONE_MAPPER_AGX
    _environment.tonemap_exposure = 1.0
    _environment.tonemap_agx_contrast = 1.12
    _environment.tonemap_agx_white = 8.0

    _environment.adjustment_enabled = true
    _environment.adjustment_brightness = 1.0
    _environment.adjustment_contrast = 1.045
    _environment.adjustment_saturation = 1.055

    # Depth fog is the cross-renderer fallback. Forward+ receives volumetric fog too.
    _environment.fog_enabled = true
    _environment.fog_mode = Environment.FOG_MODE_DEPTH
    _environment.fog_depth_begin = 70.0
    _environment.fog_depth_end = 720.0
    _environment.fog_depth_curve = 1.25
    _environment.fog_aerial_perspective = 0.85
    _environment.fog_sun_scatter = 0.16
    _environment.fog_sky_affect = 0.35

    _environment.glow_enabled = enable_glow
    _environment.glow_intensity = 0.32
    _environment.glow_bloom = 0.04
    _environment.glow_hdr_threshold = 1.15


func _configure_renderer_features() -> void:
    _render_method = RenderingServer.get_current_rendering_method()

    var is_forward_plus: bool = _render_method == "forward_plus"
    var is_compatibility: bool = _render_method == "gl_compatibility"

    # Godot 4.8: SSAO runs on Forward+ and Compatibility, but not Mobile.
    _environment.ssao_enabled = enable_ssao and (is_forward_plus or is_compatibility)
    _environment.ssao_radius = 1.35
    _environment.ssao_intensity = 1.35
    _environment.ssao_power = 1.25
    _environment.ssao_detail = 0.35
    _environment.ssao_horizon = 0.065
    _environment.ssao_sharpness = 0.86
    _environment.ssao_light_affect = 0.0

    # Godot 4.8: SSR and volumetric fog are Forward+ only.
    _environment.ssr_enabled = enable_ssr_on_forward_plus and is_forward_plus
    _environment.ssr_max_steps = 48
    _environment.ssr_fade_in = 0.12
    _environment.ssr_fade_out = 2.2
    _environment.ssr_depth_tolerance = 0.18

    _environment.volumetric_fog_enabled = enable_volumetric_fog_on_forward_plus and is_forward_plus
    _environment.volumetric_fog_density = 0.0020
    _environment.volumetric_fog_albedo = Color(0.76, 0.84, 0.94)
    _environment.volumetric_fog_anisotropy = 0.32
    _environment.volumetric_fog_length = 190.0
    _environment.volumetric_fog_detail_spread = 1.35
    _environment.volumetric_fog_ambient_inject = 0.22
    _environment.volumetric_fog_temporal_reprojection_enabled = true
    _environment.volumetric_fog_temporal_reprojection_amount = 0.82


func _apply_time_of_day(hour: float) -> void:
    var daylight: float = maxf(0.0, sin((hour - 6.0) * PI / 12.0))
    var night: float = 1.0 - daylight
    var sunrise: float = 1.0 - clampf(absf(hour - 6.3) / 2.2, 0.0, 1.0)
    var sunset: float = 1.0 - clampf(absf(hour - 17.7) / 2.2, 0.0, 1.0)
    var golden_hour: float = maxf(sunrise, sunset)

    var day_top := Color(0.20, 0.43, 0.68)
    var night_top := Color(0.012, 0.027, 0.075)
    var gold_top := Color(0.40, 0.31, 0.34)
    var day_horizon := Color(0.68, 0.79, 0.88)
    var night_horizon := Color(0.045, 0.075, 0.15)
    var gold_horizon := Color(0.95, 0.43, 0.22)

    _sky_material.sky_top_color = night_top.lerp(day_top, daylight).lerp(gold_top, golden_hour * 0.48)
    _sky_material.sky_horizon_color = night_horizon.lerp(day_horizon, daylight).lerp(gold_horizon, golden_hour * 0.78)
    _sky_material.ground_bottom_color = Color(0.035, 0.045, 0.065).lerp(Color(0.18, 0.20, 0.20), daylight)
    _sky_material.ground_horizon_color = _sky_material.sky_horizon_color.darkened(0.16)
    _sky_material.sky_energy_multiplier = lerpf(0.24, 1.05, daylight)

    var sun_white := Color(1.0, 0.94, 0.82)
    var sun_gold := Color(1.0, 0.58, 0.34)
    _sun.color = sun_white.lerp(sun_gold, golden_hour)
    _sun.rotation_degrees = Vector3(-(-5.0 + daylight * 65.0), 28.0, 0.0)
    _sun.light_energy = lerpf(0.0, 1.55, daylight)
    _sun.shadow_enabled = daylight > 0.045
    _sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY

    _moon.color = Color(0.43, 0.58, 0.82)
    _moon.rotation_degrees = Vector3(-34.0, -152.0, 0.0)
    _moon.light_energy = 0.12 * night
    _moon.shadow_enabled = false
    _moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY

    _environment.ambient_light_color = Color(0.20, 0.27, 0.39).lerp(Color(0.62, 0.69, 0.78), daylight)
    _environment.ambient_light_energy = lerpf(0.28, 0.78, daylight)
    _environment.fog_light_color = Color(0.13, 0.18, 0.29).lerp(Color(0.63, 0.73, 0.82), daylight).lerp(Color(0.95, 0.47, 0.30), golden_hour * 0.32)
    _environment.fog_depth_begin = lerpf(48.0, 80.0, daylight)
    _environment.fog_depth_end = lerpf(440.0, 760.0, daylight)
    _environment.fog_density = lerpf(0.0040, 0.0018, daylight)

    if _environment.volumetric_fog_enabled:
        _environment.volumetric_fog_density = lerpf(0.0030, 0.00155, daylight)
        _environment.volumetric_fog_albedo = Color(0.64, 0.72, 0.86).lerp(Color(0.78, 0.86, 0.95), daylight)
        _environment.volumetric_fog_anisotropy = lerpf(0.22, 0.34, daylight)

    _environment.tonemap_exposure = lerpf(0.92, 1.0, daylight)
    _environment.adjustment_saturation = lerpf(0.92, 1.055, daylight)
    _environment.adjustment_contrast = lerpf(1.02, 1.045, daylight)


func create_room_reflection_probe(parent: Node3D, local_position: Vector3, extents: Vector3, probe_name: String = "RoomReflectionProbe") -> ReflectionProbe:
    var probe := ReflectionProbe.new()
    probe.name = probe_name
    probe.position = local_position
    probe.size = extents
    probe.box_projection = true
    probe.interior = true
    probe.update_mode = ReflectionProbe.UPDATE_ONCE
    probe.enable_shadows = false
    parent.add_child(probe)
    return probe
