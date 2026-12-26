# SPDX-License-Identifier: Apache-2.0
# Use a fresh wa2-test-* profile and the windowed renderer.
# --fixed-fps 60 --audio-driver Dummy -- --resources <main> --language zh-Hans
extends SceneTree

const COVERS := {
    "campus": "2001", "ski": "2025", "setsuna": "2026", "koharu": "2301",
    "chiaki_dvd": "2402", "chiaki": "2403", "chiaki_letter": "2413", "mari": "2501",
    "strasbourg": "3001", "promise": "3024", "kazusa": "3101", "kazusa_train": "3901",
    "setsuna_te": "3201", "kazusa_river": "5000", "setsuna_gate": "5100", "music_room": "1001",
}
const SLOT := "user://saves/zh-Hans/sav00.sav"
var art: TextureRect
var language: OptionButton

func _initialize() -> void:
    if OS.get_name() != "macOS" or DisplayServer.get_name() == "headless" or \
            not OS.get_user_data_dir().get_file().begins_with("wa2-test-"):
        push_error("Use a windowed, isolated wa2-test-* profile")
        quit(1)
        return
    DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
    DisplayServer.window_set_position(Vector2i(-5000, 90))
    run.call_deferred()

func frames(n: int) -> void:
    for _i in n: await process_frame

func capture() -> Image:
    RenderingServer.force_draw(false)
    return root.get_texture().get_image()

func write_slot(scene: String) -> bool:
    if FileAccess.file_exists(SLOT): return false
    var file := FileAccess.open(SLOT, FileAccess.WRITE)
    if file == null: return false
    for value in [2026, 12, 6, 26, 15, 14, 13, 432]: file.store_32(value)
    file.seek(32 + 256 * 144 * 3) # Skip the thumbnail.
    file.store_buffer(scene.to_ascii_buffer())
    file.seek(0x1b438 - 1)
    file.store_8(0)
    file.close()
    return true

func room_player() -> VideoStreamPlayer:
    var player := art.get_node_or_null("MusicRoomMotion") as VideoStreamPlayer
    if art.material or art.get_child_count() != 1 or not player or not player.stream or \
            player.stream.resource_path != "res://assets/mac/music_room.ogv" or \
            not player.is_visible_in_tree() or player.mouse_filter != Control.MOUSE_FILTER_IGNORE or \
            not player.loop or not player.is_playing():
        return null
    return player

func check_room() -> String:
    var player := room_player()
    if not player: return "Expected the original music room film without a shader"
    var before := capture()
    var position := player.stream_position
    language.item_selected.emit(language.selected)
    await frames(90)
    if room_player() != player or absf(player.stream_position - position - 1.5) > 0.05:
        return "Room player stalled or restarted on refresh"
    var after := capture()
    # Verify visible action in both the curtain and the score, not just video time.
    for area in [Rect2i(496,160,240,248),Rect2i(830,302,128,96)]:
        var delta := before.get_region(area).compute_image_metrics(after.get_region(area),false)
        print("WA2_ROOM ", area, " motion=", delta.mean, " peak=", delta.max)
        if delta.mean < 0.1 or delta.max < 5.0: return "No visible movement in the room"
    var title := Rect2i(0,0,400,720)
    if before.get_region(title).compute_image_metrics(after.get_region(title),false).mean > 0.5:
        return "Unexpected title movement"
    # Cross the real decoder loop at 24 seconds.
    await frames(1350)
    if room_player() != player or absf(player.stream_position - position) > 0.1:
        return "Room film did not loop"
    art.hide()
    await frames(3)
    if art.material or art.get_child_count(): return "Room player still active when hidden"
    art.show()
    await frames(6)
    var resumed := room_player()
    if not resumed or resumed.stream_position <= 0.0: return "Room player failed to return"
    return ""

