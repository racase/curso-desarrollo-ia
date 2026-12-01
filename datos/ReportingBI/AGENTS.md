# Repository Guidelines

## Project Structure & Module Organization

ReportingBI is a Power BI reporting demo backed by a simulated Navision construction ERP in SQL Server 2022.

- `db/entrypoint.sh` initializes `NAVDEMO`; `db/query.sh` runs queries as `reporting`.
- `db/init/` contains schema, seed data, and security scripts. Regenerate `01_schema.sql` and `02_seed.sql` through the generator; do not edit them manually.
- `sql/rpt/` is the destination for reporting views; it currently contains only a placeholder.
- `tools/generate_seed.py` generates deterministic fixtures using Python’s standard library.
- `docs/issues/` contains the economic-control and schedule/progress requirements.
- `openspec/` holds configuration, specifications, and change artifacts.

No application frontend, automated test suite, or report assets are currently checked in.

## Build, Test, and Development Commands

Run commands from this directory:

- `docker compose up -d`: start and initialize SQL Server.
- `docker compose ps`: confirm the database becomes healthy.
- `printf '%s\n' 'SELECT [Name] FROM [Company];' | docker compose exec -T db bash db/query.sh`: check connectivity through standard input.
- `docker compose exec -T db bash db/query.sh -f sql/rpt/01_dim_obra.sql`: apply a reporting view once that file exists.
- `python3 tools/generate_seed.py`: regenerate schema, fixtures, and instructor control figures; requires Python 3.10+.

Podman users can substitute `podman compose`. Initialization runs on first startup; `docker compose down -v` deletes the database volume, so use it only for an intentional reset.

## Coding Style & Naming Conventions

Follow existing conventions: four-space Python indentation, type hints, `snake_case` functions, and uppercase constants. Shell scripts use Bash and `set -euo pipefail`. Use bracketed Navision SQL identifiers and place reporting views in schema `rpt`, with ordered filenames such as `01_dim_obra.sql`. Preserve Spanish business terminology. No formatter or linter is configured.

## Testing Guidelines

No testing framework or coverage threshold is configured. Validate changes against a healthy local database, execute affected SQL files, and reconcile report totals with functional issues and generated `docs/formador/VALORES_ESPERADOS.md`. Preserve the deterministic seed and cutoff date, `2026-10-31`. Include validation commands and results in pull requests.

## Commit & Pull Request Guidelines

History uses short Spanish action summaries, such as “Cambiar capitulos por partidas”; no enforced Conventional Commits scheme is evident. Keep commits focused. Describe behavior changes, reference the relevant issue or OpenSpec change, and include screenshots for report visuals.

## Project Rules

- Consulta la base exclusivamente con `db/query.sh`, pasando el SQL en un fichero (`-f`) o por la entrada estándar; no lo pases como argumento de consulta.
- El usuario `reporting` solo lee `dbo` y crea vistas en `rpt`. Respeta estos permisos y no uses otro usuario para eludirlos.
- Si desconoces el significado de una opción de NAV, pregunta a la persona antes de interpretarla.
- Mantén una vista por fichero en `sql/rpt/` y cuadra sus resultados con NAV obra a obra.
- Modifica el modelo semántico mediante el MCP de Power BI. La licencia del MCP debe aceptarla la persona; no la aceptes en su nombre.
- No guardes credenciales en ningún fichero, incluido `.env`. No las incluyas en código, documentación ni archivos de configuración.

## Connection

Connect Power BI to `127.0.0.1,14330`, database `NAVDEMO`.
