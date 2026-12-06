# Califnco: Water Purifier E-Commerce Platform

Califnco is a cross-platform e-commerce app for water purifiers, dispensers, pumps, filters, and spares. One Firebase backend serves three groups: **customers**, **dealers** (wholesale buyers), and **admins** (operations). A Python FastAPI service runs in the background, listening for changes and sending notifications, and it also publishes one product a day to Instagram and WhatsApp Status.

---

## 1. Purpose

Water purifier businesses sell to two kinds of buyers: households who want a quick, reliable purchase, and dealers who buy in bulk at wholesale prices. Califnco gives each group the right experience.

| Role | What they do | Why it helps |
|---|---|---|
| **Customer** | Browse the catalog, place orders, track status, book a service, read notifications | Shop and get service from a phone |
| **Dealer** | Log in after approval, buy at wholesale prices, get a bulk discount, read notifications | Lower cost and volume discounts for resellers |
| **Admin** | View live orders and customers, approve dealers, update status, manage service tickets | One place to run daily operations |

The automation keeps the business current without manual work. The FastAPI service watches the database and tells users when something changes, and it publishes the daily product post on a schedule.

---

## 2. Features

**Customer and dealer app (Flutter)**
- Email and password sign-up and login, with forgot-password and a phone-number uniqueness check
- Role-based routing: customer, dealer, and pending dealer screens
- Product catalog with search, category filters, and product detail
- Cart and checkout with Razorpay (test mode), and a live order tracker
- Dealer wholesale pricing with a 5% bulk discount at 10 or more units
- Service booking, with a "My services" timeline (Received, In progress, Completed)
- Saved delivery location chosen on a map (OpenStreetMap, Geoapify search)
- **Notifications:** a header bell with an unread badge, an inbox page, a launcher icon badge, and push notifications (Firebase Cloud Messaging)
- Account summary card that hides amounts by default, dark mode, and a splash screen

**Admin panel (Flutter web, hosted on Vercel)**
- Dashboard with counts for orders, revenue, dealers, and service tickets
- Live orders list with search and filters, plus an order detail page with customer, items, payment, and status timeline
- Customers list with search, edit details, and suspend or reactivate accounts
- Dealer approve and reject
- Service desk with ticket status updates
- Responsive layout: sidebar on wide screens, bottom bar on phones

**Automation service (Python FastAPI)**
- **Listens for changes:** watches Firestore for new orders, order status changes, service requests, service updates, and dealer approvals, then sends a notification
- **Notifies on every channel:** saves each message to the user's inbox, sends an FCM push, and sends an email through EmailJS
- **Manual messages:** any document added to the `notifications` collection is delivered to its user
- **Scheduled daily post:** picks the next product, generates an AI caption (Groq) and image (Pollinations), and publishes to Firestore, WhatsApp Status (WAHA), and Instagram (Graph API)
- **Per-channel status:** each channel records its own result, so a failure in one never blocks the others, and only failed channels are retried
- **Control endpoints:** `/health`, `/status`, and `/run-now`

---

## 3. Technology

| Area | Tools |
|---|---|
| Mobile and web app | Flutter (Dart), Material 3 |
| Authentication and data | Firebase Authentication, Cloud Firestore |
| Push notifications | Firebase Cloud Messaging, flutter_local_notifications, app_badge_plus |
| Maps | flutter_map (OpenStreetMap), Geoapify geocoding |
| Payments | Razorpay (test mode) |
| Automation service | Python 3, FastAPI, Uvicorn, APScheduler, firebase-admin |
| AI | Groq (captions), Pollinations.ai (images) |
| Image hosting | ImgBB |
| Instagram | Meta Graph API |
| WhatsApp Status | WAHA (open source, Docker) |
| Email | EmailJS |
| Admin hosting | Vercel (Flutter web build) |

---

## 4. Project structure

