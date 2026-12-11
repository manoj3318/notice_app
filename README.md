# Market Pulse

A Flutter take-home: a simulated realtime trading app for 10 NSE stocks, with:

- **Watchlists.** Create, rename and delete multiple lists. Add stocks with a picker, drag to reorder, and swipe to remove (with undo).
- **Live market.** A mock exchange feed with a configurable tick rate. Each price flashes green on an uptick and red on a downtick.
- **Buy/Sell ticket.** A market order with live LTP and live order value. Errors show inline, and the order fills at the LTP at the moment you submit.
- **Holdings.** Live P&L for each row, sortable and re-sorted as prices move, with an aggregate summary at the top.

Wallet, holdings, order history and watchlists all persist across restarts.

Flutter **3.38.9** (stable) · Dart 3.10 · one runtime dependency (`shared_preferences`).

---

## Run

```bash
flutter pub get
flutter run
```

The Flutter version is pinned in `.fvmrc`, so `fvm use` picks it up if you use FVM.

**Tick rate.** The default is 2 ticks/s per stock, which is 20 ticks/s overall. There are two ways to change it:

- **At runtime:** tap the **tune icon** on the Markets screen. It has a slider from 0.5 to 20 ticks/s per stock, a pause/resume switch, and a **Stress (10/s)** preset that gives 100 ticks/s overall.
- **At launch:** run `flutter run --dart-define=TICKS_PER_SECOND_PER_STOCK=10`.

**Tests**

```bash
flutter test
```

---

## Architecture

The app uses clean architecture, organised **by feature**. Each feature has `domain`, `data` and `presentation` layers. Dependencies point inward:

- `presentation` depends on `domain`.
- `data` implements interfaces declared in `domain`.
- `domain` has no Flutter widgets, no plugins and no JSON.

```
lib/
├── main.dart
├── app/                      # composition root, theme, navigation, shell
│   ├── di/                   # AppDependencies (wiring) + AppScope (InheritedWidget)
│   ├── navigation/           # AppNavigator.openTicket(...)
│   ├── theme/
│   └── home_shell.dart       # bottom nav, IndexedStack
├── core/
│   ├── money/                # Money (int paise), Percent (basis points), rounding
│   ├── storage/              # KeyValueStore port + SharedPreferences / in-memory adapters
│   ├── config/feed_config.dart
│   └── widgets/
└── features/
    ├── market/               # Feature 2: mock feed, QuoteHub, Markets screen
    ├── watchlist/            # Feature 1
    ├── trading/              # Feature 3: quantity parser, validator, PlaceMarketOrder use case, ticket UI
    └── portfolio/            # Feature 4: Account (wallet + holdings + orders), valuation, Holdings UI
```

State management uses plain Flutter (`ChangeNotifier`, `ValueNotifier` and `InheritedWidget`), with no third-party framework. That keeps the realtime path explicit and easy to reason about.

### Realtime pipeline

```
MockMarketFeed ──Stream<Quote>──▶ QuoteHub ──ValueNotifier<Quote> per symbol──▶ row cells
  (data layer)                    (coalesces to 1 publish / frame)
```

- **One source of truth.** `MarketRepository`, backed by `MockMarketFeed`, is the only thing that produces prices. The ticket, watchlists, markets and holdings all read from it.
- **One notifier per symbol, shared by the whole app.** Every widget that shows RELIANCE listens to the same `ValueNotifier`. Because of this:
  - Two watchlists that contain the same stock always show identical prices.
  - Rows bind **by symbol, not by index**, so reordering a list can never put one stock's tick on another stock's row.
  - A removed row is disposed and its listener detached, so it stops receiving updates.
- **Frame coalescing.** Ticks are buffered, and the latest tick per symbol wins. They are published once per frame through `SchedulerBinding.scheduleFrameCallback`. Even at 100+ ticks/s, each cell rebuilds at most once per frame.
- **Minimal rebuilds.** Lists are built once. Only the small price subtree inside each row (`LiveQuoteBuilder`) rebuilds, and each row sits in a `RepaintBoundary` so a flash repaints only that row.
- **Never stale.** The notifiers keep updating whether or not a screen is visible. When you come back to a tab or screen, it shows the current price straight away.
- **Live sorting without full rebuilds.** `HoldingsViewController` recomputes the sort order on each batch of ticks, but notifies the list only when the order actually changes, for example when a row crosses from loss to gain. Ordinary ticks update only the numbers inside each row.

### Money and decimals

- All money is an `int` number of **paise** (`Money`). The app never uses `double` for prices, balances or P&L.
- Order value is `ltp × qty`, which is integer multiplication and therefore exact.
- A holding stores its exact **total cost**, not an average price, so repeated buys never accumulate rounding error. The average price is derived only for display, rounded half-up to the paisa.
- On a partial sell, the remaining cost is pro-rated, so the average price stays the same. Realized P&L uses the exact cost that was removed.
- Percentages are integer **basis points**.
- The portfolio summary is computed from the same values as the individual rows, so the total always equals the sum of the rows exactly.
- Mock prices stay on the NSE ₹0.05 tick grid.

### Orders: correctness and edge cases

- **Live validation.** The ticket re-validates on every tick. An "Insufficient balance" error can appear or disappear as the price moves.
- **Validation at submit.** On submit, `PlaceMarketOrder` takes the price at that instant and validates again against it.
- **No double-spending.** Calls are **serialized**, so two rapid submits cannot both spend the same balance. A test covers this.
- **Quantity input.** Empty, non-numeric, negative, zero, fractional and oversized quantities are each rejected with their own message. `5.0` is accepted as 5.
- **Atomic saves.** Wallet, holdings and order history are saved as **one record**. The record is written to disk before the in-memory state changes, so a failed write leaves nothing half-applied.
- **Selling down to zero.** When a sell brings a holding to zero, the holding is removed.
- **Corrupt storage.** If stored data can't be read, the app starts fresh instead of crashing.
- **Unknown symbols.** Stored watchlist entries and holdings for symbols that no longer exist are dropped.

### Testing

The tests in `test/` cover:

- Money math, Indian number formatting and rounding.
- The quantity parser.
- Buy/sell flows, average price, realized P&L, balance and holdings checks, concurrent submits, restart and corrupt data.
- `QuoteHub` coalescing, including that untouched symbols are not notified.
- That the feed stays on the price grid, and tick-rate clamping.
- Watchlist CRUD, reorder index rules and restoring after a restart.
- Holdings re-sorting as rows cross from loss to gain, and that the summary equals the sum of the rows.

---

## Stocks

The starting prices are the previous-close prices in `features/market/data/datasources/stock_catalog.dart`:

RELIANCE ₹1,452.30 · TCS ₹3,215.75 · INFY ₹1,588.40 · HDFCBANK ₹1,001.85 · ICICIBANK ₹1,386.20 · SBIN ₹968.55 · ITC ₹405.10 · LT ₹3,998.65 · BHARTIARTL ₹2,087.45 · AXISBANK ₹1,264.90

The starting wallet balance is **₹10,00,000.00**.
