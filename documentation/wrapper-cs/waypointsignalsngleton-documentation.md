# Signals

Way Point emits signals at two levels:

- **On the node itself**: `Wp` and `WpRoute` emit their own signals, useful when you hold a reference to a specific node.
- **On the autoload** `WayPointSignalSingleton`: every signal is also relayed globally, so you can listen to all waypoints and routes from one place without any node reference.

Both levels carry the same arguments.

## Overview

| Signal | Emitted by | Arguments | Emitted when |
|--------|-----------|-----------|--------------|
| `_something_reach_point` | `Wp` | `who: Node`, `point: Wp` | Any body or area enters one of the waypoint's areas. |
| `_somebody_valid_reach_point` | `WpRoute` | `who: Node`, `route: WpRoute`, `point: Wp` | A node listed in `valid_node` reaches a waypoint of the route. |
| `_lap_done` | `WpRoute` | `who: Node`, `route: WpRoute` | A valid node completes a lap. |
| `_lap_canceled` | `WpRoute` | `who: Node`, `route: WpRoute`, `at: Wp` | A lap is canceled because of a wrong order. |

> The `WayPointSignalSingleton` autoload must declare all four signals, since the addon calls `emit_signal` on it.

## `_something_reach_point`

```gdscript
signal _something_reach_point(who: Node, point: Wp)
```

Emitted by a `Wp` when a body or an area enters one of the areas in `wp_area`.

- Not emitted if the waypoint has `enabled = false`.
- Not emitted in the editor, only at runtime.
- It is independent from routes: it fires for any node, even one that is not in a `valid_node` list.

## `_somebody_valid_reach_point`

```gdscript
signal _somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)
```

Emitted by a `WpRoute` when a node in its `valid_node` list reaches one of the waypoints in its `wp_array`.

- Not emitted if the route has `enabled = false`.
- Emitted **before** the order is checked. It also fires when the waypoint is reached in the wrong order or was already reached.
- When it completes a lap, it is emitted right before `_lap_done`.

## `_lap_done`

```gdscript
signal _lap_done(who: Node, route: WpRoute)
```

Emitted by a `WpRoute` when a valid node completes a lap. After this signal, only the progression of `who` is reset.

A lap is complete when:

| Configuration | Condition |
|---------------|-----------|
| `loop = false` | All waypoints have been reached. |
| `loop = true` | All waypoints have been reached **and** the node returns to the first waypoint. |

With `order_is_important = true`, the waypoints must also have been reached in the order of `wp_array`.

## `_lap_canceled`

```gdscript
signal _lap_canceled(who: Node, route: WpRoute, at: Wp)
```

Emitted by a `WpRoute` when the lap of a valid node is canceled. `at` is the waypoint that caused the cancellation. The progression of `who` is reset.

Only emitted when both options are enabled:

- `order_is_important = true`
- `reset_lap_if_wrong_order_reached = true`

It fires when a node:

- reaches a waypoint out of order,
- reaches a waypoint it has already reached,
- returns to the first waypoint before the lap is complete.

## Usage in C#

`WayPointSignals` exposes the autoload signals as C# events. Call `WayPointSignals.Initialize()` once before subscribing.

| C# event | Signature |
|----------|-----------|
| `SomethingReachPoint` | `Action<Node who, Node point>` |
| `PointReached` | `Action<Node who, Node route, Node point>` |
| `LapDone` | `Action<Node who, Node route>` |
| `LapCanceled` | `Action<Node who, Node route, Node at>` |

```csharp
public partial class Player : CharacterBody2D
{
    public override void _Ready()
    {
        WayPointSignals.Initialize();
        WayPointSignals.LapDone += OnLapDone;
        WayPointSignals.LapCanceled += OnLapCanceled;
    }

    public override void _ExitTree()
    {
        WayPointSignals.LapDone -= OnLapDone;
        WayPointSignals.LapCanceled -= OnLapCanceled;
    }

    private void OnLapDone(Node who, Node route)
    {
        if (who == this)
            GD.Print($"Lap finished on {route.Name}!");
    }

    private void OnLapCanceled(Node who, Node route, Node at)
    {
        if (who == this)
            GD.Print($"Lap canceled at {at.Name}");
    }
}
```

> C# events are static: always unsubscribe (for example in `_ExitTree`), otherwise the subscriber is never garbage collected.

## Good to know

- **Always filter on `who`**: each valid node has its own independent progression, and signals are emitted for every one of them.
- **Valid nodes only**: route signals only fire for nodes listed in the route's `valid_node`. Use `_something_reach_point` to detect any other node.
- **Signal order on a completed lap**: `_somebody_valid_reach_point`, then `_lap_done`.
- **Signal names start with an underscore**: this keeps them out of the way in the editor's signal dock. They are still public and meant to be connected from code.