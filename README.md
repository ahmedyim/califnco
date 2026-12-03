# Califnco: Water Purifier E-Commerce Platform

Califnco is a cross-platform e-commerce app for water purifiers, dispensers, pumps, filters, and spares. It serves three groups from one Firebase backend: **customers**, **dealers** (wholesale buyers), and **admins** (operations). An automation layer posts one product a day to Instagram and WhatsApp Status, and sends notifications when orders and service requests change.

---

## 1. Purpose

Water purifier businesses sell to two kinds of buyers: households who want a quick, reliable purchase, and dealers who buy in bulk at wholesale prices. Califnco gives each group the right experience.

| Role | What they do | Why it helps |
|---|---|---|
| **Customer** | Browse the catalog, place orders, track status, book a service | Shop and book service from a phone |
| **Dealer** | Log in after approval, buy at wholesale prices, get a bulk discount | Lower cost and volume discounts for resellers |
| **Admin** | View live orders, approve dealers, update order status, manage service tickets | One place to run daily operations |

The automation keeps the business visible without manual work: one product is published each day, and customers and dealers get updates on their orders and requests.

---

## 2. Features

**Customer app**
- Email and password sign-up, login, and forgot-password
- Product catalog with search, category filters, and product detail
- Cart and checkout with Razorpay (test mode), and an order tracker
- Service booking from the Home screen
- Account summary card that hides amounts by default
- Push notifications (Firebase Cloud Messaging) and email updates
- Dark mode, animated product images, and a splash screen

**Dealer app**
- Approval-gated login (pending accounts see a waiting screen)
- Wholesale catalog with a 5% bulk discount at 10 or more units
- Own orders and purchase summary

**Admin panel (web)**
- Dashboard with counts for orders, revenue, dealers, and service tickets
- Live orders list with status updates
- Dealer approve and reject
- Service desk with ticket status
- Search and filters on each list

**Automation**
- Daily product post: AI caption (Groq), AI image (Pollinations), image hosting (ImgBB), Firestore record, WhatsApp Status (WAHA), and Instagram (Graph API)
- Order and service notifications by push and email, plus a manual notifications queue

---

## 3. Technology

| Area | Tools |
|---|---|
| Mobile and web app | Flutter (Dart), Material 3 |
| Authentication and data | Firebase Authentication, Cloud Firestore |
| Push notifications | Firebase Cloud Messaging, flutter_local_notifications |
| Payments | Razorpay (test mode) |
| Admin hosting | Vercel (Flutter web build) |
| Daily automation | Python 3, requests, firebase-admin, python-dotenv |
| AI | Groq (captions), Pollinations.ai (images) |
| Image hosting | ImgBB |
| Instagram | Meta Graph API |
| WhatsApp Status | WAHA (open source, Docker) |
| Email | EmailJS |
| Local services | Docker Compose (WAHA) |

---

## 4. Project structure

```
califnco-water-app/
├── lib/                               Flutter app source
│   ├── main.dart                      Customer app entry point
│   ├── main_admin.dart                Admin web entry point
│   ├── core/
│   │   ├── theme/                     Colors, light and dark themes
│   │   └── utils/                     Money formatting
│   ├── data/
│   │   ├── models/                    Product model
│   │   └── seed/                      Sample product catalog
│   ├── services/
│   │   ├── auth_service.dart          Login, roles, profile
│   │   ├── cart_service.dart          Cart, retail and wholesale pricing
│   │   ├── order_service.dart         Saves orders to Firestore
│   │   ├── payment_service.dart       Razorpay test checkout
│   │   └── notification_service.dart  FCM token and banners
│   └── features/
│       ├── auth/                      Splash, login, sign-up, auth gate
│       ├── home/                      Home, summary card, daily post card
│       ├── shop/                      Catalog and product detail
│       ├── cart/                      Cart and checkout
│       ├── orders/                    Order list and tracker
│       ├── service/                   Service booking
│       ├── profile/                   Profile, dark mode, sign out
│       ├── dealer/                    Dealer shell, catalog, dashboard
│       └── admin/                     Admin dashboard, orders, dealers, service
├── assets/
│   └── images/                        Logo and splash image
├── android/                           Android project
├── automation/                        Python automation
│   ├── daily_post.py                  Daily product post
│   ├── order_notify.py                Order and service notifications
│   ├── products.csv                   Product list
│   ├── .env.example                   Template for your settings
│   └── output/                        Generated images and captions
├── docker-compose.yml                 WAHA service
├── pubspec.yaml                       Flutter dependencies
└── README.md
```

Files that hold secrets are never committed: `automation/.env`, `automation/serviceAccount.json`, and `android/key.properties`.

---

## 5. Setup

### Prerequisites

- Flutter SDK (stable), Android Studio with the Android SDK, and JDK 17
- Python 3.11 or newer
- Docker Desktop (for WAHA)
- A Firebase project with Authentication (Email/Password) and Firestore enabled
- Accounts for Groq, ImgBB, EmailJS, Razorpay (test mode), and Meta (Instagram)

### Firebase

1. Run `flutterfire configure` in the project root. This creates `lib/firebase_options.dart`.
2. Place `google-services.json` in `android/app/`.
3. In **Project settings → Service accounts**, generate a private key and save it as `automation/serviceAccount.json`.
4. Publish the Firestore rules in the Firebase console.

### Flutter app

