extends "res://addons/hatchery/testing/check_runner.gd"
## Headless scenario checks for the data and rules code (kept out of the export).
## Run: godot --headless --path . --script res://tools/sim_checks.gd [-- --only=<text>]
## Check methods stay untyped: a runtime error then returns null and fails.


func modules() -> Array[String]:
	return [
		"res://tools/checks/checks_data.gd",
		"res://tools/checks/checks_save.gd",
		"res://tools/checks/checks_sect.gd",
		"res://tools/checks/checks_training.gd",
		"res://tools/checks/checks_forms.gd",
		"res://tools/checks/checks_chapters.gd",
		"res://tools/checks/checks_market.gd",
		"res://tools/checks/checks_lake.gd",
		"res://tools/checks/checks_vents.gd",
		"res://tools/checks/checks_bells.gd",
		"res://tools/checks/checks_hold.gd",
		"res://tools/checks/checks_fronts.gd",
		"res://tools/checks/checks_gust.gd",
		"res://tools/checks/checks_jobs.gd",
		"res://tools/checks/checks_folk.gd",
		"res://tools/checks/checks_battle.gd",
		"res://tools/checks/checks_footwork.gd",
		"res://tools/checks/checks_openings.gd",
		"res://tools/checks/checks_calls.gd",
		"res://tools/checks/checks_ranks.gd",
		"res://tools/checks/checks_challenge.gd",
		"res://tools/checks/checks_commanders.gd",
		"res://tools/checks/checks_field.gd",
		"res://tools/checks/checks_returns.gd",
		"res://tools/checks/checks_ground.gd",
		"res://tools/checks/checks_ways.gd",
		"res://tools/checks/checks_posts.gd",
		"res://tools/checks/checks_country.gd",
		"res://tools/checks/checks_trial.gd",
		"res://tools/checks/checks_spar.gd",
		"res://tools/checks/checks_mirror.gd",
		"res://tools/checks/checks_registry.gd",
		"res://tools/checks/checks_ten.gd",
		"res://tools/checks/checks_bonds.gd",
		"res://tools/checks/checks_pairs.gd",
		"res://tools/checks/checks_view.gd",
		"res://tools/checks/checks_sound.gd",
		"res://tools/checks/checks_controls.gd",
		"res://tools/checks/checks_numbers.gd",
		"res://tools/checks/checks_standards.gd",
	]
