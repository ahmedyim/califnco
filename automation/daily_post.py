"""
Dynamic product post:
1. Picks unposted products from products.csv (POSTS_PER_RUN per run, in order or at random)
2. Writes an AI caption with hashtags (Groq)
3. Generates a product image (Pollinations.ai, no key needed)
4. Saves image and caption to output/
5. Uploads the image to ImgBB for a public URL
6. Saves the post to Firestore collection 'dailyPosts' (FIREBASE_SYNC=1)
7. Posts the image and caption to WhatsApp Status via WAHA (WHATSAPP_STATUS=1)
8. Publishes to Instagram via the Graph API (only when DRY_RUN=0)
9. Marks each product as posted only after all enabled steps succeed
"""

import base64
import csv
import datetime
import logging
import os
import random
import sys
import time
import urllib.parse
from pathlib import Path

import firebase_admin
import requests
from dotenv import load_dotenv
from firebase_admin import credentials
from firebase_admin import firestore as fb_firestore

BASE = Path(__file__).resolve().parent
load_dotenv(BASE / ".env")

GROQ_API_KEY = os.getenv("GROQ_API_KEY", "")
GROQ_MODEL = os.getenv("GROQ_MODEL", "openai/gpt-oss-20b")
IMGBB_KEY = os.getenv("IMGBB_KEY", "")
IG_USER_ID = os.getenv("IG_USER_ID", "")
IG_TOKEN = os.getenv("IG_ACCESS_TOKEN", "")
DRY_RUN = os.getenv("DRY_RUN", "1") == "1"
FIREBASE_SYNC = os.getenv("FIREBASE_SYNC", "1") == "1"

WAHA_URL = os.getenv("WAHA_URL", "http://localhost:3000").rstrip("/")
WAHA_SESSION = os.getenv("WAHA_SESSION", "default")
WAHA_API_KEY = os.getenv("WAHA_API_KEY", "")
WHATSAPP_STATUS = os.getenv("WHATSAPP_STATUS", "0") == "1"

POSTS_PER_RUN = int(os.getenv("POSTS_PER_RUN", "1"))
POST_MODE = os.getenv("POST_MODE", "next").strip().lower()

GRAPH = "https://graph.facebook.com/v21.0"
CSV_PATH = BASE / "products.csv"
OUTPUT_DIR = BASE / "output"
LOG_PATH = BASE / "post_log.txt"
SERVICE_ACCOUNT = BASE / "serviceAccount.json"

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
    handlers=[logging.FileHandler(LOG_PATH, encoding="utf-8"), logging.StreamHandler()],
)
log = logging.getLogger("daily_post")


def get_db():
    """Returns the shared Firestore client. Firebase starts only once per process."""
    if not firebase_admin._apps:
        if not SERVICE_ACCOUNT.exists():
            raise SystemExit("Missing automation/serviceAccount.json")
        firebase_admin.initialize_app(credentials.Certificate(str(SERVICE_ACCOUNT)))
    return fb_firestore.client()

def load_products():
    # restval="" fills any missing trailing columns with "" instead of None
    with CSV_PATH.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f, restval="")
        return list(reader), reader.fieldnames


def save_products(rows, fieldnames):
    with CSV_PATH.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)


def pick_products(rows, count):
    """Returns up to `count` unposted products, in CSV order or at random."""
    pending = [r for r in rows if not (r.get("posted") or "").strip()]
    if POST_MODE == "random":
        random.shuffle(pending)
    return pending[:count]


def make_caption(p):
    prompt = (
        "Write one friendly Instagram caption for this water purifier product.\n"
        f"Name: {p['name']}\nCategory: {p['category']}\n"
        f"Capacity: {p['capacity']}\nPrice: Rs {p['price']}\n"
        "Keep it under 120 words. End with 8 relevant hashtags on one line. "
        "Return only the caption text."
    )
    r = requests.post(
        "https://api.groq.com/openai/v1/chat/completions",
        headers={"Authorization": f"Bearer {GROQ_API_KEY}"},
        json={
            "model": GROQ_MODEL,
            "messages": [{"role": "user", "content": prompt}],
            "temperature": 0.7,
        },
        timeout=60,
    )
    r.raise_for_status()
    return r.json()["choices"][0]["message"]["content"].strip()


def make_image(p):
    prompt = (
        f"Realistic professional product photo of a {p['name']} water purifier, "
        "white background, soft studio lighting, no text, no logos"
    )
    url = (
        "https://image.pollinations.ai/prompt/"
        + urllib.parse.quote(prompt)
        + "?width=1080&height=1080&nologo=true"
    )
    r = requests.get(url, timeout=180)
    r.raise_for_status()
    return r.content


def upload_imgbb(image_bytes):
    r = requests.post(
        "https://api.imgbb.com/1/upload",
        params={"key": IMGBB_KEY},
        data={"image": base64.b64encode(image_bytes).decode("ascii")},
        timeout=90,
    )
    r.raise_for_status()
    return r.json()["data"]["url"]


