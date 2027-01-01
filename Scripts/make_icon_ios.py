#!/usr/bin/env python3
"""Draw the iOS app icon (1024x1024 PNG, no alpha) for the OpenTune app."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_icon import main

if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "ios/OpenTune/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
    main(target)
