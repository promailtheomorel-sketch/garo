"""Construit data/irve/ : les bornes de recharge françaises situées DANS un parking.

Sources (transport.data.gouv.fr, Licence Ouverte) :
- Base nationale consolidée IRVE, données statiques (schéma etalab/schema-irve-statique)
- Base nationale consolidée IRVE, données dynamiques (schéma etalab/schema-irve-dynamique)

On ne garde que les stations dont « implantation_station » est un parking
(parking public, parking privé à usage public, parking privé réservé à la clientèle) :
les bornes de voirie et les stations de recharge rapide isolées sont exclues.

Sortie : une tuile par degré, data/irve/<lat>_<lon>.json, liste compacte
[lat, lon, nom, opérateur, implantation, nb_points, puissance_max_kW, prises,
 gratuit, tarif, accès, horaires, pmr, points_en_service, points_hors_service,
 points_libres, horodatage_dynamique, adresse]
prises : bits EF=1, Type 2=2, Combo CCS=4, CHAdeMO=8, autre=16
implantation : 1 parking public, 2 parking privé à usage public, 3 parking réservé aux clients
accès : 0 libre, 1 limité
"""
import csv
import io
import json
import math
import os
import shutil
import sys
import urllib.request

STATIC = "https://transport.data.gouv.fr/resources/84013/download"
DYNAMIC = "https://transport.data.gouv.fr/resources/84098/download"
OUT = "data/irve"


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "placio-data-builder"})
    with urllib.request.urlopen(req, timeout=300) as r:
        raw = r.read()
    for enc in ("utf-8-sig", "latin-1"):
        try:
            return raw.decode(enc)
        except UnicodeDecodeError:
            pass
    return raw.decode("utf-8", "replace")


def rows(text):
    dialect = csv.Sniffer().sniff(text[:5000], delimiters=",;")
    return csv.DictReader(io.StringIO(text), dialect=dialect)


def yes(v):
    return str(v or "").strip().lower() in ("1", "true", "oui", "vrai", "yes")


def num(v):
    try:
        return float(str(v).replace(",", ".").strip())
    except (TypeError, ValueError):
        return None


def coords(row):
    lat, lon = num(row.get("consolidated_latitude")), num(row.get("consolidated_longitude"))
    if lat is None or lon is None:
        xy = str(row.get("coordonneesXY") or "").strip("[] ")
        parts = [p for p in xy.split(",") if p.strip()]
        if len(parts) == 2:
            lon, lat = num(parts[0]), num(parts[1])
    if lat is None or lon is None or not (-25 < lat < 72 and -65 < lon < 60):
        return None
    return lat, lon


def implantation(v):
    v = str(v or "").lower()
    if "parking" not in v:
        return None
    if "client" in v:
        return 3
    if "priv" in v:
        return 2
    return 1


def power(v):
    p = num(v)
    if p is None or p <= 0:
        return None
    if p > 1000:  # certaines lignes sont en W
        p /= 1000
    return round(p, 1)


def main():
    try:
        static = get(STATIC)
    except Exception as e:
        sys.exit(f"IRVE statique : échec {e}")

    stations = {}
    pdc_station = {}
    for row in rows(static):
        imp = implantation(row.get("implantation_station"))
        if not imp:
            continue
        ll = coords(row)
        if not ll:
            continue
        key = (row.get("id_station_itinerance") or "").strip() or f"{ll[0]:.5f},{ll[1]:.5f}"
        s = stations.get(key)
        if s is None:
            s = stations[key] = {
                "lat": round(ll[0], 5), "lon": round(ll[1], 5),
                "nom": (row.get("nom_station") or "").strip()[:80],
                "op": (row.get("nom_enseigne") or row.get("nom_operateur") or row.get("nom_amenageur") or "").strip()[:60],
                "imp": imp, "pdc": set(), "kw": 0, "prises": 0, "free": yes(row.get("gratuit")),
                "tarif": (row.get("tarification") or "").strip()[:160],
                "acces": 1 if "limit" in str(row.get("condition_acces") or "").lower() else 0,
                "horaires": (row.get("horaires") or "").strip()[:60],
                "pmr": (row.get("accessibilite_pmr") or "").strip()[:40],
                "adr": (row.get("adresse_station") or "").strip()[:120],
            }
        pdc = (row.get("id_pdc_itinerance") or "").strip() or f"{key}#{len(s['pdc'])}"
        s["pdc"].add(pdc)
        pdc_station[pdc] = key
        s["kw"] = max(s["kw"], power(row.get("puissance_nominale")) or 0)
        for bit, col in ((1, "prise_type_ef"), (2, "prise_type_2"), (4, "prise_type_combo_ccs"), (8, "prise_type_chademo"), (16, "prise_type_autre")):
            if yes(row.get(col)):
                s["prises"] |= bit
        if not s["tarif"] and row.get("tarification"):
            s["tarif"] = row["tarification"].strip()[:160]

    # État des points de charge (instantané au moment de la construction)
    dyn = {}
    try:
        for row in rows(get(DYNAMIC)):
            key = pdc_station.get((row.get("id_pdc_itinerance") or "").strip())
            if not key:
                continue
            d = dyn.setdefault(key, [0, 0, 0, ""])
            etat = str(row.get("etat_pdc") or "").lower()
            occ = str(row.get("occupation_pdc") or "").lower()
            if etat == "en_service":
                d[0] += 1
            elif etat == "hors_service":
                d[1] += 1
            if occ == "libre" and etat == "en_service":
                d[2] += 1
            d[3] = max(d[3], (row.get("horodatage") or "")[:19])
    except Exception as e:  # le dynamique est un bonus
        print(f"IRVE dynamique : échec {e}", file=sys.stderr)

    tiles = {}
    for key, s in stations.items():
        d = dyn.get(key)
        rec = [s["lat"], s["lon"], s["nom"], s["op"], s["imp"], len(s["pdc"]), s["kw"] or None, s["prises"],
               1 if s["free"] else 0, s["tarif"], s["acces"], s["horaires"], s["pmr"],
               d[0] if d else None, d[1] if d else None, d[2] if d else None, d[3] if d else None, s["adr"]]
        tiles.setdefault(f"{math.floor(s['lat'])}_{math.floor(s['lon'])}", []).append(rec)

    if not tiles:
        sys.exit("aucune borne en parking trouvée")
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    for name, recs in tiles.items():
        with open(f"{OUT}/{name}.json", "w", encoding="utf-8") as f:
            json.dump(recs, f, ensure_ascii=False, separators=(",", ":"))
    with open(f"{OUT}/index.json", "w", encoding="utf-8") as f:
        json.dump({"tiles": sorted(tiles), "stations": len(stations)}, f, separators=(",", ":"))
    print(f"{len(stations)} stations en parking, {len(tiles)} tuiles", file=sys.stderr)


if __name__ == "__main__":
    main()
