#!/usr/bin/env python3
"""Fabrique app/assets/carte/grandes_villes.json : les grandes villes du
monde, leur nom en français et jusqu'où elles s'étendent. La carte des
tables y lit qu'Ixelles, Anderlecht et Zaventem sont Bruxelles.

Source (Natural Earth, domaine public), à télécharger à part :
  - ne_10m_populated_places.geojson

Usage :
  python3 -I scripts/villes_carte.py villes.geojson app/assets/carte/grandes_villes.json

Format : [[nom, longitude × 1000, latitude × 1000, rayon en hectomètres], …]
"""
from __future__ import annotations

import json
import math
import sys

# En dessous, une ville n'en réunit pas d'autres autour d'elle.
HABITANTS = 50_000

# Le rayon suit la racine de la population (Bruxelles 16 km, Liège 10 km),
# sans dépasser 25 km : Disneyland n'est pas à Paris.
PAR_RACINE = 0.012
RAYON_MIN, RAYON_MAX = 4.0, 25.0

# Une ville au moins quatre fois plus petite, dans le rayon d'une autre, en
# est la banlieue (Versailles).
BANLIEUE = 4


def distance(a: dict, b: dict) -> float:
    dy = (a["lat"] - b["lat"]) * 111.2
    dx = (a["lon"] - b["lon"]) * 111.2 * math.cos(math.radians(a["lat"]))
    return math.hypot(dx, dy)


def main() -> None:
    source, sortie = sys.argv[1:3]
    villes = []
    for f in json.load(open(source))["features"]:
        p = f["properties"]
        if p["POP_MAX"] < HABITANTS:
            continue
        lon, lat = f["geometry"]["coordinates"][:2]
        villes.append({
            "nom": (p.get("NAME_FR") or p["NAME"]).strip(),
            "lon": lon, "lat": lat, "habitants": p["POP_MAX"],
            "capitale": p["FEATURECLA"] == "Admin-0 capital",
            "rayon": min(RAYON_MAX, max(RAYON_MIN, PAR_RACINE * math.sqrt(p["POP_MAX"]))),
        })
    villes.sort(key=lambda v: -v["habitants"])
    gardees: list[dict] = []
    for v in villes:
        banlieue = any(
            abs(g["lat"] - v["lat"]) < 0.3
            and g["habitants"] >= BANLIEUE * v["habitants"]
            and distance(v, g) < g["rayon"]
            for g in gardees
        )
        if v["capitale"] or not banlieue:
            gardees.append(v)
    json.dump(
        [[v["nom"], round(v["lon"] * 1000), round(v["lat"] * 1000), round(v["rayon"] * 10)] for v in gardees],
        open(sortie, "w"), ensure_ascii=False, separators=(",", ":"),
    )
    print(f"{len(gardees)} grandes villes")


if __name__ == "__main__":
    main()
