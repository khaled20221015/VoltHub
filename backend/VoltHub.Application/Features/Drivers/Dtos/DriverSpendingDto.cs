namespace VoltHub.Application.Features.Drivers.Dtos;

public class DriverSpendingDto
{
    public string Currency { get; set; } = string.Empty;

    public decimal Today { get; set; }
    public decimal ThisWeek { get; set; }
    public decimal ThisMonth { get; set; }

    public string WeekStart { get; set; } = string.Empty;
    public string MonthStart { get; set; } = string.Empty;

    public List<DailySpendDto> Days { get; set; } = new();

    public List<StationSpendDto> Stations { get; set; } = new();

    public decimal MonthCharging { get; set; }

    public decimal MonthFees { get; set; }

    public decimal MonthRefunded { get; set; }

    public int MonthSessions { get; set; }

    public double MonthEnergyKWh { get; set; }
}

public class DailySpendDto
{
    public string Date { get; set; } = string.Empty;

    public decimal Spent { get; set; }

    public decimal Charging { get; set; }
    public decimal Fees { get; set; }

    public int Sessions { get; set; }

    public double EnergyKWh { get; set; }
}

public class StationSpendDto
{
    public int ChargerId { get; set; }
    public string Name { get; set; } = string.Empty;

    public decimal Spent { get; set; }

    public int Sessions { get; set; }
}
