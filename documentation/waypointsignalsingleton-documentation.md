# WayPointSignalSingleton

**Inherits:** `Node`\
**Role:** Autoload Singleton (Global Signal Bus)

## Description

`WayPointSignalSingleton` acts as a centralized event bus for the WayPoint addon. It decouples `Wp` nodes, `WpRoute` nodes, and user game scripts (such as UI, lap counters, or sound managers) so they can communicate without needing direct node references.

> **Important:** This script must be registered as an **Autoload** in Godot's **Project Settings → Globals → Autoload** under the exact name `WayPointSignalSingleton`.

---

## Signals

### Wp Signals

* **`_something_reach_point(who: Node, point: Wp)`**\
  Emitted by any enabled `Wp` node when a physics body (`body_entered`) or area (`area_entered`) enters one of its assigned `Area2D` or `Area3D` zones. `WpRoute` listens to this signal to evaluate progression.

### WpRoute Signals

* **`_somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)`**\
  Emitted by a `WpRoute` when a node listed in its `valid_node` array reaches a waypoint belonging to its `wp_array`.

* **`_lap_done(who: Node, route: WpRoute)`**\
  Emitted by a `WpRoute` when a node finishes all required checkpoints (and returns to the start if `loop` is enabled).

* **`_lap_canceled(who: Node, route: WpRoute, at: Wp)`**\
  Emitted by a `WpRoute` when a node triggers a checkpoint out of order while both `order_is_important` and `reset_lap_if_wrong_order_reached` are set to `true`.