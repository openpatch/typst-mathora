#!/usr/bin/env python3
"""Compile mathematical regressions and all teacher/student document variants."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
VARIANTS = ("aufgaben", "selbstkontrolle", "erwartungshorizont", "musterloesung")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package-cache-path")
    parser.add_argument("--manual", action="store_true")
    args = parser.parse_args()
    options = ["--root", str(ROOT)]
    if args.package_cache_path:
        options += ["--package-cache-path", args.package_cache_path]
    jobs = [(path, None, ()) for path in sorted((ROOT / "tests").glob("*.typ"))]
    jobs += [(ROOT / "examples" / f"{name}.typ", variant, ())
             for name in ("assessio", "kapitel", "klausur") for variant in VARIANTS]
    jobs += [(ROOT / "examples" / "plot2d.typ", None, ())]
    changed_inputs = ("amplitude=2", "hoehe=4", "versuche=10", "erfolgsanteil=0.5", "schwelle=3")
    jobs += [(ROOT / "examples" / "klausur.typ", variant, changed_inputs) for variant in VARIANTS]
    if args.manual:
        jobs.append((ROOT / "manual.typ", None, ()))
    with tempfile.TemporaryDirectory(prefix="mathora-check-") as directory:
        def compile_job(indexed_job):
            index, (path, variant, overrides) = indexed_job
            target = Path(directory) / f"{index}-{path.stem}-{variant or 'test'}.pdf"
            inputs = [] if variant is None else ["--input", f"ausgabe={variant}"]
            inputs += [item for value in overrides for item in ("--input", value)]
            proc = subprocess.run(["typst", "compile", *options, *inputs, str(path), str(target)],
                                  capture_output=True, text=True, timeout=600)
            if proc.returncode:
                return f"FAIL {path.name} {variant}:\n{proc.stderr}"
            contents = subprocess.check_output(["pdftotext", str(target), "-"], text=True)
            if overrides:
                if "10 unabhängigen" not in " ".join(contents.split()):
                    return f"FAIL changed question inputs in {path.name} {variant}"
                if variant != "aufgaben" and not ("121" in contents and "128" in contents):
                    return f"FAIL changed probability 121/128 in {path.name} {variant}"
            if variant == "aufgaben":
                forbidden = ("Musterlösung", "Selbstkontrolle", "streng steigend", "Hochpunkt", "3200")
                leaked = [word for word in forbidden if word in contents]
                if leaked:
                    return f"FAIL solution leaked into {path.name}: {leaked}"
            if variant is not None and variant != "aufgaben":
                if "bytes(" in contents:
                    return f"FAIL internal CAS payload printed in {path.name} {variant}"
            return None
        with ThreadPoolExecutor(max_workers=4) as pool:
            errors = [error for error in pool.map(compile_job, enumerate(jobs)) if error]
        for name, expected in (("assessio", [("1a", 10), ("1b", 2)]),
                               ("klausur", [("1a", 8), ("2a", 4), ("3a", 4)])):
            proc = subprocess.run(["typst", "query", *options, "--input", "ausgabe=erwartungshorizont", str(ROOT / "examples" / f"{name}.typ"),
                                   "<assessio-score-entries>"], capture_output=True, text=True, timeout=600)
            if proc.returncode:
                errors.append(proc.stderr)
                continue
            metadata = json.loads(proc.stdout)
            if not metadata:
                errors.append(f"FAIL Assessio {name}: missing score metadata")
                continue
            entries = metadata[0]["value"]
            actual = [(item["key"], item["points"]) for item in entries]
            if actual != expected:
                errors.append(f"FAIL Assessio {name}: {actual} != {expected}")
        if errors:
            raise SystemExit("\n".join(errors))
    command = ["python3", str(ROOT / "tests" / "check-errors.py")]
    if args.package_cache_path:
        command += ["--package-cache-path", args.package_cache_path]
    subprocess.run(command, check=True)
    print(f"{len(jobs)} PDFs compiled; changed inputs, student output and Assessio totals verified.")


if __name__ == "__main__":
    main()
