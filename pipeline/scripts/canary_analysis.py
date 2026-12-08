#!/usr/bin/env python3
"""Statistical canary analysis for NovaPay (Deliverable 2).

Compares canary vs 7-day rolling baseline:
  * Welch's t-test on latency samples (one-sided: canary slower?)
  * Chi-squared test (2x2) on error-rate proportions (one-sided: canary worse?)
  * Weighted composite score over latency, errors, resource utilisation
Decision at 95% confidence plus absolute per-phase SLO thresholds.

Input JSON:
{"phase":"canary","canary":{"latency_ms":[..],"requests":N,"errors":N,"cpu":0.4},
 "baseline":{"latency_ms":[..],"requests":N,"errors":N,"cpu":0.4}}
Exit codes: 0 PROMOTE, 2 HOLD (insufficient data), 1 ROLLBACK.
"""
import json, math, statistics, sys

PHASES = {  # error-rate ceiling (fraction), p99 ceiling ms (None=not gated), min requests
    "canary":  {"max_err": 0.001,  "max_p99": 200.0, "min_req": 2000},
    "early":   {"max_err": 0.0005, "max_p99": 200.0, "min_req": 10000},
    "expand":  {"max_err": 0.0005, "max_p99": 200.0, "min_req": 50000},
    "full":    {"max_err": 0.0005, "max_p99": 200.0, "min_req": 100000},
}
ALPHA = 0.05
MIN_LAT_REGRESSION = 1.05   # practical significance: >5% slower mean AND statistically significant
WEIGHTS = {"latency": 0.4, "errors": 0.4, "resource": 0.2}


def _norm_sf(z):  # survival function of standard normal
    return 0.5 * math.erfc(z / math.sqrt(2))


def welch_t_greater(a, b):
    """H1: mean(a) > mean(b). Returns (t, p). Uses scipy if present else normal approx (n large)."""
    na, nb = len(a), len(b)
    if na < 2 or nb < 2:
        return 0.0, 1.0
    va, vb = statistics.variance(a), statistics.variance(b)
    se = math.sqrt(va / na + vb / nb)
    if se == 0:
        return 0.0, 1.0
    t = (statistics.mean(a) - statistics.mean(b)) / se
    try:
        from scipy import stats
        df = (va / na + vb / nb) ** 2 / ((va / na) ** 2 / (na - 1) + (vb / nb) ** 2 / (nb - 1))
        return t, float(stats.t.sf(t, df))
    except Exception:
        return t, _norm_sf(t)


def chi2_worse(err_c, n_c, err_b, n_b):
    """2x2 chi-squared (1 d.o.f.), one-sided: canary error rate > baseline. Returns (chi2, p)."""
    if n_c == 0 or n_b == 0:
        return 0.0, 1.0
    p_c, p_b = err_c / n_c, err_b / n_b
    pooled = (err_c + err_b) / (n_c + n_b)
    if pooled in (0, 1):
        return 0.0, 1.0
    chi2 = (p_c - p_b) ** 2 / (pooled * (1 - pooled) * (1 / n_c + 1 / n_b))
    p_two = math.erfc(math.sqrt(chi2 / 2))  # P(chi2_1 > x)
    return chi2, (p_two / 2 if p_c > p_b else 1 - p_two / 2)


def p99(xs):
    xs = sorted(xs)
    return xs[max(0, math.ceil(0.99 * len(xs)) - 1)] if xs else 0.0


def decide(d):
    ph = PHASES[d.get("phase", "canary")]
    c, b = d["canary"], d["baseline"]
    reasons = []
    if c["requests"] < ph["min_req"]:
        return "HOLD", [f"insufficient traffic: {c['requests']} < {ph['min_req']}"], {}
    err_c = c["errors"] / c["requests"]
    err_b = b["errors"] / b["requests"]
    t, p_lat = welch_t_greater(c["latency_ms"], b["latency_ms"])
    chi2, p_err = chi2_worse(c["errors"], c["requests"], b["errors"], b["requests"])
    p99_c = p99(c["latency_ms"])
    rollback = False
    if err_c > ph["max_err"]:
        rollback = True; reasons.append(f"error rate {err_c:.4%} > {ph['max_err']:.4%}")
    if ph["max_p99"] and p99_c > ph["max_p99"]:
        rollback = True; reasons.append(f"p99 {p99_c:.0f}ms > {ph['max_p99']:.0f}ms")
    lat_ratio = statistics.mean(c["latency_ms"]) / max(statistics.mean(b["latency_ms"]), 1e-9)
    if p_lat < ALPHA and lat_ratio > MIN_LAT_REGRESSION:
        rollback = True; reasons.append(f"latency significantly worse (Welch p={p_lat:.4f}, x{lat_ratio:.2f})")
    if p_err < ALPHA:
        rollback = True; reasons.append(f"errors significantly worse (chi2 p={p_err:.4f})")
    # composite: 1.0 == equal to baseline, >1 worse
    err_ratio = (err_c + 1e-6) / (err_b + 1e-6)
    res_ratio = c.get("cpu", 0) / max(b.get("cpu", 0), 1e-9) if b.get("cpu") else 1.0
    score = WEIGHTS["latency"] * lat_ratio + WEIGHTS["errors"] * err_ratio + WEIGHTS["resource"] * res_ratio
    if score > 1.25:
        rollback = True; reasons.append(f"composite score {score:.2f} > 1.25")
    metrics = {"error_rate": err_c, "baseline_error_rate": err_b, "p99_ms": p99_c,
               "welch_t": t, "p_latency": p_lat, "chi2": chi2, "p_errors": p_err, "composite": score}
    return ("ROLLBACK" if rollback else "PROMOTE"), (reasons or ["all gates satisfied at 95% confidence"]), metrics


if __name__ == "__main__":
    data = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else json.load(sys.stdin)
    verdict, reasons, metrics = decide(data)
    print(json.dumps({"verdict": verdict, "reasons": reasons, "metrics": metrics}, indent=2))
    sys.exit({"PROMOTE": 0, "HOLD": 2, "ROLLBACK": 1}[verdict])