```bash
flutter pub get
flutter run                                           # customer app on an Android device
flutter run -d chrome -t lib/main_admin.dart          # admin panel locally
flutter build apk --release                           # installable APK
flutter build web -t lib/main_admin.dart --release    # admin web build
```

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
pip install -r requirements.txt
copy .env.example .env
```

Then fill in `.env` as described in section 6.

---

## 6. Configuration (`automation/.env`)

Create `automation/.env` from `.env.example`. Each setting goes on its own line, with no spaces around `=` and no quotes.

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

# EmailJS (order notifications)
EMAILJS_SERVICE_ID=your_service_id
EMAILJS_TEMPLATE_ID=your_template_id
EMAILJS_PUBLIC_KEY=your_public_key
EMAILJS_PRIVATE_KEY=your_private_key
```

Set `IG_USER_ID` only once. Duplicate keys in the file cause the wrong value to be read.

---

## 7. WhatsApp Status with WAHA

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

The `WAHA_API_KEY` here must match `WAHA_API_KEY` in `automation/.env`. The dashboard and Swagger passwords are only for logging in through the browser.

### Start and connect

1. Start WAHA:

```bash
docker compose up -d waha
```

2. Open **http://localhost:3000/dashboard**, log in, and create a session named `default`, then start it.
3. Scan the QR code with the secondary phone (**WhatsApp → Linked devices → Link a device**).
4. Wait for the session to show **WORKING**.

If you use a different session name, set `WAHA_SESSION` to that exact name.

---

## 8. Instagram setup

Instagram posting needs these in place:

1. A **Professional** Instagram account, linked to a **Facebook Page**.
2. A Meta developer app with the Instagram use case added.
3. The Instagram Business Account ID (`IG_USER_ID`).
4. An access token (`IG_ACCESS_TOKEN`) with `instagram_basic` and `instagram_content_publish`.

**Finding the Instagram ID:** in the Graph API Explorer (developers.facebook.com/tools/explorer), select your app, paste a token, and run:

```
me/accounts?fields=name,instagram_business_account
```

Copy the `id` under `instagram_business_account` for your Page.

**Tokens:** Explorer tokens expire within about an hour. For daily use, create a long-lived token (about 60 days) or a system-user token, and update `IG_ACCESS_TOKEN` before it expires.

---

## 9. Daily post

`daily_post.py` runs once and exits. Each run publishes `POSTS_PER_RUN` unposted products, in order or at random, depending on `POST_MODE`.

**Run it manually**

```bash
cd automation
py daily_post.py
```

**Run it every day (Windows Task Scheduler)**

```powershell
schtasks /create /tn "Califnco Daily Post" /tr "py D:\califnco-water-app\automation\daily_post.py" /sc daily /st 09:00
```

For the schedule to work, the PC must be on at the set time, Docker must be running if WhatsApp is enabled, and the Instagram token must still be valid.

**What one run does**

1. Picks the next unposted product from `products.csv`.
2. Writes the caption with Groq and generates the image.
3. Saves the files to `output/` and uploads the image to ImgBB.
4. Saves the post to Firestore (`dailyPosts`).
5. Posts to WhatsApp Status through WAHA, if enabled.
6. Publishes to Instagram, if `DRY_RUN=0`.
7. Marks the product as posted only after every enabled step succeeds.

**Adding products:** add a row to `products.csv` with `posted` left empty. The next run includes it.

**Testing:** keep `DRY_RUN=1`, run the script, and check `output/` and the WhatsApp Status. Set `DRY_RUN=0` only when you're ready to publish to Instagram.

---

## 10. Order notifications

`order_notify.py` watches Firestore and sends notifications when data changes. It runs continuously, so keep its window open, or start it at sign-in with Task Scheduler.

```powershell
cd automation
py order_notify.py
```

| Event | Customer or dealer receives |
|---|---|
| New order | "Order placed" |
| Order status change | "Order update" |
| New service request | "Service request received" |
| Service status change | "Service update" |
| Dealer approved or rejected | "Dealer account" |
| Document added to `notifications` | Your title and body |

Each message goes to the phone (push) and the email (EmailJS), when each is set up. Rules are in the `RULES` list in `order_notify.py`, so a new notification type needs one entry.

**Requirements**

- The customer or dealer has logged in on the phone at least once, so the FCM token is saved.
- The EmailJS values are set in `automation/.env`.

---

## 11. How it works together

```
Customer / Dealer app ──► Firestore (orders, service tickets, users)
                                 │
Admin panel (Vercel) ────────────┤
                                 │
order_notify.py ◄────────────────┘  push (FCM) + email (EmailJS)

daily_post.py ──► Groq + Pollinations ──► ImgBB ──► Firestore (dailyPosts)
                                              ├──► WAHA ──► WhatsApp Status
                                              └──► Instagram (Graph API)
```

---

## 12. Security

- Never commit `.env`, `serviceAccount.json`, or `android/key.properties`. Add them to `.gitignore`.
- Razorpay: only the Key ID (`rzp_test_...`) goes in the app. The Key Secret stays on the server.
- Firestore rules limit each role: customers see only their own orders, and only admins change status or approvals.
- Rotate any key that appears in chat, screenshots, or commits.

---

## 13. Known limitations

- The daily post runs only while the PC is on.
- WAHA uses an unofficial WhatsApp Web connection, so use a secondary number.
- Instagram tokens expire and must be renewed.
- Razorpay runs in test mode only.
- The Meta app is in development mode, so Instagram access is limited to accounts added as testers.

---

## 14. License

For educational and assessment use.
