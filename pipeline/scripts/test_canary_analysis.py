import random, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from canary_analysis import decide
random.seed(7)
def lat(mu, n=4000): return [max(5, random.gauss(mu, 20)) for _ in range(n)]
def case(name, canary, baseline, phase, expect):
    v, r, m = decide({"phase": phase, "canary": canary, "baseline": baseline})
    status = "PASS" if v == expect else "FAIL"
    print(f"{status} {name}: got={v} expected={expect} reasons={r}")
    return v == expect
base = {"latency_ms": lat(90), "requests": 500000, "errors": 150, "cpu": 0.45}
ok = True
ok &= case("healthy canary", {"latency_ms": lat(91), "requests": 5000, "errors": 1, "cpu": 0.46}, base, "canary", "PROMOTE")
ok &= case("slow canary (latency regression)", {"latency_ms": lat(130), "requests": 5000, "errors": 1, "cpu": 0.5}, base, "canary", "ROLLBACK")
ok &= case("error spike", {"latency_ms": lat(90), "requests": 5000, "errors": 40, "cpu": 0.45}, base, "canary", "ROLLBACK")
ok &= case("too little traffic", {"latency_ms": lat(90, 100), "requests": 300, "errors": 0, "cpu": 0.4}, base, "canary", "HOLD")
ok &= case("early-adopter stricter error ceiling", {"latency_ms": lat(90), "requests": 20000, "errors": 15, "cpu": 0.45}, base, "early", "ROLLBACK")
sys.exit(0 if ok else 1)
