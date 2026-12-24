#!/usr/bin/env python3
"""Pick the Caelestia weather location: search for a town, or go back to automatic."""
import json, os, subprocess, sys, urllib.parse, urllib.request

CONFIG = os.path.realpath(os.path.expanduser("~/.config/caelestia/shell.json"))
AUTO = "Automatic (from internet address)"
HINT = "Type a town above, then press Enter"


def menu(prompt, items):
    r = subprocess.run(["wofi", "--dmenu", "--insensitive", "--prompt", prompt],
                       input="\n".join(items), capture_output=True, text=True)
    return r.stdout.strip()


def notify(text):
    subprocess.run(["notify-send", "-a", "Weather location", "Weather location", text])


def search(town):
    # The service matches the town name only, so use the rest to rank the results
    name, *rest = [p.strip() for p in town.split(",")]
    q = urllib.parse.urlencode({"name": name, "count": 20, "format": "json"})
    with urllib.request.urlopen(f"https://geocoding-api.open-meteo.com/v1/search?{q}", timeout=10) as r:
        found = json.load(r).get("results", [])
    places = {}
    for p in found:
        label = ", ".join(dict.fromkeys(x for x in (p["name"], p.get("admin1"), p.get("country")) if x))
        places.setdefault(label, f"{p['latitude']:.2f},{p['longitude']:.2f}")
    hint = " ".join(rest).lower()
    return dict(sorted(places.items(), key=lambda kv: hint not in kv[0].lower()))


def save(location):
    with open(CONFIG) as f:
        cfg = json.load(f)
    cfg.setdefault("services", {})["weatherLocation"] = location
    tmp = CONFIG + ".tmp"
    with open(tmp, "w") as f:
        json.dump(cfg, f, indent=4)
        f.write("\n")
    os.replace(tmp, CONFIG)


def main():
    # The Enter that opened this from the launcher can land here and pick the first
    # entry, so that entry only reopens the menu
    for _ in range(3):
        town = menu("Town", [HINT, AUTO])
        if town != HINT:
            break
    if not town or town == HINT:
        return
    if town == AUTO:
        save("")
        return
    try:
        places = search(town)
    except OSError as e:
        notify(f"Search failed: {e}")
        sys.exit(1)
    if not places:
        notify(f"No match for {town}")
        return
    pick = menu("Which one?", list(places))
    if pick in places:
        save(places[pick])
        notify(pick)


if __name__ == "__main__":
    main()
