using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CalendarioEntregas.Infrastructure.Persistence.Migrations
{
	/// <inheritdoc />
	public partial class InitialCreate : Migration
	{
		/// <inheritdoc />
		protected override void Up(MigrationBuilder migrationBuilder)
		{
			migrationBuilder.CreateTable(
				name: "Calendarios",
				columns: table => new
				{
					Id = table.Column<Guid>(type: "uuid", nullable: false),
					PacienteId = table.Column<Guid>(type: "uuid", nullable: false),
					PlanAlimenticioId = table.Column<Guid>(type: "uuid", nullable: false),
					FechaInicio = table.Column<DateOnly>(type: "date", nullable: false),
					FechaFin = table.Column<DateOnly>(type: "date", nullable: false),
					FechaCreacion = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
					Activo = table.Column<bool>(type: "boolean", nullable: false)
				},
				constraints: table =>
				{
					table.PrimaryKey("PK_Calendarios", x => x.Id);
				});

			migrationBuilder.CreateTable(
				name: "Direcciones",
				columns: table => new
				{
					Id = table.Column<Guid>(type: "uuid", nullable: false),
					CalendarioId = table.Column<Guid>(type: "uuid", nullable: false),
					Fecha = table.Column<DateOnly>(type: "date", nullable: false),
					Direccion_Texto = table.Column<string>(type: "text", nullable: false),
					Referencias = table.Column<string>(type: "text", nullable: false),
					Latitud = table.Column<double>(type: "double precision", nullable: false),
					Longitud = table.Column<double>(type: "double precision", nullable: false),
					EsEntregaActiva = table.Column<bool>(type: "boolean", nullable: false),
					FechaCreacion = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
					FechaUltimaModificacion = table.Column<DateTime>(type: "timestamp with time zone", nullable: true)
				},
				constraints: table =>
				{
					table.PrimaryKey("PK_Direcciones", x => x.Id);
					table.ForeignKey(
						name: "FK_Direcciones_Calendarios_CalendarioId",
						column: x => x.CalendarioId,
						principalTable: "Calendarios",
						principalColumn: "Id",
						onDelete: ReferentialAction.Cascade);
				});

			migrationBuilder.CreateIndex(
				name: "IX_Direcciones_CalendarioId",
				table: "Direcciones",
				column: "CalendarioId");

			migrationBuilder.CreateIndex(
				name: "IX_Direcciones_CalendarioId_Fecha",
				table: "Direcciones",
				columns: new[] { "CalendarioId", "Fecha" },
				unique: true);
		}

		/// <inheritdoc />
		protected override void Down(MigrationBuilder migrationBuilder)
		{
			migrationBuilder.DropTable(
				name: "Direcciones");

			migrationBuilder.DropTable(
				name: "Calendarios");
		}
	}
}