func check_cover(cover: String) -> String:
    language.item_selected.emit(language.selected)
    await frames(6)
    var room := cover == "music_room"
    var asset := "motion/music_room" if room else cover
    if not art.texture or art.texture.resource_path != "res://assets/mac/%s.png" % asset:
        return "Wrong save-to-cover mapping"
    if not art.is_visible_in_tree() or art.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        return "Cover hidden or blocking clicks"
    if room: return await check_room()
    var mat := art.material as ShaderMaterial
    if art.get_child_count() or not mat or not mat.shader or \
            mat.shader.resource_path != "res://assets/mac/motion/%s.gdshader" % cover:
        return "Missing shader or unexpected animation layer"

    var before := capture()
    var phase: float = mat.get_shader_parameter("phase")
    language.item_selected.emit(language.selected) # A same-route refresh must keep time.
    await frames(24)
    var after := capture()
    # Cover the title numeral and the full button strip, including its right edge.
    var menu := Rect2i(0, 0, 430, 720)
    var motion := before.compute_image_metrics(after, false)
    var left := before.get_region(menu).compute_image_metrics(after.get_region(menu), false)
    print("WA2_COVER ", cover, " motion=", motion.mean, " menu=", left.mean, " max=", left.max)
    if motion.mean <= 0.0: return "Image did not change"
    if mat != art.material or absf(mat.get_shader_parameter("phase") - phase - 24.0 / 60.0 / 24.0) > 0.0001:
        return "Expected one continuous 24-second cycle"
    if left.max > 0.0: return "Animation leaked into the menu"
    mat.set_shader_parameter("phase", 0.0)
    var start := capture()
    mat.set_shader_parameter("phase", 1.0)
    var seam := start.compute_image_metrics(capture(), false)
    print("WA2_SEAM ", cover, " mean=", seam.mean, " max=", seam.max)
    if seam.mean > 0.005 or seam.max > 2.0: return "Visible loop discontinuity"
    # Simulate one full cycle on the native tween without drawing 1440
    # redundant frames. The launcher exposes no test-only controls.
    if cover == "campus":
        await frames(1)
        var start_phase: float = mat.get_shader_parameter("phase")
        RenderingServer.render_loop_enabled = false
        await frames(1440)
        RenderingServer.render_loop_enabled = true
        if absf(mat.get_shader_parameter("phase") - start_phase) > 0.001:
            return "Clock did not loop after 24 seconds"

    var frozen: float = mat.get_shader_parameter("phase")
    art.hide()
    await frames(3)
    if art.material or art.get_child_count() or mat.get_shader_parameter("phase") != frozen:
        return "Hidden cover still animating"
    art.show()
    await frames(6)
    if not art.material or art.material.get_shader_parameter("phase") <= 0.0:
        return "Shader lost after hiding"
    return ""

func run() -> void:
    # Claim a new directory. Never reuse or remove anyone else's saves.
    var profile := DirAccess.open("user://")
    if profile == null or profile.make_dir("saves") != OK:
        push_error("Use a new test profile without a saves directory")
        quit(1)
        return
    if profile.make_dir("saves/zh-Hans") != OK:
        profile.remove("saves")
        quit(1)
        return
    var scene := (load("res://scene/Launcher.tscn") as PackedScene).instantiate()
    root.add_child(scene)
    current_scene = scene
    art = scene.get_node("MusicRoom")
    language = scene.find_child("Language", true, false)
    await frames(8)
    var failure := ""
    if language.selected != 1 or not room_player():
        failure = "Check --resources, --language zh-Hans and initial cover"
    for cover in COVERS:
        if not failure.is_empty(): break
        if not write_slot(COVERS[cover]):
            failure = "Could not create temporary slot"
            break
        failure = await check_cover(cover)
        if DirAccess.remove_absolute(SLOT) != OK: failure = "Cannot remove temporary slot"
        if not failure.is_empty(): failure = cover + " " + failure
    for player in scene.find_children("*", "AudioStreamPlayer", true, false):
        player.stop()
        player.stream = null
    scene.queue_free()
    OS.delay_msec(120)
    await frames(4)
    if profile.remove("saves/zh-Hans") != OK or profile.remove("saves") != OK:
        failure += " Test directory cleanup failed"
    if not failure.is_empty():
        push_error("WA2_COVERS " + failure)
        quit(1)
        return
    print("WA2_MAC_COVERS_OK ", COVERS.size(), " animated covers, loop, menu and visibility")
    quit(0)
