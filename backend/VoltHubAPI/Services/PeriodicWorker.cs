namespace VoltHubAPI.Services;

public abstract class PeriodicWorker : BackgroundService
{
    private static readonly TimeSpan WarmUp = TimeSpan.FromSeconds(5);

    private readonly IServiceScopeFactory _scopes;
    private readonly ILogger _logger;

    protected PeriodicWorker(IServiceScopeFactory scopes, ILogger logger)
    {
        _scopes = scopes;
        _logger = logger;
    }

    protected abstract TimeSpan Interval { get; }

    protected abstract string WhatItDoes { get; }

    protected abstract Task RunPassAsync(IServiceProvider services, CancellationToken cancellationToken);

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await Task.Delay(WarmUp, stoppingToken);

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = _scopes.CreateScope();

                await RunPassAsync(scope.ServiceProvider, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception exception)
            {
                _logger.LogError(exception, "{What} failed. Will retry in {Interval}.", WhatItDoes, Interval);
            }

            await Task.Delay(Interval, stoppingToken);
        }
    }
}
