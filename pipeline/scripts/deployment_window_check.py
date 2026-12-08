#!/usr/bin/env python3
"""Traffic-pattern-aware pre-check: 'is now a safe time to deploy?'
Exit 0 allowed, 1 blocked, 2 allowed-but-fresh-perf-test-required.  Usage: deployment_window_check.py [ISO-datetime-IST]"""
import calendar, datetime as dt, sys, os, yaml
CFG = yaml.safe_load(open(os.path.join(os.path.dirname(__file__), "blackout-calendar.yaml")))

def high_traffic_day(d):
    last = calendar.monthrange(d.year, d.month)[1]
    if d.day in CFG["salary_days"] or d.day >= CFG["month_end_days_from"]: return True
    return any(f["date"] == d.isoformat() for f in CFG["freeze_dates"])

def check(now, emergency=False):
    if emergency: return 0, "emergency hotfix: window waived, CISO+RM approval required"
    if high_traffic_day(now.date()):
        return 1, f"blackout: high-traffic day {now.date()}"
    t = now.strftime("%H:%M")
    for a, b in CFG["peak_hours_daily"]:
        if a <= t < b: return 1, f"blackout: peak hours {a}-{b} IST"
    if now.weekday() == 4 and t >= CFG["no_friday_after"]:
        return 1, "blackout: no deploys on Friday after 15:00 IST"
    horizon = now + dt.timedelta(hours=CFG["perf_test_window_hours"])
    d = now.date()
    while d <= horizon.date():
        if high_traffic_day(d) and d != now.date():
            return 2, f"allowed, but perf test required: high-traffic day {d} within {CFG['perf_test_window_hours']}h"
        d += dt.timedelta(days=1)
    return 0, "allowed"

if __name__ == "__main__":
    now = dt.datetime.fromisoformat(sys.argv[1]) if len(sys.argv) > 1 else dt.datetime.now()
    code, msg = check(now); print(msg); sys.exit(code)
