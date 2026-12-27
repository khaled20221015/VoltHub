using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace VoltHub.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddBookingIsMetered : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsMetered",
                table: "Bookings",
                type: "bit",
                nullable: false,
                defaultValue: false);

            // False is right for every station with no hardware, which is all
            // of them but the demo. Bookings already made on a bay that does
            // have a lamp are metered, so they keep being priced by the
            // charging itself rather than suddenly by the clock.
            migrationBuilder.Sql(@"
                UPDATE b
                   SET b.IsMetered = 1
                  FROM Bookings b
                  JOIN Leds l ON l.ChargingBayId = b.ChargingBayId;");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsMetered",
                table: "Bookings");
        }
    }
}
