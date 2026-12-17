# Wp

**Class:** `Wp`\
**Inherits:** `Node`\
**Tool Script:** Yes (`@tool`)
## Description

`Wp` represents a single waypoint or checkpoint. It links one or more `Area2D` or `Area3D` nodes to detect when a body or area enters the checkpoint. If multiple areas are assigned to a single `Wp`, entering **any** of them triggers the waypoint as reached.

In the Godot editor, `Wp` automatically renders preview circles (via `WpCircle2D` or `WpCircle3D`) when selected directly or when a `WpRoute` referencing it is selected.

---

## Exported Properties

| Property | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `enabled` | `bool` | `true` | Enables or disables signal emission when something enters the assigned areas. |
| `wp_area` | `Array[Node]` | `[]` | Array of `Area2D` or `Area3D` nodes acting as trigger zones for this waypoint. |

---

## Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `circles` | `Array[Node]` | Holds references to the editor preview nodes (`WpCircle2D`, `WpCircle3D`, and `Label3D` instances). |

---

## Signals

* **`_something_reach_point(who: Node, point: Wp)`**\
  Emitted both locally and via `WayPointSignalSingleton` whenever a body or area enters any node in `wp_area` (while `enabled` is `true`).

---

## Public Methods

* **`add_area(area: Node) -> void`**\
  Dynamically registers an `Area2D` or `Area3D` node to `wp_area`. If the `Wp` node is already ready at runtime, its `body_entered` and `area_entered` signals are connected immediately.

* **`set_route_preview(route: Node, value: bool, place = null, font_size: int = 50) -> void`**\
  *(Editor utility)* Called by `WpRoute` when the route is selected (`true`) or deselected (`false`) in the editor to show or hide preview circles and index numbers.

* **`create_circles(text: String = "", font_size: int = 50) -> void`**\
  *(Editor utility)* Creates a `WpCircle2D` (for `Area2D`) or `WpCircle3D` (for `Area3D`) preview for each assigned area, with an optional label displaying `text`.

* **`remove_circles() -> void`**\
  *(Editor utility)* Frees and clears all active preview circles and labels.

---

## Configuration Warnings

In the Godot editor, `Wp` will display warnings if:

* `wp_area` is empty.
* Any entry in `wp_area` is `null`.
* Any entry in `wp_area` is neither an `Area2D` nor an `Area3D`.