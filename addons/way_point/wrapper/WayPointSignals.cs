using System;
using Godot;

namespace WayPoint;

/// <summary>C# access to the WayPointSignalSingleton autoload signals.</summary>
public static class WayPointSignals
{
    private const string AutoloadName = "WayPointSignalSingleton";

    private static Node? _singleton;

    // who, point
    public static event Action<Node, Node>? SomethingReachPoint;
    // who, route, point
    public static event Action<Node, Node, Node>? PointReached;
    // who, route
    public static event Action<Node, Node>? LapDone;
    // who, route, at
    public static event Action<Node, Node, Node>? LapCanceled;

    /// <summary>Connects to the autoload. Safe to call several times.</summary>
    public static void Initialize()
    {
        if (_singleton != null && GodotObject.IsInstanceValid(_singleton))
            return;

        var tree = Engine.GetMainLoop() as SceneTree;
        _singleton = tree?.Root.GetNodeOrNull(AutoloadName);
        if (_singleton == null)
        {
            GD.PushError($"WayPointSignals: autoload '{AutoloadName}' not found.");
            return;
        }

        _singleton.Connect("_something_reach_point", Callable.From<Node, Node>((who, point) => SomethingReachPoint?.Invoke(who, point)));
        _singleton.Connect("_somebody_valid_reach_point", Callable.From<Node, Node, Node>((who, route, point) => PointReached?.Invoke(who, route, point)));
        _singleton.Connect("_lap_done", Callable.From<Node, Node>((who, route) => LapDone?.Invoke(who, route)));
        _singleton.Connect("_lap_canceled", Callable.From<Node, Node, Node>((who, route, at) => LapCanceled?.Invoke(who, route, at)));
    }
}