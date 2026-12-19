# Inventory Management System

A detailed **Flutter Web** inventory management system with a polished
dashboard, full product, supplier and customer management, stock
movements, purchase/sales orders, returns, and reports — built to run instantly in demo mode and connect to **Supabase**
when keys are provided.

## Live demo

GitHub Pages (once enabled — see setup below):
https://fahadriaz008.github.io/inventory-management-system/

## Features

- **Dashboard** — gradient overview banner, stat cards (products, units,
  stock value, low-stock alerts), stock-value-by-category chart, low-stock
  alert list, and recent stock movements.
- **Products** — full CRUD with validation (unique SKU, prices, stock,
  reorder level), search by name/SKU/supplier, category and stock-status
  filters, product detail view with margin, valuation and movement history,
  and quick stock-movement actions.
- **Suppliers** — card grid with contact details, lead time, product count
  and stock value per supplier; full CRUD (a supplier with products cannot
  be deleted).
- **Stock Movements** — stock in / stock out / adjustment with reasons,
  over-issue protection, type filters, and received/issued totals.
- **Purchase Orders** — order from a supplier, watch it flow through the
  animated **Aurora Pipeline** (Ordered → On the way → Received), then
  receive it into stock in one tap; every line lands as a stock-in
  movement, overdue deliveries pulse red, and open-order value is tracked.
- **Sales Orders** — sell to customers with multi-line orders validated
  against available stock (overselling is rejected with a clear message),
  then dispatch stage by stage along the animated **Aurora Dispatch**
  courier track (Confirmed → Packed → Shipped → Delivered) with a glowing
  courier dot riding the gradient beam; stock is deducted exactly once
  when an order ships, cancellation closes after shipping, and open-order
  value plus delivered revenue are tracked.
- **Customers** — the buying side of the sales cycle: search and segment
  filters (retail / wholesale / corporate / online), card grid with
  contact details, full CRUD with validation (unique email, credit
  limit; a customer with orders or returns cannot be deleted), and a
  detail view rolling up total orders, total spent, outstanding
  open-order value, returns and credit-limit usage. New sales orders
  pick a customer from this list (walk-in typed names still work), and
  order cards show the linked customer's city.
- **Returns** — raise a return against a shipped/delivered sales order
  with per-line quantities validated against what can still come back
  (returning more than was sold is rejected), reason categories and a
  resellable/damaged condition, then ride the animated **Aurora Return
  Loop** (Requested → Approved → Received → Restocked/Closed): a dashed
  gradient arc loops back home with a glowing parcel dot travelling it
  in reverse. Resellable units restock exactly once with a stock-in
  movement; damaged units close without touching stock; rejection
  before receipt releases the claimed quantities.
- **Reports** — inventory valuation (cost vs retail), potential gross
  margin, value-by-category breakdown, top products by stock value, a
  reorder list with suggested order quantities and cost, and CSV export.
- **Responsive web UI** — sidebar navigation on desktop (all nine
  modules), floating pill bottom navigation on small screens (eight
  entries; Returns opens from the Customers / Sales Orders headers so
  the pill stays clean at 360px), English UI text throughout.
- **Complete** — Alerts centre (out/low stock, overdue purchase & sales orders from the header bell), full dark mode toggle (mobile header + web sidebar, whole app shifts together), and a barcode label on every product detail drawn from its SKU.
- **Dribbble-inspired redesign** — emerald SaaS palette, floating dark pill bottom navigation with expanding selected label, clean mobile header with low-stock alert badge, soft tinted stat cards, rounded 22px cards and dark selected filter chips.
- **Mobile-first formatting** — compact phone layout on every screen: 2-column stat cards, full-width actions, one-line scrolling filter chips, tidy bottom navigation (only the selected label shows), no overflow at 360–390px (covered by widget tests).
- **Aurora Glass motion design** — a signature animated identity: drifting
  aurora orbs in the hero and sidebar, staggered fade-slide entrances,
  count-up stat numbers, hover-lift glowing cards, animated gradient
  category bars, pulsing low-stock dots, floating logo/icon tiles and
  smooth page transitions.

## Tech stack

- Flutter Web (Material 3), plain `ChangeNotifier` state management
- Supabase (`supabase_flutter`) data layer behind `--dart-define` keys
- No paid services; demo mode uses realistic in-memory seed data

## Run locally

```bash
flutter pub get
flutter run -d chrome
```

The app starts in **demo mode** with sample products, suppliers and
movements, so everything works immediately.

## Connect Supabase

1. Create (or reuse) a Supabase project. Tables are prefixed `inv_`, so this
   system can share one project with other management systems.
2. In the Supabase SQL Editor, run [`supabase/schema.sql`](supabase/schema.sql).
   It creates `inv_categories`, `inv_suppliers`, `inv_products` and
   `inv_stock_movements`, `inv_purchase_orders` and
   `inv_purchase_order_items`, `inv_sales_orders` and
   `inv_sales_order_items`, `inv_customers`, `inv_returns` and
   `inv_return_items`, a trigger that keeps product stock in sync with
   movements, Row Level Security policies, and seed data.
3. Run/build with your project URL and **publishable/anon key** (never the
   service-role key):

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://<your-project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<publishable-or-anon-key>
```

## Deploy to GitHub Pages (free)

The ready-made workflow lives at
[`docs/github-pages-workflow.yml`](docs/github-pages-workflow.yml). One-time
setup:

1. In the repo, create the file `.github/workflows/deploy-pages.yml` with
   the contents of `docs/github-pages-workflow.yml` (GitHub web UI:
   **Add file → Create new file**, type the path, paste, commit).
2. Go to **Settings → Pages** and set **Source** to **GitHub Actions**.
3. Push to `main` (or run the workflow manually from the **Actions** tab).
4. The app goes live at
   https://fahadriaz008.github.io/inventory-management-system/

## Project structure

```
lib/
  main.dart                  entry point (Supabase init + demo fallback)
  app.dart                   app shell, sidebar / bottom navigation
  core/                      theme and formatting helpers
  models/                    Category, Supplier, Product, StockMovement,
                             PurchaseOrder, SalesOrder, Customer, SalesReturn
  data/                      seed data, store (state + logic), Supabase service
  screens/                   dashboard, products, suppliers, movements,
                             purchase orders, sales orders, customers,
                             returns, reports
  widgets/                   shared cards, pills, empty states, dialogs helpers
supabase/schema.sql          tables, trigger, RLS policies, seed data
docs/github-pages-workflow.yml
test/                        store logic tests
```

## Tests

```bash
flutter analyze
flutter test
```
