# NEXUS IMS — Enterprise Inventory Management System

**Course:** Java Programming II (3rd Year Software Track)  
**Institution:** Borg Al Arab Technological University (BATU)  
**Supervisor:** Dr. Mohamed Abdel Fattah  
**Release:** `v1.0.0`

**NEXUS IMS** is a desktop Inventory Management System built with **Java 17**, **Swing (FlatLaf 3.4)**, and **MySQL 8 / MariaDB** using JDBC. It manages product catalogs, categories, suppliers, transactional stock movements, financial valuation analytics, and role-based operator accounts through a single-click Windows deployment pipeline.

---

## Key Features

- **5-Layer MVC + DAO Architecture**: Clean separation across `model`, `dao`, `service`, `controller`, and `view` packages with asynchronous `SwingWorker` execution on all database and report tasks.
- **ACID Row-Level Locking**: Inbound receipts, sales dispatches, returns, and damage/count adjustments execute atomically inside `StockTransactionDAO` using `SELECT ... FOR UPDATE` locks and rollback protection to prevent negative stock.
- **BCrypt RBAC Authentication**: Salted BCrypt (cost factor 12) login with three access tiers (`ADMIN`, `MANAGER`, `STAFF`), including Admin-only user/role administration with self-demotion/self-deactivation guards.
- **Bilingual UI (English LTR & Arabic RTL)**: Live language switching backed by UTF-8 resource bundles (`messages_en.properties` / `messages_ar.properties`), recursive `ComponentOrientation` mirroring across frames, tables, popups, and charts, plus Unicode LTR isolation (`\u2066...\u2069`) on numeric/currency fields.
- **3-Mode Adaptive Theming**: Live switching between **Light**, **Dark**, and Windows **System** (`AppsUseLightTheme` detection) via `ThemeManager` and `FlatAnimatedLafChange` transitions, persisted per user via `Preferences`.
- **Java2D Valuation Chart & Vector UI**: Custom horizontal grouped bar chart (`CategoryValuationChartPanel`), anti-aliased Java2D vector icons (`IconFactory`), collapsible sidebar (`236px` expanded / `72px` compact rail) with user profile card, header breadcrumbs, profit margin & supplied-SKU columns, and right-click product context menu.
- **Multi-Format Reporting Exports**: Background export engine (`ReportExportService`) generating **PDF** (OpenPDF), multi-sheet **Excel `.xlsx`** (Apache POI), **UTF-8 BOM CSV**, and **JSON**.

---

## Zero-Touch Quick Start

1. Clone or pull the repository:
   ```powershell
   git clone https://github.com/KHALILL2/NEXUS-Java-II-Project.git
   cd NEXUS-Java-II-Project
   ```
2. Double-click **`Run-NEXUS-IMS.bat`** (or run `.\Setup-And-Run.ps1` in PowerShell).
   - Verifies **Java 17+** (installs `Microsoft.OpenJDK.17` via `winget` if absent).
   - Ensures MySQL/MariaDB is listening on port `3306` (starts local services, checks XAMPP/Laragon portable binaries, or installs `MariaDB.Server` via `winget`).
   - Packages `target\nexus-ims-1.0.0-shaded.jar` via `mvnw.cmd` if not already built.
   - Automatically creates `nexus_ims_db`, detects local root credentials into gitignored `nexus-local.properties`, initializes schema/seed data on first launch, and opens the desktop UI.

### Manual Build & Verification Commands

```powershell
# Compile and execute JUnit 5 tests
.\mvnw.cmd clean test

# Package self-contained shaded executable JAR
.\mvnw.cmd clean package

# Launch directly with Java
java -jar target\nexus-ims-1.0.0-shaded.jar
```

---

## Default Demo Accounts

| Username | Password | Role | Permitted Scope |
| :--- | :--- | :--- | :--- |
| `admin` | `admin123` | **ADMIN** | Full catalog/category/supplier CRUD, Stock IN/OUT, reports/exports, and User & Role management. |
| `manager` | `manager123` | **MANAGER** | Dashboard, catalog/category/supplier Add & Edit, Stock IN/OUT, and reports/exports. Delete disabled; Users hidden. |
| `staff` | `staff123` | **STAFF** | Read-only catalog and suppliers; full access to Dashboard, Stock IN/OUT transactions, and reports/exports. |

---

## Documentation Deliverables

Formal project documents and presentation slides are indexed in [docs/README.md](docs/README.md):

- **Developer Documentation**: `docs/NEXUS_IMS_Developer_Documentation.docx` / `.pdf`
- **User Manual**: `docs/NEXUS_IMS_User_Manual.docx` / `.pdf`
- **Project Presentation**: `docs/NEXUS_IMS_Presentation.pptx` / `.pdf`

---

## Development Team

| # | Student Name | Academic ID |
| :---: | :--- | :--- |
| 1 | Khalil Muhammad Khalil | `2420407` |
| 2 | Mohamed Nageh Ahmed | `2620044` |
| 3 | Moamen Saber El-Sayed | `2421275` |
| 4 | Rewan Ahmed Zaki | `2420459` |
| 5 | Youssef Kassem Mohamed | `2421494` |
| 6 | Ahmed Mohamed Sayed | `2421565` |
| 7 | Malak Mohamed Abdel Rahim | `2421233` |
| 8 | Asmaa Tantawy Sanad | `2420124` |
| 9 | Asmaa Ayman Mohamed | `2420125` |
