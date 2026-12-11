<p align="center">
  <img src="addons/way_point/icon/wp.svg" width="128" alt="Waypoint icon">
</p>

# Way Point

A waypoint and route management addon for **Godot 4**.

Create routes, manage checkpoints, validate their order and automatically detect completed laps.

## Features

- **Waypoints:** Create and manage individual checkpoints.
- **Routes:** Group multiple waypoints into configurable routes.
- **Multiple valid nodes:** Allow multiple objects to use the same route.
- **Ordered checkpoints:** Require checkpoints to be reached in a specific order.
- **Unordered checkpoints:** Allow checkpoints to be reached in any order.
- **Loopable routes:** Use the first checkpoint as both the starting point and finish line.
- **Lap management:** Automatically detect completed laps.
- **Wrong order detection:** Optionally cancel a lap when an invalid sequence is detected.
- **Signals:** React to checkpoint detection, lap completion and cancellation.

## Installation

1. Copy the `addons/way_point` folder into your Godot project's `addons` directory.
2. Open your project in Godot.
3. Navigate to **Project → Project Settings → Plugins**.
4. Enable **Way Point**.

## Components

### <img src="addons/way_point/icon/wp.svg" width="24" align="center"> Wp

A waypoint represents an individual checkpoint in a route.

### <img src="addons/way_point/icon/wp_route.svg" width="24" align="center"> WpRoute

A route manages a collection of waypoints and handles checkpoint progression and lap detection.

| Property | Description |
|---|---|
| `enabled` | Enables or disables the route. |
| `wp_array` | List of waypoints belonging to the route. |
| `valid_node` | Nodes allowed to trigger the route. |
| `loop` | Allows the first waypoint to act as the finish line. |
| `order_is_important` | Requires waypoints to be reached in the configured order. |
| `reset_lap_if_wrong_order_reached` | Cancels the lap when an invalid sequence is detected. |

## Route modes

### Ordered checkpoints

When `order_is_important` is enabled, checkpoints must be reached in the order defined by `wp_array`.

Example:

`A → B → C → D`

If `reset_lap_if_wrong_order_reached` is enabled, reaching an invalid checkpoint sequence cancels the current lap.

Returning to an already reached starting checkpoint resets the progression and allows a new attempt to start immediately.

### Unordered checkpoints

When `order_is_important` is disabled, checkpoints can be reached in any order.

Example:

`A → B → A → C → D`

Reaching the same checkpoint multiple times does not cancel the lap.

The lap is completed once every checkpoint has been reached.

### Loopable routes

When `loop` is enabled, the first waypoint acts as both the starting point and finish line.

Example:

`A → B → C → D → A`

The lap is completed when the object returns to A after reaching all other checkpoints.

The starting waypoint is automatically considered reached for the next lap.

## Signals

| Signal | Parameters | Description |
|---|---|---|
| `_somebody_valid_reach_point` | `who, route, point` | Emitted when a valid node reaches a checkpoint. |
| `_lap_canceled` | `who, route, at` | Emitted when a lap is canceled. |
| `_lap_done` | `who, route` | Emitted when a lap is completed. |

These signals are also forwarded through `WayPointSignalSingleton`.

## Requirements

- Godot 4.x
- Way Point addon enabled.

## License

MIT