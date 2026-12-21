# One Zero Three

Flutter application for mobile accessories and creator equipment.

## Architecture

The app uses feature-first folders under `lib/features`, with each feature
separating presentation, application state, domain, and data. `lib/app` composes
the app shell and GoRouter; `lib/core` contains configuration, localization,
and integrations; `lib/design_system` owns the theme and tokens; reusable UI
lives under `lib/shared`.

Implemented flows include splash, home, categories, category products, product
details, search, cart, checkout, order tracking, account, and favorites. The
catalog is isolated in `DemoCatalogRepository` and contains clearly marked
preview-only product details, prices, and stock states. Replace that source
with the store backend before using the app for sales.
No production product/partner images or official logo are included; image and
brand placeholders remain until approved store assets are supplied.

## Localization and fonts

Arabic is the default locale and English is supported. IBM Plex Sans Arabic and
Geist Sans fonts are bundled under `assets/fonts` and registered in
`pubspec.yaml`. Their SIL Open Font License notices are included alongside the
font files.

## Integrations

- WhatsApp uses the `WHATSAPP_NUMBER` Dart define; without it, the app reports
  that store contact is not configured.
- Checkout drafts are stored locally before WhatsApp is opened. No backend
  order creation, order tracking, or Google sign-in is configured.

## Development

- Flutter 3.50.2 / Dart 3.14.2
- `flutter analyze`
- `flutter test`
