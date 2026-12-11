# Changelog

All notable changes to **NEXUS IMS (Enterprise Inventory Management System)** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-11

### Added
- **Zero-Touch Environment Setup & Auto-Configuration**:
  - Windows setup & launcher scripts (`Setup-And-Run.ps1` and `Run-NEXUS-IMS.bat`) verifying Java 17+, ensuring MySQL/MariaDB availability on port `3306`, building the shaded JAR when missing, and launching via `javaw`.
  - Automatic local MySQL/MariaDB password discovery in `DatabaseConnection` across common development credentials with machine-local persistence to gitignored `nexus-local.properties`.
  - Automatic database creation (`createDatabaseIfNotExist=true` in `db.properties` and JDBC URL builder) paired with first-launch schema/seed initialization in `DatabaseMigrator`.
- **Core Backend, Security & Analytics**:
  - Atomic JDBC stock transactions (`StockTransactionDAO`) protected by `SELECT ... FOR UPDATE` row-level locks and automatic rollback handling.
  - Salted BCrypt (cost factor 12) authentication (`AuthService`, `PasswordHasher`) with `ADMIN`, `MANAGER`, and `STAFF` role enforcement.
  - Multi-format report export engine (`ReportExportService`) supporting native **PDF** (OpenPDF), multi-sheet **Excel `.xlsx`** (Apache POI), **UTF-8 BOM CSV**, and formatted **JSON**.
  - Custom anti-aliased Java2D horizontal grouped bar chart (`CategoryValuationChartPanel`) comparing inventory cost and retail valuation by category.
- **Desktop UI, Theme Engine & Localization**:
  - 3-mode Theme Engine (`ThemeManager`) supporting **Light**, **Dark**, and Windows **System** modes with smooth FlatLaf snapshot cross-fades.
  - Bilingual English (LTR) and Arabic (RTL) localization (`LanguageManager`) with true layout mirroring, bidirectional chart flipping, and Unicode LTR isolation on numeric/currency values.
  - Collapsible grouped sidebar (`236px` / `72px`) with bottom user profile card, header breadcrumbs, interactive KPI cards with 60fps hover transitions, healthy empty states, profit margin & supplied-SKU table columns, right-click product context menu, smart selection states, and transaction timeframe filtering.
- **Documentation & Deliverables**:
  - Project deliverables index in `docs/README.md` alongside developer documentation, user manual, and presentation files in `docs/`.

### Changed
- Standardized standalone Fat JAR packaging (`target/nexus-ims-1.0.0-shaded.jar`) via `maven-shade-plugin` 3.6.0 with service/manifest transformers and signature exclusions.
- Organized the codebase cleanly into a decoupled 5-layer MVC + DAO architecture (`model`, `dao`, `service`, `controller`, `view`, `util`) backed by JUnit 5 unit tests (`InventoryServiceTest`).

### Removed
- Legacy standalone setup scripts superseded by `Setup-And-Run.ps1`, `DatabaseMigrator.java`, and `mvnw.cmd` (`run.ps1`, `migrate-db.ps1`, `install-maven-permanently.ps1`).
