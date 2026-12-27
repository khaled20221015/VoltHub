using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace VoltHub.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddBookingsAndOpeningHours : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "EndTime",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "StartTime",
                table: "Bookings");

            migrationBuilder.RenameColumn(
                name: "Date",
                table: "Bookings",
                newName: "StartAt");

            migrationBuilder.RenameIndex(
                name: "IX_Bookings_ChargerId_Date",
                table: "Bookings",
                newName: "IX_Bookings_ChargerId_StartAt");

            migrationBuilder.AddColumn<int>(
                name: "BookingId",
                table: "Payments",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "ClosesAtMinutes",
                table: "Chargers",
                type: "int",
                nullable: false,
                defaultValue: 1440);

            migrationBuilder.AddColumn<int>(
                name: "OpensAtMinutes",
                table: "Chargers",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<decimal>(
                name: "BookingFee",
                table: "Bookings",
                type: "decimal(12,2)",
                precision: 12,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<int>(
                name: "ChargingBayId",
                table: "Bookings",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<DateTime>(
                name: "EndAt",
                table: "Bookings",
                type: "datetime2",
                nullable: false,
                defaultValue: new DateTime(1, 1, 1, 0, 0, 0, 0, DateTimeKind.Unspecified));

            migrationBuilder.AddColumn<decimal>(
                name: "EstimatedCost",
                table: "Bookings",
                type: "decimal(12,2)",
                precision: 12,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<double>(
                name: "EstimatedEnergyKWh",
                table: "Bookings",
                type: "float",
                nullable: false,
                defaultValue: 0.0);

            migrationBuilder.AddColumn<decimal>(
                name: "TotalCharged",
                table: "Bookings",
                type: "decimal(12,2)",
                precision: 12,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.CreateIndex(
                name: "IX_Payments_BookingId",
                table: "Payments",
                column: "BookingId");

            migrationBuilder.CreateIndex(
                name: "IX_Bookings_ChargingBayId_StartAt",
                table: "Bookings",
                columns: new[] { "ChargingBayId", "StartAt" });

            migrationBuilder.AddForeignKey(
                name: "FK_Bookings_ChargingBays_ChargingBayId",
                table: "Bookings",
                column: "ChargingBayId",
                principalTable: "ChargingBays",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.AddForeignKey(
                name: "FK_Payments_Bookings_BookingId",
                table: "Payments",
                column: "BookingId",
                principalTable: "Bookings",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Bookings_ChargingBays_ChargingBayId",
                table: "Bookings");

            migrationBuilder.DropForeignKey(
                name: "FK_Payments_Bookings_BookingId",
                table: "Payments");

            migrationBuilder.DropIndex(
                name: "IX_Payments_BookingId",
                table: "Payments");

            migrationBuilder.DropIndex(
                name: "IX_Bookings_ChargingBayId_StartAt",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "BookingId",
                table: "Payments");

            migrationBuilder.DropColumn(
                name: "ClosesAtMinutes",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "OpensAtMinutes",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "BookingFee",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "ChargingBayId",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "EndAt",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "EstimatedCost",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "EstimatedEnergyKWh",
                table: "Bookings");

            migrationBuilder.DropColumn(
                name: "TotalCharged",
                table: "Bookings");

            migrationBuilder.RenameColumn(
                name: "StartAt",
                table: "Bookings",
                newName: "Date");

            migrationBuilder.RenameIndex(
                name: "IX_Bookings_ChargerId_StartAt",
                table: "Bookings",
                newName: "IX_Bookings_ChargerId_Date");

            migrationBuilder.AddColumn<TimeSpan>(
                name: "EndTime",
                table: "Bookings",
                type: "time",
                nullable: false,
                defaultValue: new TimeSpan(0, 0, 0, 0, 0));

            migrationBuilder.AddColumn<TimeSpan>(
                name: "StartTime",
                table: "Bookings",
                type: "time",
                nullable: false,
                defaultValue: new TimeSpan(0, 0, 0, 0, 0));
        }
    }
}
