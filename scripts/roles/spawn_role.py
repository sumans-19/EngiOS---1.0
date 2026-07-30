#!/usr/bin/env python3
import sys

def spawn_environment(mode):
    print(f"[EngiOS] Spawning environment mode: {mode}")
    if mode == "cs":
        print("[EngiOS] Mounting Docker, setting Node/Java paths...")
    elif mode == "electronics":
        print("[EngiOS] Setting serial permissions (chmod 666 /dev/ttyUSB*)...")
    else:
        print("[EngiOS] Unknown mode")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        spawn_environment(sys.argv[1])
    else:
        print("Usage: python spawn_role.py <cs|electronics|mech>")
