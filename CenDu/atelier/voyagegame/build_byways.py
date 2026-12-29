"""Rebuild only the frozen, single-material figures used at walking distance.

The exported game uses Godot ArrayMesh files directly. This utility compiles
the local topology reducer in a private temporary directory, then asks Godot
to pose and sample each resident. No network calls or libraries are required.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
BASE = HERE.parents[1]
DEFAULT = BASE.parents[1] / ".devkit" / "Godot.app" / "Contents" / "MacOS" / "Godot"
ROLES = "ling mu lu yan su po chi bai ke jin lou nia yuan li".split()


def command():
    flags = argparse.ArgumentParser(description=__doc__)
    flags.add_argument("--project", type=Path, default=BASE / "Voyage")
    flags.add_argument("--godot", default=os.getenv("GODOT", str(DEFAULT)))
    flags.add_argument("--compiler", default=os.getenv("CXX", "c++"))
    flags.add_argument("--verbose", action="store_true")
    flags.add_argument("roles", nargs="*", help="Omit for all fourteen people.")
    options = flags.parse_args()
    if not (options.project / "project.godot").is_file():
        flags.error("Expected a Godot project under --project")
    if not shutil.which(options.compiler):
        flags.error("Set CXX to a C++17-compatible compiler, e.g. clang++ or g++")
    if not shutil.which(options.godot):
        flags.error("Set GODOT to the Godot editor binary")
    if any(role not in ROLES for role in options.roles):
        flags.error("Available roles: " + ", ".join(ROLES))
    with tempfile.TemporaryDirectory(prefix="voyage-byways-") as scratch:
        binary = Path(scratch) / ("reduce.exe" if os.name == "nt" else "reduce")
        subprocess.run(
            [options.compiler, "-std=c++17", "-O2", "-o", str(binary), str(HERE / "byways_mesh.cpp")],
            check=True,
        )
        args = [
            options.godot, "--headless", "--path", str(options.project.resolve()),
            "--script", str(HERE / "bake_guests.gd"), "--",
        ]
        if options.verbose:
            args.append("--verbose")
        args.extend(options.roles)
        subprocess.run(args, env=dict(os.environ, VOYAGE_MESH_COMPILER=str(binary.resolve())), check=True)


if __name__ == "__main__":
    command()
