#!/usr/bin/env python3
"""A tarsc plugin that writes the requested IDL names into one text file."""
import json
import sys

request = json.load(sys.stdin)
content = "".join(name + "\n" for name in request["file_to_generate"])
json.dump({"file": [{"name": "inputs.txt", "content": content}]}, sys.stdout)
