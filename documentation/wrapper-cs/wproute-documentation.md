# WpRouteWrapper (C#)

A small C# wrapper around the GDScript `WpRoute` node. Since the addon is written in GDScript, C# cannot reference its types directly. The wrapper exposes the properties, methods and signals of `WpRoute` with real C# types, so you get autocompletion and compile-time checks.

> Requires the Godot **.NET** build. The addon itself does not need to be modified.

## Installation

1. Create `WpRouteWrapper.cs` in your C# project (any folder, for example `res://scripts/`).
2. Make sure the namespace (`WayPoint`) is imported where you use it: `using WayPoint;`.
3. Build the C# solution.

## Quick start

```csharp
using Godot;
using WayPoint;

public partial class Player : CharacterBody2D
{
    private WpRouteWrapper _route = null!;

    public override void _Ready()
    {
        _route = new WpRouteWrapper(GetNode("../WpRoute"));

        _route.PointReached += (who, point) =>
        {
            if (who == this)
                GD.Print($"Reached {point.Name}");
        };

        _route.LapDone += (who, route) =>
        {
            if (who == this)
                GD.Print("Lap finished!");
        };
    }

    public override void _ExitTree() => _route.Dispose();
}
```

## Constructor

### `WpRouteWrapper(Node node)`

Wraps an existing `WpRoute` node and connects to its signals.

| Parameter | Type | Description |
|-----------|------|-------------|
| `node` | `Node` | A node using the `WpRoute` GDScript. |

## Properties

| Property | Type | Access | GDScript property |
|----------|------|--------|-------------------|
| `Node` | `Node` | get | The wrapped `WpRoute` node. |
| `Enabled` | `bool` | get / set | `enabled` |
| `Loop` | `bool` | get / set | `loop` |
| `OrderIsImportant` | `bool` | get / set | `order_is_important` |
| `WpArray` | `Godot.Collections.Array<Node>` | get | `wp_array` (the `Wp` nodes of the route, in order) |

## Methods

| Method | Description |
|--------|-------------|
| `ResetPlayerProgress(Node who)` | Resets the checkpoint progression of a single node. |
| `ResetReached()` | Resets the progression of every node in `valid_node`. |
| `Dispose()` | Disconnects the wrapper from the route signals. |

## Events

| Event | Signature | Raised when |
|-------|-----------|-------------|
| `PointReached` | `Action<Node who, Node point>` | A valid node reaches a waypoint of the route. |
| `LapDone` | `Action<Node who, Node route>` | A valid node completes a lap. |
| `LapCanceled` | `Action<Node who, Node at>` | A lap is canceled (wrong order, when `reset_lap_if_wrong_order_reached` is enabled). `at` is the waypoint that caused it. |

Each valid node has its own progression, so always check `who` to filter events for a given player.

## Cleaning up with `Dispose()`

The wrapper connects its own methods to the signals of the GDScript node. Call `Dispose()` when the wrapper is no longer needed (for example in `_ExitTree()`, or with a `using` block) to:

- avoid callbacks reaching objects that were already freed,
- allow the wrapper to be garbage collected.

`Dispose()` is safe to call even if the route node has already been freed.

You can skip it if the wrapper lives exactly as long as the route (same scene, never replaced).

## Notes and limitations

- **Signal signatures**: the `Callable` signatures must match the GDScript signals exactly. If you rename or add arguments to a signal in `wp_route.gd`, update the wrapper.
- **Property names**: `Get` and `Set` use the GDScript names in snake_case. A typo does not throw an error, it returns `null`.
- **Read-only array**: `WpArray` returns the array stored in the route. Modifying it from C# does not trigger the GDScript setter, so the progression is not reset automatically. Call `ResetReached()` afterwards.
- **Instantiating from code**: you can create a route without a scene:

```csharp
var script = GD.Load<GDScript>("res://addons/way_point/nodes/wp_route.gd");
var routeNode = script.New().As<Node>();
AddChild(routeNode);
var route = new WpRouteWrapper(routeNode);
```