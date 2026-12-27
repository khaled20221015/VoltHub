using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace VoltHub.Infrastructure.Persistence.Migrations
{
    /// <summary>
    /// Moves prices off the charger and onto its bays, so a place can charge one
    /// rate for slow and another for fast.
    ///
    /// The order below matters. EF scaffolded the DropColumn calls first, which
    /// would have thrown away every price already in the table; the table is
    /// created and filled from the old columns before they go.
    /// </summary>
    public partial class AddChargingBays : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "ChargingBays",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ChargerId = table.Column<int>(type: "int", nullable: false),
                    Label = table.Column<string>(type: "nvarchar(40)", maxLength: 40, nullable: false),
                    Speed = table.Column<string>(type: "nvarchar(10)", maxLength: 10, nullable: false),
                    PricePerKWh = table.Column<decimal>(type: "decimal(10,3)", precision: 10, scale: 3, nullable: false),
                    PowerKw = table.Column<double>(type: "float", nullable: false),
                    Status = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    IsDeleted = table.Column<bool>(type: "bit", nullable: false),
                    DeletedAt = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ChargingBays", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ChargingBays_Chargers_ChargerId",
                        column: x => x.ChargerId,
                        principalTable: "Chargers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_ChargingBays_ChargerId",
                table: "ChargingBays",
                column: "ChargerId");

            // Every place that already existed gets a slow bay carrying whatever
            // it used to cost. A price of nothing is no longer allowed anywhere,
            // so the handful that were shared free land on 0.50.
            migrationBuilder.Sql(@"
                INSERT INTO [ChargingBays]
                    ([ChargerId], [Label], [Speed], [PricePerKWh], [PowerKw], [Status], [CreatedAt], [IsDeleted])
                SELECT
                    [Id],
                    N'Bay 1',
                    N'Slow',
                    CASE WHEN [PricePerKWh] IS NULL OR [PricePerKWh] <= 0 THEN 0.500 ELSE [PricePerKWh] END,
                    CASE WHEN [PowerLimit]  IS NULL OR [PowerLimit]  <= 0 THEN 7.4   ELSE [PowerLimit]  END,
                    N'Available',
                    SYSUTCDATETIME(),
                    0
                FROM [Chargers]
                WHERE [IsDeleted] = 0;");

            // A public station also gets a fast bay. Fast costs more to run, so
            // it is priced above the slow one rather than the same.
            migrationBuilder.Sql(@"
                INSERT INTO [ChargingBays]
                    ([ChargerId], [Label], [Speed], [PricePerKWh], [PowerKw], [Status], [CreatedAt], [IsDeleted])
                SELECT
                    [Id],
                    N'Bay 2',
                    N'Fast',
                    CASE WHEN [PricePerKWh] IS NULL OR [PricePerKWh] <= 0 THEN 0.900 ELSE [PricePerKWh] + 0.350 END,
                    60,
                    N'Available',
                    SYSUTCDATETIME(),
                    0
                FROM [Chargers]
                WHERE [IsDeleted] = 0 AND [Type] = N'Station';");

            migrationBuilder.DropColumn(
                name: "PowerLimit",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "PricePerKWh",
                table: "Chargers");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<double>(
                name: "PowerLimit",
                table: "Chargers",
                type: "float",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "PricePerKWh",
                table: "Chargers",
                type: "decimal(10,3)",
                precision: 10,
                scale: 3,
                nullable: true);

            // Put the cheapest bay's price back on the charger, which is the
            // closest thing to the single price this used to hold.
            migrationBuilder.Sql(@"
                UPDATE  c
                SET     c.[PricePerKWh] = b.[PricePerKWh],
                        c.[PowerLimit]  = b.[PowerKw]
                FROM    [Chargers] c
                CROSS APPLY (
                    SELECT TOP 1 [PricePerKWh], [PowerKw]
                    FROM   [ChargingBays]
                    WHERE  [ChargerId] = c.[Id] AND [IsDeleted] = 0
                    ORDER BY [PricePerKWh]
                ) b;");

            migrationBuilder.DropTable(
                name: "ChargingBays");
        }
    }
}