```
califnco-water-app/
├── lib/                                   Flutter app source
│   ├── main.dart                          Customer app entry point
│   ├── main_admin.dart                    Admin web entry point
│   ├── address_map_picker.dart            Map picker for delivery location
│   ├── core/
│   │   ├── theme/                         Colors, light and dark themes
│   │   └── utils/                         Money, profile helpers, app badge
│   ├── data/
│   │   ├── models/                        Product model
│   │   └── seed/                          Sample product catalog
│   ├── services/
│   │   ├── auth_service.dart              Login, sign-up, roles, profile
│   │   ├── cart_service.dart              Cart, retail and wholesale pricing
│   │   ├── order_service.dart             Saves orders to Firestore
│   │   ├── payment_service.dart           Razorpay checkout
│   │   └── notification_service.dart      FCM token and foreground banners
│   └── features/
│       ├── auth/                          Splash, login, sign-up, auth gate
│       ├── home/                          Home, summary card, daily post card
│       ├── shop/                          Catalog and product detail
│       ├── cart/                          Cart and checkout
│       ├── orders/                        Order list and tracker
│       ├── service/                       Booking and My services
│       ├── notifications/                 Header bell and inbox page
│       ├── profile/                       Profile, saved location, dark mode
│       ├── dealer/                        Dealer shell, catalog, dashboard
│       └── admin/                         Dashboard, orders, customers, dealers, service
├── assets/images/                         Logo and splash image
├── android/                               Android project
├── automation/                            Python automation service
│   ├── app.py                             FastAPI app: scheduler, /health, /status, /run-now
│   ├── notification.py                    Watches Firestore, saves inbox, sends push and email
│   ├── daily_post.py                      Daily product post on all channels
│   ├── products.csv                       Product list and per-channel status
│   ├── .env.example                       Template for your settings
│   └── output/                            Generated images and captions
├── docker-compose.yml                     WAHA service
└── pubspec.yaml                           Flutter dependencies
```

Files that hold secrets are never committed: `automation/.env`, `automation/serviceAccount.json`, and `android/key.properties`.

---

## 5. Setup

### Prerequisites

- Flutter SDK (stable), Android Studio with the Android SDK, and JDK 17
- Python 3.11 or newer
- Docker Desktop (for WAHA)
- A Firebase project with Authentication (Email/Password), Firestore, and Cloud Messaging
- Accounts for Groq, ImgBB, EmailJS, Razorpay (test mode), Geoapify, and Meta (Instagram)

### Firebase

1. Run `flutterfire configure` in the project root. This creates `lib/firebase_options.dart`.
2. Place `google-services.json` in `android/app/`.
3. In **Project settings → Service accounts**, generate a private key and save it as `automation/serviceAccount.json`.
4. Publish the Firestore rules from the console. They cover users, products, orders, service tickets, phone numbers, daily posts, notifications, and each user's inbox.

### Flutter app

```bash
flutter pub get
flutter run --dart-define=RAZORPAY_KEY_ID=rzp_test_xxxxxxxx --dart-define=GEOAPIFY_API_KEY=your_key
flutter build apk --release --dart-define=RAZORPAY_KEY_ID=rzp_test_xxxxxxxx --dart-define=GEOAPIFY_API_KEY=your_key
flutter build web -t lib/main_admin.dart --release
```

The Razorpay Key ID and Geoapify key are passed at build time, so they never sit in the source code. Only the Key ID is used in the app. The Key Secret never goes into the app.

### Admin panel on Vercel

```bash
flutter build web -t lib/main_admin.dart --release
cd build/web
vercel --prod
```

Then add the Vercel domain under **Firebase → Authentication → Settings → Authorized domains**.

### Automation setup

```bash
cd automation
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```

Fill in `.env` as described in section 6. Always run the commands with the venv active, so the packages are found.

---

## 6. Configuration (`automation/.env`)

Create `automation/.env` from `.env.example`. Each setting goes on its own line, with no spaces around `=` and no quotes. Set each key once, because duplicate keys make the wrong value load.

```dotenv
# Groq (captions)
GROQ_API_KEY=your_groq_key
GROQ_MODEL=openai/gpt-oss-20b

# ImgBB (image hosting)
IMGBB_KEY=your_imgbb_key

# Instagram (Graph API)
IG_USER_ID=your_instagram_business_account_id
IG_ACCESS_TOKEN=your_instagram_access_token

# 1 = generate only, skip Instagram. 0 = publish to Instagram.
DRY_RUN=1

# Product selection
POSTS_PER_RUN=1
POST_MODE=next            # next (CSV order) or random

# Firebase
FIREBASE_SYNC=1

# WhatsApp Status via WAHA
WHATSAPP_STATUS=1
WAHA_URL=http://localhost:3000
WAHA_SESSION=default
WAHA_API_KEY=your_waha_api_key

# EmailJS (notifications)
EMAILJS_SERVICE_ID=your_service_id
EMAILJS_TEMPLATE_ID=your_template_id
EMAILJS_PUBLIC_KEY=your_public_key
EMAILJS_PRIVATE_KEY=your_private_key

# Schedule for the daily post
SCHEDULE_MODE=daily           # daily | interval | cron
SCHEDULE_TZ=Africa/Addis_Ababa
SCHEDULE_TIME=09:00           # used when SCHEDULE_MODE=daily
SCHEDULE_EVERY_MINUTES=       # used when SCHEDULE_MODE=interval (fill one)
SCHEDULE_EVERY_HOURS=
SCHEDULE_EVERY_DAYS=
SCHEDULE_CRON=                # used when SCHEDULE_MODE=cron, e.g. 0 9 * * 1-5
```

