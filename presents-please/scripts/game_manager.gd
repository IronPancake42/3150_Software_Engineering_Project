class_name GameManager
extends Node

@onready var day_manager: DayManager = $DayManager
@onready var screen_manager: ScreenManager = $ScreenManager

var mistakes := 0

func _ready() -> void:
	show_main_menu()
	# Listen to day manager last day signal
	day_manager.last_day_ended.connect(end_game)
	
	var hand_texture = load("res://assets/textures_psx/hand2.png")
	Input.set_custom_mouse_cursor(hand_texture, Input.CURSOR_POINTING_HAND)

# Helper function
func show_main_menu() -> void:
	# Change scene to main menu
	screen_manager.show_main_menu()
	# Listen to screen button signals
	var screen = screen_manager.current_screen
	screen.play_request.connect(start_game)
	screen.quit_request.connect(quit_game)

func start_game() -> void:
	show_game()
	day_manager.reset()
	day_manager.start_day()
	mistakes = 0

# Helper function
func show_game() -> void:
	# Change scene to game screen
	screen_manager.show_game()
	var screen = screen_manager.current_screen
	# Give game screen access to the day manager
	screen.setup(day_manager)
	# Listen to screen button signals
	screen.decision_request.connect(decide)

func decide(defect: bool) -> void:
	if day_manager.current_pair.is_defective() != defect:
		#print("MISTAKE!")
		mistakes += 1
		if mistakes == 3:
			end_game(false)
			return
	day_manager.next_present()

func end_game(win: bool) -> void:
	show_game_over(win)

# Helper function
func show_game_over(win: bool) -> void:
	# Change scene to stats
	screen_manager.show_game_over()
	var screen = screen_manager.current_screen
	# Pass stats to the stats screen
	screen.setup(win, day_manager.current_day, mistakes)
	# Listen to screen button signals
	screen.restart_request.connect(start_game)
	screen.quit_request.connect(quit_game)

func quit_game() -> void:
	get_tree().quit()
