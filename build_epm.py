#!/usr/bin/env python3
"""Build EPrints EPM (.epm) and manifest (.epmi) for Teliksandi Editor Analytics."""

import base64
import datetime
import hashlib
import math
import mimetypes
import os
import struct
import xml.etree.ElementTree as ET
import zlib
from xml.sax.saxutils import escape

ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
SRC_DIR = os.path.join(ROOT_DIR, "src")
DIST_DIR = os.path.join(ROOT_DIR, "dist")

EPMID = "teliksandi_editor_analytics"
VERSION = "1.0.0"
TITLE = "Teliksandi Editor Analytics"
CONTROLLER = "EPMC::TeliksandiEditorAnalytics"
HOME_PAGE = "https://github.com/ariskurniawan-bit/teliksandi-editor-analytics"
ICON_REL = f"images/epm/{EPMID}.png"
ICON_SRC_REL = f"static/{ICON_REL}"

DESCRIPTION = (
    "Bilingual (English & Bahasa Indonesia) Editor & Subject Mapping Performance Analytics for "
    "EPrints 3.3.x. Uses Revision XML Diff (revisions/N.xml vs N-1.xml) to accurately track which "
    "subjects each editor added or removed and how many unique items they classified, alongside "
    "approvals, returns, metadata edits, date-range/faculty filters, indexed MySQL summary tables, "
    "role-based access (Admins see all editors; Editors see their own KPIs), and Excel CSV exports."
)


