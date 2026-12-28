class_name MenuSalesBoard3D
extends Node3D
## Physical 3D Karinderya Menu & Daily Sales Chalkboard inspired by Reference Image 2.
## Updates automatically from real PaymentProcessor sales, UtangSukiManager prices/counts, and OrderManager availability.

@onready var lbl_header: Label3D = get_node_or_null("BoardMesh/HeaderLabel3D") as Label3D
@onready var lbl_body: Label3D = get_node_or_null("BoardMesh/BodyLabel3D") as Label3D


func _ready() -> void:
	add_to_group(&"menu_sales_board_3d")
	if PaymentProcessor != null:
		PaymentProcessor.payment_completed.connect(func(_tx: Dictionary, _r: Dictionary) -> void: refresh_board())
	if UtangSukiManager != null:
		UtangSukiManager.menu_prices_changed.connect(refresh_board)
		UtangSukiManager.utang_ledger_changed.connect(refresh_board)
	if OrderManager != null:
		OrderManager.menu_stock_changed.connect(refresh_board)
	refresh_board()


func refresh_board() -> void:
	var day: int = BusinessFinance.get_business_day() if BusinessFinance != null else 1
	var benta: int = 0
	if PaymentProcessor != null and PaymentProcessor.accounting != null:
		var s: Dictionary = PaymentProcessor.accounting.build_daily_summary(PaymentProcessor.ledger, PaymentProcessor.drawer)
		benta = int(s.get("total_sales_centavos", 0))
	var rname: String = UtangSukiManager.restaurant_custom_name if UtangSukiManager != null else "KUSINA KATHA"

	if lbl_header != null:
		lbl_header.text = "%s\nARAW %d  •  7AM–7PM  •  BENTA: %s" % [rname, day, PesoMoney.format_php(benta, false)]

	if lbl_body != null:
		var avail: Array[String] = OrderManager.get_available_orderable_recipes() if OrderManager != null else []
		var lines: PackedStringArray = PackedStringArray()
		for rid: String in ["chicken_adobo", "sinigang_na_baboy", "pork_menudo", "lumpiang_shanghai", "steamed_white_rice"]:
			var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid)) if CookingManager != null else {}
			var dname: String = String(rec.get("recipe_name", rid)).left(18)
			var price: int = UtangSukiManager.get_menu_price_centavos(rid) if UtangSukiManager != null else 7500
			var sold: int = int(UtangSukiManager.daily_dish_sold_counts.get(rid, 0)) if UtangSukiManager != null else 0
			var tag: String = "AVAIL" if avail.has(rid) else "SOLD OUT"
			lines.append("%-18s %6s  (%d sold • %s)" % [dname, PesoMoney.format_php(price, false), sold, tag])
		lbl_body.text = "\n".join(lines)