def save_daily_post(product, caption, image_url):
    """Writes one document per product per day to Firestore 'dailyPosts'."""
    today = datetime.date.today().isoformat()
    doc_id = f"{today}_{product['id']}"
    get_db().collection("dailyPosts").document(doc_id).set(
        {
            "productId": product["id"],
            "name": product["name"],
            "category": product["category"],
            "price": int(product["price"]),
            "caption": caption,
            "imageUrl": image_url,
            "date": today,
            "createdAt": fb_firestore.SERVER_TIMESTAMP,
        }
    )
    return doc_id


def post_whatsapp_status(image_url, caption):
    """Posts the image and caption to WhatsApp Status through WAHA."""
    headers = {"Content-Type": "application/json"}
    if WAHA_API_KEY:
        headers["X-Api-Key"] = WAHA_API_KEY

    r = requests.post(
        f"{WAHA_URL}/api/{WAHA_SESSION}/status/image",
        headers=headers,
        json={
            "session": WAHA_SESSION,
            "file": {
                "url": image_url,
                "mimetype": "image/png",
                "filename": "product.png",
            },
            "caption": caption,
        },
        timeout=60,
    )
    r.raise_for_status()
    return r.json()


def post_instagram(image_url, caption):
    c = requests.post(
        f"{GRAPH}/{IG_USER_ID}/media",
        data={"image_url": image_url, "caption": caption, "access_token": IG_TOKEN},
        timeout=60,
    )
    c.raise_for_status()
    creation_id = c.json()["id"]

    # Instagram needs a moment to process the container
    time.sleep(10)

    p = requests.post(
        f"{GRAPH}/{IG_USER_ID}/media_publish",
        data={"creation_id": creation_id, "access_token": IG_TOKEN},
        timeout=60,
    )
    p.raise_for_status()
    return p.json()["id"]


def check_config():
    missing = [
        name
        for name, value in {
            "GROQ_API_KEY": GROQ_API_KEY,
            "IMGBB_KEY": IMGBB_KEY,
        }.items()
        if not value
    ]
    if not DRY_RUN:
        missing += [
            name
            for name, value in {
                "IG_USER_ID": IG_USER_ID,
                "IG_ACCESS_TOKEN": IG_TOKEN,
            }.items()
            if not value
        ]
    if WHATSAPP_STATUS and not WAHA_URL:
        missing.append("WAHA_URL")
    if missing:
        raise SystemExit(f"Missing values in automation/.env: {', '.join(missing)}")


def publish_product(product, rows, fieldnames):
    """Generates, saves, and publishes one product. Marks it posted only on success."""
    log.info("Posting %s (%s)", product["name"], product["id"])

    caption = make_caption(product)
    image = make_image(product)
    log.info("Caption and image generated")

    OUTPUT_DIR.mkdir(exist_ok=True)
    (OUTPUT_DIR / f"{product['id']}.png").write_bytes(image)
    (OUTPUT_DIR / f"{product['id']}.txt").write_text(caption, encoding="utf-8")
    log.info("Saved image and caption to output/%s", product["id"])

    image_url = upload_imgbb(image)
    log.info("Image hosted at: %s", image_url)

    if FIREBASE_SYNC:
        doc_id = save_daily_post(product, caption, image_url)
        log.info("Saved to Firestore dailyPosts/%s", doc_id)

    # WhatsApp runs before Instagram, so a failed WAHA call never leaves
    # Instagram already posted while the product stays unmarked.
    if WHATSAPP_STATUS:
        post_whatsapp_status(image_url, caption)
        log.info("Posted to WhatsApp Status via WAHA")

    if not DRY_RUN:
        media_id = post_instagram(image_url, caption)
        log.info("Published to Instagram. Media ID: %s", media_id)

    if FIREBASE_SYNC or not DRY_RUN:
        product["posted"] = datetime.date.today().isoformat()
        save_products(rows, fieldnames)
        log.info("Marked %s as posted", product["id"])
    else:
        log.info("DRY RUN with FIREBASE_SYNC=0: product left unmarked for testing")



def run_daily_post():
    """Publishes the next POSTS_PER_RUN unposted products. Called by app.py."""
    check_config()
    rows, fieldnames = load_products()

    today = datetime.date.today().isoformat()
    if any((r.get("posted") or "") == today for r in rows):
        log.info("Already posted today (%s). Skipping.", today)
        return

    batch = pick_products(rows, POSTS_PER_RUN)
    if not batch:
        log.info("No unposted products left. Add rows to products.csv.")
        return

    log.info("Running %d post(s), mode=%s", len(batch), POST_MODE)
    for product in batch:
        try:
            publish_product(product, rows, fieldnames)
        except requests.HTTPError as e:
            log.error(
                "API error for %s: %s %s",
                product["id"],
                e.response.status_code,
                e.response.text[:500],
            )
        except Exception:
            log.exception("Failed for %s", product["id"])


if __name__ == "__main__":
    try:
        run_daily_post()
    except Exception:
        log.exception("Daily post failed")
        sys.exit(1)
