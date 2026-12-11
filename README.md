# ACME Simulators: Document Versioning Database

A MySQL database design for a company that builds driving simulators and needs to manage version-controlled, configuration-specific manuals. Group project for INSY 661 (Data Management) in the McGill Master of Management in Analytics program, summer 2026.

**Team (Group 2):** Cassie Yang, Cara Yu, Mo Zhou, Renkai Zhu

![ERD](erd.png)

## The business problem

ACME Simulators sells driving simulators to car makers, motorsport teams and driver-training schools. Each client order (a *project*) combines one vehicle product and one simulator platform, and each of those has its own configuration options, such as transmission, headset model or language pack.

Every simulator ships with a handbook that guides testing and driver assessment. Instead of keeping a separate manual for every possible configuration, ACME stores small reusable documents made of ordered rows (headers, text and pass/fail action lines). A row can carry a condition such as `Transmission = 'Automatic'`, so the handbook for a project only shows the rows that apply to its configuration.

Documents also go through an editing workflow: an author locks the document, saves a new version, and submits it for review. Only an approved version gets a release ID and can be deployed to a project.

## What the database covers

19 tables in five areas:

| Area | Tables |
|---|---|
| Access and clients | `APP_ROLE`, `APP_USER`, `CLIENT`, `NOTIFICATION` |
| Products, platforms and options | `CONFIGURABLE_ITEM`, `PRODUCT`, `PLATFORM`, `CONFIGURATION_OPTION`, `OPTION_VALUE` |
| Project configuration and deployment | `PROJECT`, `PROJECT_OPTION_SELECTION`, `PROJECT_DOCUMENT_VERSION` |
| Document content and versions | `DOCUMENT`, `DOCUMENT_ROW`, `DOCUMENT_VERSION`, `VERSION_ROW` |
| Workflow and audit | `DOCUMENT_LOCK`, `CHANGE_LOG`, `APPROVAL_TASK` |

## Design choices

- **Supertype/subtype for products and platforms.** Both own configuration options and documents, so they share a `CONFIGURABLE_ITEM` parent. Options and documents point to one table instead of needing two nullable foreign keys.
- **Immutable version snapshots.** `VERSION_ROW` copies each row's content, order, parent and condition when a version is saved, so an approved release does not change when the live document is edited later. Rows keep a stable `source_row_id` across versions.
- **Catalog vs. free-text option values.** `PROJECT_OPTION_SELECTION` stores either a predefined `option_value_id` or a `selected_text` (for example a language pack code), never both. A composite foreign key makes sure the chosen value belongs to the same option.
- **Business rules in constraints.** `CHECK` constraints enforce things like "a release ID exists only for approved versions", "a reviewed task must have a review date" and valid status values. A document can hold at most one lock, because the lock table is keyed by `document_id`.
- **Self-referencing hierarchy.** `parent_row_id` turns header rows into sections and subsections (H1/H2) without a separate section table.

## Files

| File | Contents |
|---|---|
| `acme_simulators.sql` | DDL, sample data (about 230 rows across all tables) and 25 business queries |
| `erd.png` | Entity-relationship diagram in crow's foot notation |

## Running it

The script targets MySQL 8.0+ and can be re-run: it drops the existing tables first.

```bash
mysql -u <user> -p -e "CREATE DATABASE IF NOT EXISTS acme; USE acme; SOURCE acme_simulators.sql;"
```

Or open the file in MySQL Workbench and run it top to bottom.

## Example queries

The script ends with 25 queries. A few that show the design at work:

- **Q14** returns the latest version of every document using a CTE.
- **Q17** computes the approval rate per document with conditional aggregation (`SUM(CASE WHEN ...)`).
- **Q22** assembles each project's handbook: its approved document versions in handbook order.
- **Q24** lists the conditional rows that would be filtered at runtime for each project's configuration.
- **Q25** ranks clients by number of projects with `RANK() OVER`.

## Note

ACME Simulators is a fictional company from the course case. All sample data is made up.
