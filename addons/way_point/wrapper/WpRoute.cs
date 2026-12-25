using System;
using Godot;
using Godot.Collections;

namespace WayPoint;

public class WpRouteWrapper : IDisposable
{
    private readonly Node _node;

    public event Action<Node, Node>? LapDone;     // who, point
    public event Action<Node, Node>? LapCanceled; // who, point
    public event Action<Node, Node>? PointReached; // who, point

    public WpRouteWrapper(Node node)
    {
        _node = node;
        _node.Connect("_lap_done", Callable.From<Node, Node>(OnLapDone));
        _node.Connect("_lap_canceled", Callable.From<Node, Node, Node>(OnLapCanceled));
        _node.Connect("_somebody_valid_reach_point", Callable.From<Node, Node, Node>(OnPointReached));
    }

    public Node Node => _node;

    // --- Properties ---
    public bool Enabled
    {
        get => (bool)_node.Get("enabled");
        set => _node.Set("enabled", value);
    }

    public bool Loop
    {
        get => (bool)_node.Get("loop");
        set => _node.Set("loop", value);
    }

    public bool OrderIsImportant
    {
        get => (bool)_node.Get("order_is_important");
        set => _node.Set("order_is_important", value);
    }

    public Godot.Collections.Array<Node> WpArray =>
        _node.Get("wp_array").AsGodotArray<Node>();

    // --- Methods ---
    public void ResetPlayerProgress(Node who) => _node.Call("reset_player_progress", who);

    public void ResetReached() => _node.Call("reset_reached");

    // --- Signals ---
    private void OnLapDone(Node who, Node route) => LapDone?.Invoke(who, route);

    private void OnLapCanceled(Node who, Node route, Node at) => LapCanceled?.Invoke(who, at);

    private void OnPointReached(Node who, Node route, Node point) => PointReached?.Invoke(who, point);

    public void Dispose()
    {
        if (!GodotObject.IsInstanceValid(_node))
            return;
        _node.Disconnect("_lap_done", Callable.From<Node, Node>(OnLapDone));
        _node.Disconnect("_lap_canceled", Callable.From<Node, Node, Node>(OnLapCanceled));
        _node.Disconnect("_somebody_valid_reach_point", Callable.From<Node, Node, Node>(OnPointReached));
    }
}