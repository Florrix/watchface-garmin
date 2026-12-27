"""Display sizes Klar is drawn for. Each has its own folder resources-round-<size>x<size>,
which the Garmin compiler picks by itself. The layout is designed for 416 x 416."""
import os
BASE = 416
SIZES = (360, 390, 416, 454, 466)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

def folder(size, kind):
    path = os.path.join(ROOT, f"resources-round-{size}x{size}", kind)
    os.makedirs(path, exist_ok=True)
    return path
