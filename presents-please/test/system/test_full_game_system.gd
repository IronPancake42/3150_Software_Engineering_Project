extends GutTest

const MAIN_SCENE = preload("res://scenes/main.tscn")


# Helper: launches the full game from main.tscn (starting on MainMenuScene)
func _boot_game() -> GameManager:
	var game_manager = MAIN_SCENE.instantiate()
	add_child_autofree(game_manager)
	return game_manager


# Helper: simulates the player clicking Burn or Proceed based on whether
# we want this simulated player to make a correct or wrong choice
func _click_decision(game_manager: GameManager, should_be_correct: bool) -> void:
	var is_defective = game_manager.day_manager.current_pair.is_defective()
	var click_burn = is_defective if should_be_correct else not is_defective
	var game_screen = game_manager.screen_manager.current_screen

	if click_burn:
		game_screen.get_node("UI/BurnButton").pressed.emit()
	else:
		game_screen.get_node("UI/ProceedButton").pressed.emit()


func test_full_playthrough_win_all_seven_days():
	var game_manager = _boot_game()
	assert_eq(game_manager.screen_manager.current_screen.name, "MainMenuScene")

	# Click PLAY on the Main Menu
	game_manager.screen_manager.current_screen.get_node("PlayButton").pressed.emit()
	await get_tree().process_frame

	var game_screen = game_manager.screen_manager.current_screen
	assert_eq(game_screen.name, "GameScene")

	# Play through all 7 days x 5 presents (35 decisions) without shortcuts
	for day in range(1, 8):
		assert_eq(game_screen.day_counter_label.text, "DAY: %d" % day)
		for present_num in range(5):
			assert_ne(game_screen.letter_content_label.text, "", "Letter text should be shown")
			_click_decision(game_manager, true)

	# Finishing Day 7 should land on the Victory screen
	var end_screen = game_manager.screen_manager.current_screen
	assert_eq(end_screen.name, "GameOverScene")
	assert_eq(end_screen.main_label.text, "You Win!")
	assert_eq(end_screen.days_label.text, "DAYS COMPLETED: 7")
	assert_eq(end_screen.mistakes_label.text, "MISTAKES MADE: 0")


func test_full_playthrough_win_with_two_mistakes_allowed():
	var game_manager = _boot_game()
	game_manager.screen_manager.current_screen.get_node("PlayButton").pressed.emit()
	await get_tree().process_frame

	# Make 2 mistakes (below the 3-strike loss threshold), then sort the remaining 33 correctly
	for i in range(2):
		_click_decision(game_manager, false)

	assert_eq(game_manager.screen_manager.current_screen.name, "GameScene", "2 mistakes should not end the game")

	for i in range(33):
		_click_decision(game_manager, true)

	var end_screen = game_manager.screen_manager.current_screen
	assert_eq(end_screen.name, "GameOverScene")
	assert_eq(end_screen.main_label.text, "You Win!")
	assert_eq(end_screen.days_label.text, "DAYS COMPLETED: 7")
	assert_eq(end_screen.mistakes_label.text, "MISTAKES MADE: 2")


func test_full_playthrough_lose_after_three_mistakes():
	var game_manager = _boot_game()
	game_manager.screen_manager.current_screen.get_node("PlayButton").pressed.emit()
	await get_tree().process_frame

	# Make 3 wrong decisions via the UI buttons
	for i in range(3):
		_click_decision(game_manager, false)

	var end_screen = game_manager.screen_manager.current_screen
	assert_eq(end_screen.name, "GameOverScene")
	assert_eq(end_screen.main_label.text, "Game Over")
	assert_eq(end_screen.days_label.text, "DAYS COMPLETED: 1")
	assert_eq(end_screen.mistakes_label.text, "MISTAKES MADE: 3")


func test_full_loss_and_restart_starts_clean_second_run():
	var game_manager = _boot_game()
	game_manager.screen_manager.current_screen.get_node("PlayButton").pressed.emit()
	await get_tree().process_frame

	# Lose the first run
	for i in range(3):
		_click_decision(game_manager, false)
	assert_eq(game_manager.screen_manager.current_screen.main_label.text, "Game Over")

	# Let Godot flush queue_free() on the old GameScene before restarting
	await get_tree().process_frame

	# Click RESTART on GameOverScene
	game_manager.screen_manager.current_screen.get_node("RestartButton").pressed.emit()
	await get_tree().process_frame

	var second_game_screen = game_manager.screen_manager.current_screen
	assert_eq(second_game_screen.name, "GameScene")
	assert_eq(second_game_screen.day_counter_label.text, "DAY: 1")
	assert_eq(game_manager.mistakes, 0)

	# Confirm gameplay inputs still work normally in the second session
	_click_decision(game_manager, true)
	assert_eq(game_manager.mistakes, 0)
	assert_eq(game_manager.day_manager.current_present, 2)


func test_nfr_launch_and_input_response_times():
	# NFR 1: Main menu must load within 30 seconds (30,000 ms)
	var load_start = Time.get_ticks_msec()
	var game_manager = _boot_game()
	var load_elapsed = Time.get_ticks_msec() - load_start

	assert_eq(game_manager.screen_manager.current_screen.name, "MainMenuScene")
	assert_lt(load_elapsed, 30000, "Main menu should load within 30 seconds")

	# NFR 2: Player inputs must respond within 100 ms
	var play_start = Time.get_ticks_msec()
	game_manager.screen_manager.current_screen.get_node("PlayButton").pressed.emit()
	var play_elapsed = Time.get_ticks_msec() - play_start

	assert_lt(play_elapsed, 100, "Play button input should respond within 100 ms")

	var decision_start = Time.get_ticks_msec()
	_click_decision(game_manager, true)
	var decision_elapsed = Time.get_ticks_msec() - decision_start

	assert_lt(decision_elapsed, 100, "Decision button input should respond within 100 ms")
