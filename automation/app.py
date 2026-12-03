"""
Califnco automation service.

One process that:
- starts the order and service notification listeners (order_notify.py)
- runs the daily product post every day at 09:00 Asia/Kolkata (daily_post.py)
- exposes /health and /run-now for checking and testing

Run from the automation folder:
    uvicorn app:app --port 8000
"""

from contextlib import asynccontextmanager

from apscheduler.schedulers.background import BackgroundScheduler
from apscheduler.triggers.cron import CronTrigger
from fastapi import FastAPI

import daily_post
import notification

scheduler = BackgroundScheduler(timezone="Asia/Kolkata")
listeners = []


def scheduled_daily_post():
    """Called by the scheduler at 09:00 every day. Errors are logged, not raised."""
    try:
        daily_post.run_daily_post()
    except SystemExit as e:
        daily_post.log.error("Daily post skipped: %s", e)
    except Exception:
        daily_post.log.exception("Scheduled daily post failed")


@asynccontextmanager
async def lifespan(app: FastAPI):
    listeners.extend(notification.start_listeners())
    scheduler.add_job(
        scheduled_daily_post,
        CronTrigger(hour=9, minute=0),
        id="daily_post",
        replace_existing=True,
    )
    scheduler.start()
    yield
    scheduler.shutdown(wait=False)


app = FastAPI(title="Califnco automation", lifespan=lifespan)


@app.get("/health")
def health():
    return {
        "status": "ok",
        "listeners": len(listeners),
        "next_daily_post": str(scheduler.get_job("daily_post").next_run_time)
        if scheduler.get_job("daily_post")
        else None,
    }


@app.post("/run-now")
def run_now():
    """Runs the daily post immediately. Use DRY_RUN=1 while testing."""
    scheduled_daily_post()
    return {"status": "done"}