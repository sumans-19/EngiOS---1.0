#!/usr/bin/env python3
import sys

def spawn_environment(mode):
    print(f"[EngiOS] Spawning environment mode: {mode}")
    if mode == "cs":
        print("[EngiOS] Mounting Docker, setting Node/Java paths...")
    elif mode in ("electronics", "iot"):
        print("[EngiOS] Setting serial permissions (chmod 666 /dev/ttyUSB*)...")
    elif mode in ("mech", "mechanical"):
        print("[EngiOS] Configuring CAD/Mechanical workspace and render pipelines...")
    elif mode == "exam_sandbox":
        print("[EngiOS] Locking environment down for exam sandbox...")
    else:
        print(f"[EngiOS] Unknown mode: {mode}")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        spawn_environment(sys.argv[1])
    else:
        print("Usage: python spawn_role.py <cs|iot|electronics|mech|exam_sandbox>")
