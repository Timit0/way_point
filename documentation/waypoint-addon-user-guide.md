# WayPoint Addon — User Guide

This guide explains how to set up and use the **WayPoint** addon (`Wp`, `WpRoute`, and `WayPointSignalSingleton`) in Godot 4 for both 2D and 3D projects.

---

## 1. Installation & Setup

1. Ensure the addon files are placed inside your project (e.g., `res://addons/way_point/`).

    ### If you have a probleme with the `WayPointSignalSingleton`
    1. Open **Project → Project Settings → Globals → Autoload**.
    2. Add the singleton script with the exact name **`WayPointSignalSingleton`**.

---

## 2. Creating Waypoints (`Wp`)

1. Add one or more `Area2D` (for 2D) or `Area3D` (for 3D) nodes to your scene, each with a `CollisionShape2D` / `CollisionShape3D`.
2. Add a **`Wp`** node to your scene.
3. In the Inspector, add the `Area2D` or `Area3D` node(s) to the **`wp_area`** array.
   * *Tip:* Assigning multiple areas to a single `Wp` is useful for wide tracks or split paths—reaching **any** of the assigned areas marks the waypoint as reached.
4. Select the `Wp` node in the scene tree to see its preview circle in the editor.

---

## 3. Creating a Route (`WpRoute`)

1. Add a **`WpRoute`** node to your scene.
2. In the Inspector under **Node to link**:
   * **`wp_array`**: Assign your `Wp` nodes in the **exact order** you want them to be traversed.
   * **`valid_node`**: Assign the nodes allowed to trigger this route (e.g., Player, AI cars). Each node's progression is tracked independently.
3. Configure **Lap options**:
   * **`loop`**: Enable (`true`) for closed racing circuits where the player must return to `wp_array[0]` after reaching all other checkpoints to finish the lap. Disable (`false`) for point-to-point tracks.
   * **`order_is_important`**: Enable (`true`) to require players to hit checkpoints sequentially.
   * **`reset_lap_if_wrong_order_reached`**: Enable (`true`) if skipping a checkpoint or re-entering an already reached checkpoint should cancel and reset the player's current lap.
4. Select the `WpRoute` node in the editor to preview all its waypoints with their order numbers.

---

## 4. Listening to Signals

You can listen to events either **globally** (recommended for UI/Game Managers) using `WayPointSignalSingleton`, or **locally** on specific `Wp` / `WpRoute` nodes.

### Example: Global Listener (GDScript)

```gdscript
extends Node

func _ready() -> void:
    WayPointSignalSingleton._somebody_valid_reach_point.connect(_on_checkpoint_reached)
    WayPointSignalSingleton._lap_done.connect(_on_lap_done)
    WayPointSignalSingleton._lap_canceled.connect(_on_lap_canceled)

func _on_checkpoint_reached(who: Node, route: WpRoute, point: Wp) -> void:
    print("%s reached checkpoint %s on route %s" % [who.name, point.name, route.name])

func _on_lap_done(who: Node, route: WpRoute) -> void:
    print("%s completed a lap on %s!" % [who.name, route.name])

func _on_lap_canceled(who: Node, route: WpRoute, at: Wp) -> void:
    print("%s went the wrong way at %s! Lap reset." % [who.name, at.name])
```
---

## 5. How Loop & Order Modes Work

| `order_is_important` | `loop` | Completion Condition |
| :--- | :--- | :--- |
| `true` | `false` | Reach every `Wp` from index `0` to the last index in order. Completes immediately on the last `Wp`. |
| `true` | `true` | Reach every `Wp` in order, then return to `wp_array[0]`. Upon completion, `wp_array[0]` is automatically marked reached for the next lap. |
| `false` | `false` | Reach every `Wp` in any order. Completes immediately when the final unreached `Wp` is touched. |
| `false` | `true` | Reach every `Wp` in any order, then finish at `wp_array[0]`. |