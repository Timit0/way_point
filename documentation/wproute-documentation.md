# WpRoute

**Class:** `WpRoute`\
**Inherits:** `Node`\
**Tool Script:** Yes (`@tool`)
## Description

`WpRoute` manages a sequence of waypoints (`Wp`) that form a route, track, or checkpoint path. It tracks the progression of multiple independent nodes (such as players or AI agents) simultaneously, handles ordered and unordered checkpoint validation, and supports both open paths and closed loops (laps).

In the Godot editor, selecting a `WpRoute` node automatically displays preview circles and optional order numbers over all assigned `Wp` nodes.

---

## Exported Properties

| Property | Type | Default | Category | Description |
| :--- | :--- | :--- | :--- | :--- |
| `enabled` | `bool` | `true` | *(Root)* | Enables or disables checkpoint detection and progression tracking for this route. |
| `wp_array` | `Array[Wp]` | `[]` | Node to link | List of `Wp` nodes forming the route. Place them in the exact order of traversal. |
| `valid_node` | `Array[Node]` | `[]` | Node to link | List of nodes allowed to trigger and receive updates from this route. Each node has its own independent progression. |
| `loop` | `bool` | `false` | Lap options | If `true`, the path forms a closed loop connecting the last waypoint back to the first. Changing this resets all progress. |
| `order_is_important` | `bool` | `true` | Lap options | If `true`, waypoints must be reached in the exact order defined in `wp_array`. |
| `reset_lap_if_wrong_order_reached` | `bool` | `false` | Lap options | If `true`, reaching a checkpoint out of order (or already reached) cancels and resets the node's lap progress. *(Hidden in the editor if `order_is_important` is `false`.)* |
| `show_number_in_cirle` | `bool` | `true` | Debug options | Displays the waypoint's index number inside its editor preview circle when this route is selected. |
| `label_font_size` | `int` | `50` | Debug options | Font size for the index number displayed in the editor preview circle. *(Range: `1` to `1000`+, hidden if `show_number_in_cirle` is `false`.)* |

---

## Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `reached_point` | `Dictionary[Node, Dictionary]` | Stores per-node checkpoint progression in the format `{ node: { wp1: true, wp2: false, ... } }`. |

---

## Signals

All signals are emitted both locally on the `WpRoute` instance and globally via `WayPointSignalSingleton`.

* **`_somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)`**\
  Emitted when a node listed in `valid_node` reaches a waypoint listed in `wp_array` while `enabled` is `true`.

* **`_lap_canceled(who: Node, route: WpRoute, at: Wp)`**\
  Emitted when a node's lap is reset due to reaching a checkpoint out of order (when `order_is_important` and `reset_lap_if_wrong_order_reached` are `true`).

* **`_lap_done(who: Node, route: WpRoute)`**\
  Emitted when a node successfully completes the route or lap.

---

## Public Methods

* **`reset_player_progress(who: Node) -> void`**\
  Resets the checkpoint progression dictionary for a specific node so all waypoints in `wp_array` are marked as `false`.

* **`reset_reached() -> void`**\
  Clears `reached_point` and initializes fresh progression dictionaries for every node in `valid_node`.

* **`add_valid_node(node: Node) -> void`**\
  Dynamically adds a node to `valid_node` if it is not `null` and not already present.

* **`add_wp(wp: Wp) -> void`**\
  Dynamically appends a `Wp` to `wp_array` without resetting existing progression, adding it as `false` for all currently tracked nodes.

---

## Configuration Warnings

In the Godot editor, `WpRoute` will display warnings if:

* `wp_array` is empty.
* `valid_node` is empty.
* Any entry in `wp_array` is `null`.