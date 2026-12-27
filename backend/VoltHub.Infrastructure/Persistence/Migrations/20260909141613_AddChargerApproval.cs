using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace VoltHub.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddChargerApproval : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Approval",
                table: "Chargers",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: false,
                defaultValue: "Pending");

            // Everything that existed before this migration was already visible on
            // the map, so it has to stay visible. Without this backfill they would
            // all sit at the column default and drop out of the Approved filter,
            // emptying the map the moment this runs.
            migrationBuilder.Sql("UPDATE [Chargers] SET [Approval] = 'Approved';");

            migrationBuilder.AddColumn<string>(
                name: "ReviewNote",
                table: "Chargers",
                type: "nvarchar(400)",
                maxLength: 400,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "ReviewedAt",
                table: "Chargers",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "ReviewedById",
                table: "Chargers",
                type: "int",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Chargers_Approval",
                table: "Chargers",
                column: "Approval");

            migrationBuilder.CreateIndex(
                name: "IX_Chargers_ReviewedById",
                table: "Chargers",
                column: "ReviewedById");

            migrationBuilder.AddForeignKey(
                name: "FK_Chargers_Users_ReviewedById",
                table: "Chargers",
                column: "ReviewedById",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Chargers_Users_ReviewedById",
                table: "Chargers");

            migrationBuilder.DropIndex(
                name: "IX_Chargers_Approval",
                table: "Chargers");

            migrationBuilder.DropIndex(
                name: "IX_Chargers_ReviewedById",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "Approval",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "ReviewNote",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "ReviewedAt",
                table: "Chargers");

            migrationBuilder.DropColumn(
                name: "ReviewedById",
                table: "Chargers");
        }
    }
}
