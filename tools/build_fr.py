"""Construit data/fr.json à partir des bases officielles françaises de stationnement.

Sources (data.gouv.fr / transport.data.gouv.fr, Licence Ouverte) :
- Base nationale des lieux de stationnement (BNLS)
- Parkings Saemes (format BNLS)
Sortie : liste compacte
[lat, lon, nom, places, t1h, t2h, t3h, t4h, t24h, gratuit, hauteur_max, source]
"""
import csv
import io
import json
import sys
import urllib.request

SOURCES = [
    ("bnls", "https://transport.data.gouv.fr/resources/78899/download"),
    ("saemes", "https://www.data.gouv.fr/api/1/datasets/r/59044c4a-54fb-4617-b752-532303180d25"),
]


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "placio-data-builder"})
    with urllib.request.urlopen(req, timeout=120) as r:
        raw = r.read()
    for enc in ("utf-8-sig", "latin-1"):
        try:
            return raw.decode(enc)
        except UnicodeDecodeError:
            pass
    return raw.decode("utf-8", "replace")


def num(v, nd=2):
    if v is None:
        return None
    v = str(v).strip().replace(",", ".").replace("€", "")
    try:
        f = float(v)
    except ValueError:
        return None
    return round(f, nd) if f >= -180 else None


def pick(row, *names):
    for n in names:
        for k in row:
            if k and k.strip().lower() == n:
                return row[k]
    return None


def height(v):
    """Hauteur max en mètres : la base la donne souvent en cm (190), parfois en mm."""
    if not v or v <= 0:
        return None
    for div in (1, 100, 1000):
        m = v / div
        if 1.5 <= m <= 5:
            return round(m, 2)
    return None


def main():
    out, seen = [], set()
    for name, url in SOURCES:
        try:
            text = get(url)
        except Exception as e:  # une source en panne ne bloque pas les autres
            print(f"{name}: échec {e}", file=sys.stderr)
            continue
        dialect = csv.Sniffer().sniff(text[:5000], delimiters=",;")
        n = 0
        for row in csv.DictReader(io.StringIO(text), dialect=dialect):
            lat = num(pick(row, "ylat", "lat", "latitude"), 6)
            lon = num(pick(row, "xlong", "lon", "longitude"), 6)
            if lat is None or lon is None or not (34 < lat < 72 and -25 < lon < 45):
                continue
            key = (round(lat, 4), round(lon, 4))
            if key in seen:
                continue
            seen.add(key)
            g = str(pick(row, "gratuit") or "").strip().lower()
            places = num(pick(row, "nb_places"))
            pos = lambda k: (lambda x: x if x is not None and x >= 0 else None)(num(pick(row, k)))
            out.append([
                round(lat, 5), round(lon, 5), (pick(row, "nom", "name") or "").strip()[:80],
                int(places) if places else None,
                pos("tarif_1h"), pos("tarif_2h"), pos("tarif_3h"),
                pos("tarif_4h"), pos("tarif_24h"),
                1 if g in ("1", "true", "oui", "vrai", "yes") else 0,
                height(num(pick(row, "hauteur_max"))), name,
            ])
            n += 1
        print(f"{name}: {n} parkings", file=sys.stderr)

    if not out:
        sys.exit("aucune donnée récupérée")
    with open("data/fr.json", "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    print(f"total {len(out)}", file=sys.stderr)


if __name__ == "__main__":
    main()
