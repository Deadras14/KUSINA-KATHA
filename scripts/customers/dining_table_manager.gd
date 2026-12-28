class_name DiningTableManager
extends Node3D
## Tracks all CustomerSeat nodes across Karinderya dining tables, occupancy, reservations, and cleaning flags.

signal occupancy_changed(occupied_count: int, total_seats: int)

var seats: Array[CustomerSeat] = []


func _ready() -> void:
	add_to_group(&"dining_table_manager")
	_refresh_seats()


func _refresh_seats() -> void:
	seats.clear()
	for child: Node in get_children():
		if child is CustomerSeat:
			seats.append(child as CustomerSeat)


func find_and_reserve_seat(customer_id: String) -> CustomerSeat:
	for s: CustomerSeat in seats:
		if s.is_available():
			s.reserve_seat(customer_id)
			occupancy_changed.emit(get_occupied_count(), seats.size())
			return s
	return null


func release_customer_seat(customer_id: String, mark_dirty: bool = true) -> void:
	for s: CustomerSeat in seats:
		if s.occupied_by_customer_id == customer_id:
			s.release_seat(mark_dirty)
			occupancy_changed.emit(get_occupied_count(), seats.size())
			return


func clean_all_tables() -> void:
	for s: CustomerSeat in seats:
		s.clean_seat()
	occupancy_changed.emit(get_occupied_count(), seats.size())


func get_occupied_count() -> int:
	var c: int = 0
	for s: CustomerSeat in seats:
		if not s.occupied_by_customer_id.is_empty():
			c += 1
	return c


func get_available_count() -> int:
	var c: int = 0
	for s: CustomerSeat in seats:
		if s.is_available():
			c += 1
	return c
