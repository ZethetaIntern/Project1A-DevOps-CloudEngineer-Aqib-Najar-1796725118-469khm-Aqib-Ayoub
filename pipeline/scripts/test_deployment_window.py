import datetime as dt, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from deployment_window_check import check
T = [("salary day 7th", "2026-12-07T14:00", 1), ("peak hours", "2026-12-09T11:00", 1),
     ("Friday 16:00", "2026-12-11T16:00", 1), ("quiet Tuesday (no window within 48h)", "2026-12-08T14:00", 0), ("6th, salary day 7th within 48h", "2026-12-06T14:00", 2),
     ("quiet mid-month", "2026-12-10T14:00", 0), ("13th, 15th salary within 48h", "2026-12-13T14:00", 2),
     ("month-end 29th", "2026-12-29T14:00", 1), ("christmas", "2026-12-25T14:00", 1)]
ok = True
for n, ts, exp in T:
    code, msg = check(dt.datetime.fromisoformat(ts))
    flag = "PASS" if code == exp else "FAIL"
    if code != exp: ok = False
    print(flag, n, ts, "->", code, msg)
sys.exit(0 if ok else 1)