Set `SCHEDULE_TZ` to your local time zone. For Ethiopia, use `Africa/Addis_Ababa`, which is UTC+3. Indian Standard Time is UTC+5:30, so a 09:00 IST time arrives at 06:30 in Ethiopia.

---

## 7. The automation service (FastAPI)

`app.py` is a single FastAPI process that runs everything in the background. Start it from the `automation` folder:

```bash
cd automation
.venv\Scripts\activate
uvicorn app:app --port 8000
```

Don't use `--reload`, because it starts two copies of the service, and each one would post and notify.

### What starts with the service

1. **Notification listeners.** `notification.py` attaches a listener to each watched collection. On startup it records the current state without sending anything, so existing data doesn't trigger messages.
2. **The scheduler.** The daily product post runs on the schedule in `.env`. A missed run (for example, when the PC was asleep) runs once when the service is back, within one hour.

### Endpoints

| Endpoint | Purpose |
|---|---|
| `GET /health` | Shows the number of listeners, whether the scheduler is running, and the next post time |
| `GET /status` | Shows the schedule, the last run, and the post settings (no secrets) |
| `POST /run-now` | Starts the product post in the background and returns right away. Check progress with `/status` |

The interactive API page is at `http://localhost:8000/docs`.

### Safety

- A lock stops the scheduled run and a manual `/run-now` from running at the same time.
- Each run stops once the day's limit (`POSTS_PER_RUN`) is reached, so a restart can't post twice.

---

## 8. Notifications

Notifications reach the user in three places, and each one is independent.

### How a notification is created

`notification.py` watches these events:

| Event | Customer or dealer receives |
|---|---|
| New order | "Order placed" |
| Order status change | "Order update" (placed, packed, shipped, delivered) |
| New service request | "Service request received" |
| Service status change | "Service update" (new, in progress, done) |
| Dealer approved or rejected | "Dealer account" |
| Document added to `notifications` | Your title and body |

The messages live in the `RULES` list in `notification.py`. To add a notification, copy one entry and change the collection, the field to watch, and the text. No other code changes are needed.

### Delivery order

For each message, the service:

1. Saves it to the user's inbox at `users/{uid}/notifications`, so it's kept even if the next steps fail.
2. Sends an FCM push to the user's phone, if the phone has saved a token.
3. Sends an email through EmailJS, if the user has an email address.

### In the app

- **Bell with badge:** the header shows a red count of unread notifications. The count is a live Firestore query, so it updates without a refresh.
- **Inbox page:** opens from the bell, lists messages newest first, and marks them read on tap or with **Mark all read**.
- **Launcher badge:** the number is also set on the app icon (on launchers that support it), using the same unread count.

Customers and dealers both have the bell in their header.

### Requirements

- Log in on the phone at least once, so the FCM token is saved.
- Keep the FastAPI service running. Notifications are sent only while it runs.
- Set the EmailJS values in `.env`.

---

## 9. The daily product post

Each scheduled run publishes the next unposted products from `products.csv`.

### What one product goes through

1. **Content:** the caption is written by Groq, and the image is generated by Pollinations.
2. **Hosting:** the image is uploaded to ImgBB for a public link.
3. **Channels run at the same time:**
   - **Firestore:** saved to `dailyPosts`, which the customer's "Product of the day" card reads.
   - **WhatsApp Status:** sent through WAHA, if enabled.
   - **Instagram:** published through the Graph API, if `DRY_RUN=0`.
4. **Per-channel status:** each channel's result (`ok` or the error) is saved in `products.csv`.
5. **Completion:** the product is marked posted only when every enabled channel is `ok`.

