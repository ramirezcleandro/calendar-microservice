using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CalendarioEntregas.Infrastructure.Persistence.Migrations
{
	/// <inheritdoc />
	public partial class ReplaceOutboxWithLibrary : Migration
	{
		/// <inheritdoc />
		protected override void Up(MigrationBuilder migrationBuilder)
		{
			migrationBuilder.DropTable(
				name: "OutboxMessages");

			migrationBuilder.CreateTable(
				name: "outbox_messages",
				columns: table => new
				{
					id = table.Column<Guid>(type: "uuid", nullable: false),
					type = table.Column<string>(type: "character varying(500)", maxLength: 500, nullable: false),
					payload = table.Column<string>(type: "text", nullable: false),
					retry_count = table.Column<int>(type: "integer", nullable: false),
					correlation_id = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: true),
					trace_id = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: true),
					span_id = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: true),
					created_at = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
					processed_at = table.Column<DateTime>(type: "timestamp with time zone", nullable: true),
					next_retry_at = table.Column<DateTime>(type: "timestamp with time zone", nullable: true)
				},
				constraints: table =>
				{
					table.PrimaryKey("PK_outbox_messages", x => x.id);
				});

			migrationBuilder.CreateIndex(
				name: "IX_outbox_messages_created_at",
				table: "outbox_messages",
				column: "created_at");

			migrationBuilder.CreateIndex(
				name: "IX_outbox_messages_next_retry_at",
				table: "outbox_messages",
				column: "next_retry_at");

			migrationBuilder.CreateIndex(
				name: "IX_outbox_messages_processed_at",
				table: "outbox_messages",
				column: "processed_at");
		}

		/// <inheritdoc />
		protected override void Down(MigrationBuilder migrationBuilder)
		{
			migrationBuilder.DropTable(
				name: "outbox_messages");

			migrationBuilder.CreateTable(
				name: "OutboxMessages",
				columns: table => new
				{
					Id = table.Column<Guid>(type: "uuid", nullable: false),
					OccurredOnUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
					Payload = table.Column<string>(type: "text", nullable: false),
					ProcessedOnUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: true),
					Type = table.Column<string>(type: "text", nullable: false)
				},
				constraints: table =>
				{
					table.PrimaryKey("PK_OutboxMessages", x => x.Id);
				});

			migrationBuilder.CreateIndex(
				name: "IX_OutboxMessages_ProcessedOnUtc",
				table: "OutboxMessages",
				column: "ProcessedOnUtc");
		}
	}
}
