extends Control
## The one scene: it owns the settings, the save, the run being played, the
## screens (title, sanctuary and battle, swapped by the toolkit's ScreenSwitcher) and the
## Hatchery Signals client. Screens ask main to act; main does it.
##
## Start (or F1) opens and closes the settings over any screen; Esc or B in
## play opens the toolkit's pause menu (resume, settings, save and quit to the
## title), never the title itself. Closing the window saves first.
const Chapters = preload("res://scripts/rules/chapters.gd")
const ScreenSwitcher = preload("res://addons/hatchery/ui/screen_switcher.gd")
const SettingsHost = preload("res://addons/hatchery/ui/settings_host.gd")
const PauseMenu = preload("res://addons/hatchery/ui/pause_menu.gd")
const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")
const SignalsConfig = preload("res://addons/hatchery/telemetry/signals_config.gd")
const Text = preload("res://scripts/core/text.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Run = preload("res://scripts/rules/run.gd")
const Flasks = preload("res://scripts/rules/flasks.gd")
const Spar = preload("res://scripts/rules/battle/spar.gd")
const GameSettings = preload("res://scripts/presentation/game_settings.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const TitleScreen = preload("res://scripts/presentation/ui/title_screen.gd")
const TitleArt = preload("res://scripts/presentation/ui/title_art.gd")
const SectScreen = preload("res://scripts/presentation/sect/sect_screen.gd")
const BattleScreen = preload("res://scripts/presentation/battle/battle_screen.gd")
const Sound = preload("res://scripts/presentation/audio/sound.gd")

## Register the game on the Hatchery Signals portal's Games page and save
## its config here (see the toolkit's telemetry/signals_config.gd); until
## then nothing is reported.
const ANALYTICS_CONFIG: String = "res://data/analytics.json"

var settings: GameSettings
var settings_host: SettingsHost
var screens: ScreenSwitcher
var pause: PauseMenu
var analytics: SignalsClient
## The game being played, or null on the title.
var run: RefCounted = null
var sound: Sound
## True under a check or a capture tour: the mouse is left alone.
var scripted: bool = false
## The loading screen while play is being built, or null.
var loading: CanvasLayer = null
## Problems in the game's data; play stays shut while there are any.
var data_errors: Array[String] = []


func _ready() -> void:
	Style.apply(self)
	# It fills the window behind everything: left to stop the mouse, no click or
	# look would ever reach the sanctuary or a battle.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sound = Sound.new()
	add_child(sound)
	settings = GameSettings.new(get_tree())
	settings.start()
	scripted = GameSettings.is_scripted(get_tree())
	# Checks and capture tours never read or write the player's save.
	if scripted:
		SaveGame.enabled = false
	# Main keeps hearing Back and the settings key while play is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings_host = SettingsHost.new(self)
	screens = ScreenSwitcher.new(self)
	pause = PauseMenu.new()
	pause.ui = Style.ui
	pause.text = settings.text
	pause.on_settings = open_settings
	pause.on_leave = _leave_from_pause
	add_child(pause)
	data_errors = validate_data()
	_start_analytics()
	show_title()


## Every problem in the game's data files. Add each catalog's validator here.
static func validate_data() -> Array[String]:
	var errors: Array[String] = []
	errors.append_array(Text.problems())
	errors.append_array(Catalog.problems())
	return errors


func show_title() -> void:
	run = null
	sound.set_mood("calm")
	screens.show(TitleScreen.new(self, data_errors))


## Runs `work` (continue_game or new_game) behind the loading screen. Building
## the sanctuary holds the game still, for seconds on a phone, so the screen is
## drawn first, and it stays until the first frames of play are drawn too:
## those compile the shaders.
func load_behind_cover(work: Callable) -> void:
	if loading != null:
		return
	loading = CanvasLayer.new()
	loading.layer = 100
	var art := TitleArt.new()
	art.page = TitleArt.Page.LOADING
	loading.add_child(art)
	add_child(loading)
	await _frames(2)
	work.call()
	await _frames(2)
	loading.queue_free()
	loading = null


func _frames(count: int) -> void:
	for index in count:
		await get_tree().process_frame


func continue_game() -> void:
	var loaded: RefCounted = SaveGame.load_run()
	if loaded == null:
		push_warning(SaveGame.last_error())
		show_title()
		return
	_play(loaded)


func new_game() -> void:
	if SaveGame.exists() and not SaveGame.start_over():
		push_error(SaveGame.last_error())
		return
	_play(Run.new_game(randi()))
	save()


func _play(next: RefCounted) -> void:
	run = next
	show_sect()
	if analytics != null:
		analytics.milestone_once("first_game_started")


## The sanctuary. `gains` is what the last battle brought home, if it was one.
func show_sect(gains: Dictionary = {}) -> void:
	_show_play(SectScreen.new(self, gains))


## An expedition. The sect is saved before it leaves, so a battle left half
## way is a battle not yet fought.
func start_battle(land: String, leader: String, vows: Array = [], companies: int = 1) -> void:
	# The flask is spent before the save, so that no second start has it again.
	var flask: String = Flasks.take(run, land, leader, vows)
	save()
	var setup: Dictionary = run.battle_setup(land, leader, vows, companies)
	setup["flask"] = flask
	_show_play(BattleScreen.new(self, setup))


func battle_over(result: Dictionary) -> void:
	var gains: Dictionary = run.finish_battle(result)
	gains.merge(result)
	save()
	if analytics != null and Chapters.behind(run) > 0:
		analytics.game_completed()
	show_sect(gains)


## A bout for practice. The run is only looked at: nothing is saved, spent or
## won by it. `rank` is what the soldiers who watch have learned, when it is a
## lesson, which was paid for and saved before.
func start_spar(leader: String, foe: String, rank: int = 0) -> void:
	var screen := BattleScreen.new(self, Spar.setup(run, leader, foe, randi()))
	screen.lesson = rank
	_show_play(screen)


## Back to the yard, however it went.
func spar_over() -> void:
	show_sect()


## Out on an expedition, which was saved as it set out and does not count until
## it is over.
func _is_away() -> bool:
	return screens.current is BattleScreen and not screens.current.is_spar()


func _show_play(screen: Control) -> void:
	screen.process_mode = Node.PROCESS_MODE_PAUSABLE
	screens.show(screen, pause.open)
	# The menu sits above the new screen.
	move_child(pause, -1)


## Saves, then shows the title. A failed save stays on the play screen.
func leave_to_title() -> void:
	if save():
		show_title()


## Leaves play from the pause menu: "" when it left, else why it could not.
func _leave_from_pause() -> String:
	if _is_away():
		show_title()
		return ""
	if not save():
		return Text.format("play_save_failed", {"reason": save_error()})
	show_title()
	return ""


## True when the run was written (or there is none); see `save_error`.
func save() -> bool:
	return run == null or SaveGame.save_run(run)


func save_error() -> String:
	return SaveGame.last_error()


func open_settings() -> void:
	if settings_host.is_open():
		settings_host.close()
	else:
		# A fight waits while the page is open.
		if run != null:
			pause.open()
			# Settings gives focus back to what had it, so the menu takes it now.
			pause.resume_button.grab_focus()
		settings_host.open(settings.make_page.bind(Style.ui))


## Hints name the keys or the pad, whichever was touched last.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		Text.on_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		Text.on_pad = false
	# Nothing behind the loading screen hears a press meant for the title.
	if loading != null:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_settings"):
		get_viewport().set_input_as_handled()
		open_settings()
		return
	if not settings_host.is_open():
		screens.handle_back(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and screens != null and not _is_away():
		save()


## Anonymous play stats for the whole launch. Active time counts while a run
## is on screen with nothing over it; the settings toggle follows the opt-out.
func _start_analytics() -> void:
	if not FileAccess.file_exists(ANALYTICS_CONFIG):
		return
	analytics = SignalsClient.new()
	add_child(analytics)
	analytics.is_playing = func() -> bool:
		return run != null and not settings_host.is_open() and not pause.is_open()
	# A tools/ script driving the game (a custom SceneTree) never reports.
	var allowed: bool = SignalsConfig.allowed() and not GameSettings.is_scripted(get_tree())
	analytics.start(ANALYTICS_CONFIG, allowed, settings.sharing(), false)
	settings.changed.connect(func(key: String) -> void:
		if key == SignalsClient.SETTING_KEY or key.is_empty():
			analytics.set_enabled(settings.sharing()))


## The settings store and its file point at each other; let both go.
func _exit_tree() -> void:
	if settings != null:
		settings.release()
