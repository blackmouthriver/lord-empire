"""Baja de Overture Maps (datos de OpenStreetMap) las calles, parques y agua de una ciudad.

Uso: python tools/maps/fetch_overture.py tools/maps/cities/cdmx.json carpeta_salida

Lee directo del bucket público de Overture en S3 (sin cuenta). Deja tres archivos parquet:
segment.parquet, land_use.parquet y water.parquet. Los datos son de OpenStreetMap (ODbL):
el juego debe mostrar "© OpenStreetMap, Overture Maps Foundation" en los créditos.
"""

import json
import os
import sys

import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.fs as pfs
import pyarrow.parquet as pq

from safe_paths import safe_path

BUCKET = "overturemaps-us-west-2/release/{release}/theme={theme}/type={type}/"
KINDS = [("transportation", "segment"), ("base", "land_use"), ("base", "water")]
COLUMNS = ["id", "geometry", "names", "class", "subtype", "connectors", "access_restrictions"]


def _filesystem() -> pfs.S3FileSystem:
    options = {"anonymous": True, "region": "us-west-2"}
    proxy = os.environ.get("HTTPS_PROXY") or os.environ.get("https_proxy")
    if proxy:
        options["proxy_options"] = proxy
    ca_file = os.environ.get("SSL_CERT_FILE")
    if ca_file:
        options["tls_ca_file_path"] = ca_file
    return pfs.S3FileSystem(**options)


def fetch(city: dict, out_dir: str) -> None:
    xmin, ymin, xmax, ymax = city["bbox"]
    fs = _filesystem()
    os.makedirs(out_dir, exist_ok=True)
    for theme, kind in KINDS:
        path = BUCKET.format(release=city["release"], theme=theme, type=kind)
        dataset = ds.dataset(path, filesystem=fs, format="parquet")
        inside = (
            (pc.field("bbox", "xmin") < xmax)
            & (pc.field("bbox", "xmax") > xmin)
            & (pc.field("bbox", "ymin") < ymax)
            & (pc.field("bbox", "ymax") > ymin)
        )
        columns = [c for c in COLUMNS if c in dataset.schema.names]
        table = dataset.to_table(filter=inside, columns=columns)
        pq.write_table(table, os.path.join(out_dir, kind + ".parquet"))
        print(kind, table.num_rows)


if __name__ == "__main__":
    with open(safe_path(sys.argv[1]), encoding="utf-8") as handle:
        fetch(json.load(handle), safe_path(sys.argv[2]))
