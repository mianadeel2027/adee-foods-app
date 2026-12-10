# Adee Foods App

Flutter app (customer shop + staff Admin Panel) for https://www.adeefoods.com. It talks to the live API at `https://www.adeefoods.com/api/v1`.

- Customers: browse, cart, checkout (guest or login), orders, tracking, favourites.
- Staff (login with an ADMIN / MANAGER / SUPPORT account): Admin Panel button appears in Account. Dashboard, orders, products with photo upload, stock, categories, customers, messages.

## Build
Push to `main` (or run the workflow manually). GitHub Actions builds `AdeeFoods.apk` and attaches it to a Release.

Optional stable signing so new versions install over old ones: add repo secrets `KEYSTORE_BASE64` (base64 of your .jks, alias `adeefoods`) and `KEYSTORE_PASSWORD`. Without them each build uses a temporary key.
