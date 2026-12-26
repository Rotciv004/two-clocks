"""Run one failure test or all six, serially, never in the main lab."""

import argparse
import sys
from pathlib import Path
from datetime import datetime, timezone

from failures.lab import Lab


def run(number):
    directory = Path("dovezi/pasul-5")
    directory.mkdir(parents=True, exist_ok=True)
    file = directory / f"{number:02}-{datetime.now(timezone.utc):%Y%m%dT%H%M%S%fZ}.txt"
    print(f"Dovezi | {file}", flush=True)
    with file.open("x", encoding="utf-8") as output:
        lab = Lab(number, output)
        try:
            lab.setup()
            if number <= 3:
                from failures import source
                source.CASES[number](lab)
            else:
                from failures import target
                target.CASES[number](lab)
            lab.finish()
        except Exception as exc:
            lab.log(f"FAIL 5.{number} | {type(exc).__name__}: {exc}")
            if lab.started:
                try:
                    lab.logs(r"ERROR|WARN|Caused by:|FAILED|status HTTP")
                except Exception as log_error:
                    lab.log(f"Diagnostic indisponibil: {log_error}")
            raise
        finally:
            lab.cleanup()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("test", choices=["all", "1", "2", "3", "4", "5", "6"])
    arg = parser.parse_args().test
    failed = []
    for case in range(1, 7) if arg == "all" else [int(arg)]:
        try:
            run(case)
        except Exception as exc:
            failed.append(case)
            print(f"Eșec test {case} | {exc}", file=sys.stderr)
    if failed:
        sys.exit(f"Teste nereușite: {failed}")
