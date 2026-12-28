extends Node
## Registry and navigation router for all 17 KUSINA KATHA mobile UI screens.

enum ScreenId {
	SPLASH_SCREEN = 1,
	MAIN_MENU = 2,
	NEW_GAME = 3,
	CONTINUE_GAME = 4,
	RESTAURANT_HUD = 5,
	COOKING_INTERFACE = 6,
	CUSTOMER_ORDERS = 7,
	CASH_REGISTER = 8,
	INVENTORY = 9,
	SUPPLIER_MARKET = 10,
	BUSINESS_MANAGEMENT = 11,
	UPGRADE_SHOP = 12,
	STAGE_SELECTION = 13,
	STAGE_RESULTS = 14,
	EMPLOYEE_MANAGEMENT = 15,
	SETTINGS = 16,
	DEVELOPER_SUPPORT = 17,
}

const SCREEN_SPECIFICATIONS: Dictionary = {
	ScreenId.SPLASH_SCREEN: {"name": "Splash Screen", "scene": "res://scenes/menus/splash_screen.tscn"},
	ScreenId.MAIN_MENU: {"name": "Main Menu", "scene": "res://scenes/menus/main_menu_shell.tscn"},
	ScreenId.NEW_GAME: {"name": "New Game", "scene": "res://scenes/menus/main_menu_shell.tscn"},
	ScreenId.CONTINUE_GAME: {"name": "Continue", "scene": "res://scenes/menus/main_menu_shell.tscn"},
	ScreenId.RESTAURANT_HUD: {"name": "Restaurant HUD", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.COOKING_INTERFACE: {"name": "Cooking Interface", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.CUSTOMER_ORDERS: {"name": "Customer Orders", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.CASH_REGISTER: {"name": "Cash Register (Kaha)", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.INVENTORY: {"name": "Inventory (Imbentaryo)", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.SUPPLIER_MARKET: {"name": "Supplier Market (Palengke)", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.BUSINESS_MANAGEMENT: {"name": "Business Management", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.UPGRADE_SHOP: {"name": "Upgrade Shop", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.STAGE_SELECTION: {"name": "Stage Selection (1-300)", "scene": "res://scenes/menus/main_menu_shell.tscn"},
	ScreenId.STAGE_RESULTS: {"name": "Stage Results", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.EMPLOYEE_MANAGEMENT: {"name": "Employee Management", "scene": "res://scenes/ui/Restaurant_HUD.tscn"},
	ScreenId.SETTINGS: {"name": "Settings", "scene": "res://scenes/menus/main_menu_shell.tscn"},
	ScreenId.DEVELOPER_SUPPORT: {"name": "Developer Support", "scene": "res://scenes/menus/main_menu_shell.tscn"},
}

var current_screen: ScreenId = ScreenId.RESTAURANT_HUD


func request_screen(screen_id: ScreenId, payload: Dictionary = {}) -> void:
	current_screen = screen_id
	AudioManager.play_ui_tap()
	EventBus.screen_requested.emit(int(screen_id), payload)