A failed channel doesn't block the others. On the next run, only the failed channels are retried, so Instagram is never posted twice.

### Adding products

Add a row to `products.csv` with `posted` left empty. The next run includes it.

### Testing

Keep `DRY_RUN=1` and call `POST /run-now`. Check `/status` for `last_run.status`, and the `output/` folder for the image and caption. Set `DRY_RUN=0` only when you're ready to publish to Instagram.

---

## 10. WhatsApp Status with WAHA

WAHA is an open-source WhatsApp API that runs in Docker on your PC. Use a **secondary** phone number.

### docker-compose.yml

```yaml
services:
  waha:
    image: devlikeapro/waha
    container_name: califnco-waha
    restart: unless-stopped
    ports:
      - "3000:3000"
    environment:
      - WHATSAPP_DEFAULT_ENGINE=WEBJS
      - WAHA_API_KEY=your_waha_api_key
      - WAHA_DASHBOARD_USERNAME=admin
      - WAHA_DASHBOARD_PASSWORD=your_dashboard_password
      - WHATSAPP_SWAGGER_USERNAME=admin
      - WHATSAPP_SWAGGER_PASSWORD=your_dashboard_password
    volumes:
      - waha_sessions:/app/.sessions

volumes:
  waha_sessions:
```

The `WAHA_API_KEY` must match the value in `automation/.env`. The dashboard and Swagger passwords are only for logging in through the browser.

### Start and connect

1. Start WAHA:

```bash
docker compose up -d waha
```

2. Open **http://localhost:3000/dashboard**, log in, create a session named `default`, and start it.
3. Scan the QR code with the secondary phone (**WhatsApp → Linked devices → Link a device**).
4. Wait for the session to show **WORKING**.

If you use a different session name, set `WAHA_SESSION` to that exact name.

---

## 11. Instagram setup

Instagram posting needs:

1. A **Professional** Instagram account linked to a **Facebook Page**.
2. A Meta developer app with the Instagram use case added.
3. The Instagram Business Account ID (`IG_USER_ID`).
4. An access token (`IG_ACCESS_TOKEN`) with `instagram_basic` and `instagram_content_publish`.

**Finding the Instagram ID:** in the Graph API Explorer (developers.facebook.com/tools/explorer), select your app, generate a token, and run:

```
me/accounts?fields=name,instagram_business_account
```

Copy the `id` under `instagram_business_account` for your Page.

**Tokens:** Explorer tokens expire within about an hour. For daily use, create a long-lived token (about 60 days) and update `IG_ACCESS_TOKEN` before it expires.

---

## 12. How it works together

```
Customer / Dealer app (Flutter) ──► Firestore: orders, serviceTickets, users
                                          │
Admin panel (Flutter web, Vercel) ────────┤
                                          │
FastAPI service (automation/app.py)  ◄────┘
  ├── notification.py  watches Firestore ──► inbox + FCM push + EmailJS email
  └── daily_post.py    scheduled post     ──► Groq + Pollinations ──► ImgBB
                                                   ├──► Firestore (dailyPosts)
                                                   ├──► WAHA (WhatsApp Status)
                                                   └──► Instagram (Graph API)

Customer app reads users/{uid}/notifications ──► header bell and inbox
```

---

## 13. Security

- Never commit `.env`, `serviceAccount.json`, or `android/key.properties`. Keep them in `.gitignore`.
- Razorpay: only the Key ID (`rzp_test_...`) goes in the app. The Key Secret stays on the server.
- Firestore rules limit each role. Customers read only their own orders, tickets, and inbox. Customers can update only their address, coordinates, and token. Only admins change status, approvals, or products.
- The inbox is written only by the service (admin SDK). The app can read and mark messages read, but not create them.
- Rotate any key that appears in chat, screenshots, or commits.

---

## 14. Known limitations

- The automation service runs on a PC, so notifications and the daily post stop when it's off.
- Payments are test mode only, and payment verification with the Key Secret isn't done on a server yet.
- WAHA uses an unofficial WhatsApp Web connection, so use a secondary number.
- Instagram tokens expire and must be renewed.
- The Meta app is in development mode, so Instagram access is limited to accounts added as testers.
- Launcher badge counts depend on the phone's launcher. Some launchers show no number.

---

## 15. License

For educational and assessment use.
