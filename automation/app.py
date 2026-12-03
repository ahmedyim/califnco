"""
Califnco automation service.

One process that:
- starts the order and service notification listeners (notification.py)
- runs the daily product post every day at 09:00 Asia/Kolkata (daily_post.py)
- tracks the last daily post run
- exposes /health, /status and /run-now for checking and testing

Run from the automation folder (do not use --reload, it starts two copies):
    uvicorn app:app --port 8000
"""

import logging
import threading
from contextlib import asynccontextmanager
from datetime import datetime

from apscheduler.schedulers.background import BackgroundScheduler
from apscheduler.triggers.cron import CronTrigger
from fastapi import FastAPI, HTTPException

import daily_post
import notification

log = logging.getLogger("app")

POST_JOB_ID = "daily_post"
POST_HOUR = 9
POST_MINUTE = 0

scheduler = BackgroundScheduler(timezone="Asia/Kolkata")
listeners = []

# Stops two daily posts from running at the same time (scheduler and /run-now).
post_lock = threading.Lock()

last_run = {
    "source": None,
    "started": None,
    "finished": None,
    "status": "never",  # never | running | ok | skipped | failed
    "error": None,
}


def _now():
    return datetime.now().isoformat(timespec="seconds")


def run_post_job(source):
    """Runs the daily post once. Returns True if it ran, False if skipped or busy."""
    if not post_lock.acquire(blocking=False):
        log.warning("Daily post already running. Request from %s ignored.", source)
        return False

    last_run.update(
        source=source, started=_now(), finished=None, status="running", error=None
    )
    try:
        daily_post.run_daily_post()
        last_run["status"] = "ok"
        return True
    except SystemExit as e:
        last_run.update(status="skipped", error=str(e))
        log.error("Daily post skipped: %s", e)
    except Exception as e:
        last_run.update(status="failed", error=str(e))
        log.exception("Daily post failed (%s)", source)
    finally:
        last_run["finished"] = _now()
        post_lock.release()
    return False


def scheduled_daily_post():
    """Called by the scheduler at 09:00 every day."""
    run_post_job("scheduler")


def next_post_time():
    job = scheduler.get_job(POST_JOB_ID)
    if job is None or job.next_run_time is None:
        return None
    return job.next_run_time.isoformat(timespec="seconds")


@asynccontextmanager
async def lifespan(app: FastAPI):
    listeners.extend(notification.start_listeners())

    scheduler.add_job(
        scheduled_daily_post,
        CronTrigger(hour=POST_HOUR, minute=POST_MINUTE),
        id=POST_JOB_ID,
        replace_existing=True,
        max_instances=1,        # never two copies of the job at once
        coalesce=True,          # missed runs (PC asleep) run once, not many times
        misfire_grace_time=3600,  # still run if the service is up within 1 hour late
    )
    scheduler.start()
    log.info(
        "Automation started: %d listeners, daily post at %02d:%02d Asia/Kolkata",
        len(listeners), POST_HOUR, POST_MINUTE,
    )
    yield
    scheduler.shutdown(wait=False)
    log.info("Automation stopped")


app = FastAPI(title="Califnco automation", lifespan=lifespan)


@app.get("/health")
def health():
    return {
        "status": "ok",
        "listeners": len(listeners),
        "scheduler_running": scheduler.running,
        "next_daily_post": next_post_time(),
    }


@app.get("/status")
def status():
    """Shows the last daily post run and the current settings (no secrets)."""
    return {
        "listeners": len(listeners),
        "next_daily_post": next_post_time(),
        "post_busy": post_lock.locked(),
        "dry_run": daily_post.DRY_RUN,
        "posts_per_run": daily_post.POSTS_PER_RUN,
        "post_mode": daily_post.POST_MODE,
        "whatsapp_enabled": daily_post.WHATSAPP_STATUS,
        "last_run": last_run,
    }


@app.post("/run-now")
def run_now():
    """Runs the daily post immediately. Keep DRY_RUN=1 while testing."""
    if post_lock.locked():
        raise HTTPException(status_code=409, detail="A daily post is already running.")

    ran = run_post_job("manual")
    return {
        "status": last_run["status"] if ran else last_run["status"],
        "error": last_run["error"],
        "dry_run": daily_post.DRY_RUN,
    }
