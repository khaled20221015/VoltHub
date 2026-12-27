namespace VoltHub.Application.Features.Charging;

public class ChargingBoardState
{
    private readonly object _gate = new();

    private bool _online;

    public bool Online
    {
        get { lock (_gate) return _online; }
    }

    public void Record(bool online)
    {
        lock (_gate) _online = online;
    }
}