def make_png_icon(path: str, size: int = 96) -> None:
    """Create a crisp 96x96 RGBA PNG icon showing Deep Navy analytics bars + Gold check."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    buf = bytearray(size * size * 4)

    def blend_pixel(x: int, y: int, r: int, g: int, b: int, a: float) -> None:
        if x < 0 or y < 0 or x >= size or y >= size or a <= 0:
            return
        idx = (y * size + x) * 4
        oa = buf[idx + 3] / 255.0
        na = a + oa * (1.0 - a)
        if na <= 0:
            return
        buf[idx] = int((r * a + buf[idx] * oa * (1.0 - a)) / na)
        buf[idx + 1] = int((g * a + buf[idx + 1] * oa * (1.0 - a)) / na)
        buf[idx + 2] = int((b * a + buf[idx + 2] * oa * (1.0 - a)) / na)
        buf[idx + 3] = int(min(255, na * 255))

    def fill_rounded_rect(x1, y1, x2, y2, rad, r, g, b, a=1.0):
        for y in range(max(0, int(y1 - 2)), min(size, int(y2 + 3))):
            for x in range(max(0, int(x1 - 2)), min(size, int(x2 + 3))):
                cx = max(x1 + rad, min(x2 - rad, x))
                cy = max(y1 + rad, min(y2 - rad, y))
                if x1 + rad <= x <= x2 - rad or y1 + rad <= y <= y2 - rad:
                    dx = 0.0 if (x1 <= x <= x2) else min(abs(x - x1), abs(x - x2))
                    dy = 0.0 if (y1 <= y <= y2) else min(abs(y - y1), abs(y - y2))
                    d = max(dx, dy)
                else:
                    d = math.hypot(x - cx, y - cy) - rad
                cov = max(0.0, min(1.0, 0.7 - d))
                if cov > 0:
                    blend_pixel(x, y, r, g, b, cov * a)

    fill_rounded_rect(6, 6, 90, 90, 20, 7, 30, 61, 1.0)
    fill_rounded_rect(12, 12, 84, 84, 15, 11, 46, 89, 1.0)
    # 3 crisp bars (white, gold, green-teal)
    fill_rounded_rect(22, 46, 34, 72, 4, 255, 255, 255, 0.95)
    fill_rounded_rect(42, 26, 54, 72, 4, 245, 184, 0, 1.0)
    fill_rounded_rect(62, 36, 74, 72, 4, 52, 211, 153, 0.98)

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw_rows = bytearray()
    stride = size * 4
    for y in range(size):
        raw_rows.append(0)
        raw_rows.extend(buf[y * stride : (y + 1) * stride])

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    png.extend(chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)))
    png.extend(chunk(b"IDAT", zlib.compress(bytes(raw_rows), 9)))
    png.extend(chunk(b"IEND", b""))

    with open(path, "wb") as fh:
        fh.write(png)


def detect_mime(rel_path: str) -> str:
    if rel_path.endswith(".pm") or rel_path.endswith(".pl") or "/cgi/" in rel_path or "/bin/" in rel_path:
        return "text/x-perl"
    if rel_path.endswith(".xml"):
        return "application/xml"
    if rel_path.endswith(".js"):
        return "application/javascript"
    if rel_path.endswith(".css"):
        return "text/css"
    if rel_path.endswith(".png"):
        return "image/png"
    mt, _ = mimetypes.guess_type(rel_path)
    return mt or "text/plain"


def build_package(include_data: bool) -> str:
    now_str = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M:%S")
    file_entries = []
    for dirpath, _, filenames in os.walk(SRC_DIR):
        for fn in sorted(filenames):
            full = os.path.join(dirpath, fn)
            rel = os.path.relpath(full, SRC_DIR).replace(os.sep, "/")
            raw = open(full, "rb").read()
            md5 = hashlib.md5(raw).hexdigest()
            st = os.stat(full)
            mtime = datetime.datetime.fromtimestamp(st.st_mtime, datetime.timezone.utc).strftime("%Y-%m-%d %H:%M:%S")
            file_entries.append({
                "rel": rel,
                "mime": detect_mime(rel),
                "hash": md5,
                "size": len(raw),
                "mtime": mtime,
                "b64": base64.encodebytes(raw).decode("ascii").rstrip("\n") if include_data else None,
            })

    file_entries.sort(key=lambda x: x["rel"])

    lines = [
        "<?xml version='1.0' encoding='utf-8'?>",
        f"<epm id='http://bazaar.eprints.org/id/epm/{EPMID}' xmlns='http://eprints.org/ep2/data/2.0'>",
        f"  <epmid>{EPMID}</epmid>",
        f"  <uri>http://bazaar.eprints.org/id/epm/{EPMID}</uri>",
        "  <documents>",
        "    <document id='http://bazaar.eprints.org/id/document/1'>",
        "      <docid>1</docid>",
        "      <rev_number>1</rev_number>",
        "      <files>",
    ]

    fid = 1
    icon_entry = None
    for fe in file_entries:
        if fe["rel"] == ICON_SRC_REL:
            icon_entry = fe
        lines.extend([
            f"        <file id='http://bazaar.eprints.org/id/file/{fid}'>",
            f"          <fileid>{fid}</fileid>",
            "          <datasetid>document</datasetid>",
            "          <objectid>1</objectid>",
            f"          <filename>{escape(fe['rel'])}</filename>",
            f"          <mime_type>{escape(fe['mime'])}</mime_type>",
            f"          <hash>{fe['hash']}</hash>",
            "          <hash_type>MD5</hash_type>",
            f"          <filesize>{fe['size']}</filesize>",
            f"          <mtime>{fe['mtime']}</mtime>",
        ])
        if include_data and fe["b64"] is not None:
            lines.append(f"          <data encoding='base64'>{fe['b64']}</data>")
        lines.append("        </file>")
        fid += 1

    lines.extend([
        "      </files>",
        "      <format>other</format>",
        "      <language>en</language>",
        "      <security>public</security>",
        "      <content>install</content>",
        "    </document>",
    ])

    if icon_entry is not None:
        lines.extend([
            "    <document id='http://bazaar.eprints.org/id/document/2'>",
            "      <docid>2</docid>",
            "      <rev_number>1</rev_number>",
            "      <files>",
            f"        <file id='http://bazaar.eprints.org/id/file/{fid}'>",
            f"          <fileid>{fid}</fileid>",
            "          <datasetid>document</datasetid>",
            "          <objectid>2</objectid>",
            f"          <filename>{escape(icon_entry['rel'])}</filename>",
            f"          <mime_type>{escape(icon_entry['mime'])}</mime_type>",
            f"          <hash>{icon_entry['hash']}</hash>",
            "          <hash_type>MD5</hash_type>",
            f"          <filesize>{icon_entry['size']}</filesize>",
            f"          <mtime>{icon_entry['mtime']}</mtime>",
        ])
        if include_data and icon_entry["b64"] is not None:
            lines.append(f"          <data encoding='base64'>{icon_entry['b64']}</data>")
        lines.extend([
            "        </file>",
            "      </files>",
            "      <mime_type>image/png</mime_type>",
            "      <format>image</format>",
            "      <language>en</language>",
            "      <security>public</security>",
            f"      <main>{escape(ICON_SRC_REL)}</main>",
            "      <content>coverimage</content>",
            "    </document>",
        ])

    lines.extend([
        "  </documents>",
        f"  <version>{VERSION}</version>",
        f"  <controller>{CONTROLLER}</controller>",
        "  <creators>",
        "    <item>",
        "      <name>",
        "        <family>Kurniawan</family>",
        "        <given>Aris</given>",
        "      </name>",
        "      <id>repository@unsoed.ac.id</id>",
        "    </item>",
        "  </creators>",
        f"  <datestamp>{now_str}</datestamp>",
        f"  <title>{escape(TITLE)}</title>",
        f"  <description>{escape(DESCRIPTION)}</description>",
        f"  <home_page>{escape(HOME_PAGE)}</home_page>",
        f"  <icon>{escape(ICON_REL)}</icon>",
        "</epm>",
        "",
    ])
    return "\n".join(lines)


def main() -> None:
    os.makedirs(DIST_DIR, exist_ok=True)
    icon_path = os.path.join(SRC_DIR, ICON_SRC_REL)
    make_png_icon(icon_path, 96)

    epm_xml = build_package(include_data=True)
    epmi_xml = build_package(include_data=False)

    ET.fromstring(epm_xml)
    ET.fromstring(epmi_xml)

    epm_out = os.path.join(DIST_DIR, f"{EPMID}-{VERSION}.epm")
    epmi_out = os.path.join(DIST_DIR, f"{EPMID}.epmi")

    with open(epm_out, "w", encoding="utf-8") as fh:
        fh.write(epm_xml)
    with open(epmi_out, "w", encoding="utf-8") as fh:
        fh.write(epmi_xml)

    print(f"Built {epm_out} ({os.path.getsize(epm_out)} bytes)")
    print(f"Built {epmi_out} ({os.path.getsize(epmi_out)} bytes)")
    print(f"Icon {icon_path} ({os.path.getsize(icon_path)} bytes)")


if __name__ == "__main__":
    main()
