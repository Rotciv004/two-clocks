"""Two Clocks. Run with make verify, wait-sync, q0, q6, orphans or latency."""

import argparse
import sys
from datetime import datetime, timezone

from checks.replica import checkpoint, compare, mariadb, postgres, snapshots
from checks.stream import snapshot_event, wait_sync


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["verify", "wait-sync", "snapshot", "q0", "q6",
                                            "orphans", "trace", "latency"])
    parser.add_argument("--stage", choices=["T01", "T38"])
    args = parser.parse_args()
    print("Two Clocks |", args.command, "|", datetime.now(timezone.utc).isoformat(timespec="seconds"))
    with mariadb() as my, postgres() as pg:
        if args.command in ("wait-sync", "snapshot"):
            wait_sync(my, pg, "T01" if args.command == "snapshot" else args.stage)
            if args.command == "snapshot":
                snapshot_event()
            return
        if args.command == "latency":
            from checks.latency import measure
            measure(my, pg)
            return
        with snapshots(my, pg):
            if args.command == "verify":
                counts, _ = compare(my, pg)
                if args.stage:
                    checkpoint(my, pg, counts, args.stage)
            else:
                from checks.temporal import q0, q6, orphans, trace
                {"q0": q0, "q6": q6, "orphans": orphans, "trace": trace}[args.command](my, pg)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        sys.exit(f"FAIL | {type(exc).__name__} | {exc}")
