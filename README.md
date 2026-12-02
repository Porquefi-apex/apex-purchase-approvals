# Procura: Purchase Request Approvals (Oracle APEX)

A SaaS-style purchase approval workflow built on Oracle APEX. Requests move from **Requester** to **Manager** to **Finance**, with amount-based routing, SLA tracking, analytics and a full audit log.

**Live demo:** https://oracleapex.com/ords/r/haseeb_demos/purchase-request-approvals/dashboard
(Use the role switch in the top bar to try Requester, Manager and Finance. No login needed.)

![Dashboard](screenshots/dashboard.png)

![Approval inbox](screenshots/approval-inbox.png)

![Requests](screenshots/requests.png)

![Analytics](screenshots/analytics.png)

![Audit log](screenshots/audit-log.png)

## Features

- **Three-role approval flow:** Requester, Manager, Finance (demo role switch).
- **Amount-based routing:** under $5,000 the Manager's approval is final; $5,000 and above also needs Finance sign-off.
- **SLA tracking:** priority-based response targets (Urgent 24h, High 48h, Medium 96h, Low 168h) with overdue indicators.
- **Approval inbox:** most urgent first, approve or reject (with a reason) in one click, bulk approve for several requests at once.
- **Requests table:** sort, filter by status and department, search, export to CSV.
- **Discussion:** comments on every request, plus a timeline of its history.
- **Analytics:** approval rate, average decision time, spend by department, requests per day, approver activity.
- **Audit log:** every submit, approval and rejection is recorded and cannot be edited.
- **Command palette (Ctrl+K)** and keyboard shortcuts.
- **Dark / light mode.**

## How it is built

Every page is a **"PL/SQL Function Body returning a CLOB"** region. A single package (`demo_ui`) builds the HTML for each page; CSS and JavaScript are static application files.

| Layer | What |
|---|---|
| Data | `demo_purchase_requests`, `demo_request_history`, `demo_request_comments` |
| Business logic | `demo_pr_workflow` package (`act`, `add_comment`, routing limit constant) |
| UI | `demo_ui` package (`f_dashboard`, `f_requests`, `f_inbox`, `f_detail`, `f_analytics`, `f_audit`) |
| Actions | Ajax Callback processes (`SET_ROLE`, `CREATE_REQUEST`, `ACT`) calling `demo_ui` |
| Front end | `demo_v5.css`, `demo_v5.js` (vanilla JS, no framework) |


**Ch Haseeb Ijaz**, Oracle APEX / PL/SQL developer, Lahore, Pakistan. Open to remote roles.
GitHub: github.com/Porquefi-apex

## Repository contents

| Path | Purpose |
|---|---|
| `sql/01_schema.sql` | Base tables and the first version of the workflow package |
| `sql/03_seed.sql` | Sample data (run once) |
| `sql/04_schema_v5.sql` | Department, priority and category columns, comments table, amount-based routing |
| `sql/05_ui_package_v5.sql` | The `demo_ui` package that renders every page |
| `static/demo_v5.css`, `static/demo_v5.js` | Styles and behaviour |

## Setup

1. Create an APEX workspace (apex.oracle.com is enough).
2. In SQL Workshop > SQL Scripts, run in this order: `01_schema.sql`, `03_seed.sql`, `04_schema_v5.sql`, `05_ui_package_v5.sql`.
3. Upload `demo_v5.css` and `demo_v5.js` as Static Application Files, then add them under User Interface Attributes (CSS and JavaScript file URLs, using `#APP_FILES#`).
4. Create an application item `APP_ROLE` and a page item `P4_ID` on the detail page.
5. Create Ajax Callback application processes with authorization "- No Authorization Required -":

| Process | Calls |
|---|---|
| `SET_ROLE` | `demo_ui.ajax_set_role` |
| `CREATE_REQUEST` | `demo_ui.ajax_create` |
| `ACT` | `demo_ui.ajax_act` (also handles comments) |

6. Create the pages. Each has one region of type "PL/SQL Function Body returning a CLOB":

| Page | Region source |
|---|---|
| 1 Dashboard | `return demo_ui.f_dashboard;` |
| 2 Requests | `return demo_ui.f_requests;` |
| 3 Approval inbox | `return demo_ui.f_inbox;` |
| 4 Request detail | `return demo_ui.f_detail;` |
| 5 Analytics | `return demo_ui.f_analytics;` |
| 6 Audit log | `return demo_ui.f_audit;` |

## Author

**Ch Haseeb Ijaz**, Oracle APEX / PL/SQL developer, Lahore, Pakistan. Open to remote roles.
GitHub: github.com/Porquefi-apex
