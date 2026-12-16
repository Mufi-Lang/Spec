#!/usr/bin/env python3
"""Update the README spec index and build the static specification site."""

import argparse
from base64 import b64encode
from dataclasses import dataclass
from html import escape
from html.parser import HTMLParser
from itertools import groupby
import json
from pathlib import Path
import re
import shutil
from string import Template
import subprocess
from urllib.parse import quote


ROOT = Path(__file__).resolve().parents[1]
START = "<!-- spec-index:start -->"
END = "<!-- spec-index:end -->"
TYPST_OPTIONS = ["--root", ".", "--font-path", "src/assets"]


@dataclass(frozen=True)
class Spec:
    source: Path
    id: str
    title: str
    subtitle: str
    version: str
    status: str
    category: str


def discover_specs():
    sources = sorted(
        path for path in (ROOT / "specs").rglob("*.typ")
        if path.name == "main.typ" or path.name.startswith("MUFI-")
    )
    if not sources:
        raise ValueError("No spec entry points found under specs/.")

    by_id = {}
    for source in sources:
        relative = source.relative_to(ROOT)
        result = subprocess.run(
            [
                "typst", "eval", *TYPST_OPTIONS, "--in", str(relative),
                "query(<mufi-spec-index>).map(item => item.value)",
            ],
            cwd=ROOT, check=True, stdout=subprocess.PIPE, text=True,
        )
        metadata = json.loads(result.stdout)
        required = ("id", "title", "subtitle", "version", "status", "category")
        if (
            len(metadata) != 1
            or not all(isinstance(metadata[0].get(key), str) for key in required)
        ):
            raise ValueError(f"{relative}: expected one mufi-doc with text metadata.")
        spec = Spec(relative, **{key: metadata[0][key] for key in required})
        if not re.fullmatch(r"MUFI(?:-[A-Z0-9]+)+", spec.id):
            raise ValueError(f"{relative}: invalid document ID {spec.id!r}.")
        if spec.id in by_id:
            raise ValueError(f"Duplicate document ID {spec.id}: {by_id[spec.id].source} and {relative}.")
        by_id[spec.id] = spec

    return sorted(by_id.values(), key=lambda spec: (spec.category.casefold(), spec.id))


def markdown_cell(value):
    value = " ".join(value.split())
    return re.sub(r"([\\|`*_\[\]<>])", r"\\\1", value)


def update_index(readme, specs):
    if readme.count(START) != 1 or readme.count(END) != 1 or readme.index(START) > readme.index(END):
        raise ValueError("README.md must contain one ordered pair of spec index markers.")
    lines = ["| ID | Specification | Version | Status |", "| --- | --- | --- | --- |"]
    for spec in specs:
        source = quote(spec.source.as_posix())
        lines.append(
            f"| {spec.id} | [{markdown_cell(spec.title)}]({source}) | "
            f"{markdown_cell(spec.version)} | {markdown_cell(spec.status)} |"
        )
    before = readme.split(START, 1)[0]
    after = readme.split(END, 1)[1]
    return "\n".join([before + START, "", *lines, "", END + after])


class DocumentAnchors(HTMLParser):
    """Collect the headings and API signatures with links in an HTML export."""

    def __init__(self, source):
        super().__init__()
        self.entries = []
        self.heading = None
        self.active = None
        self.feed(source)

    def handle_starttag(self, tag, pairs):
        anchor = dict(pairs).get("id")
        if tag in ("h2", "h3", "h4"):
            self.active = (tag, anchor, [])
        elif tag == "span" and anchor and anchor.startswith("api-"):
            self.active = (tag, anchor, [])

    def handle_data(self, data):
        if self.active:
            self.active[2].append(data)

    def handle_endtag(self, tag):
        if not self.active or tag != self.active[0]:
            return
        _, anchor, parts = self.active
        self.active = None
        title = " ".join("".join(parts).split())
        if tag == "h2":
            self.heading = re.sub(r"^\d+(?:\.\d+)*\.?\s+", "", title)
        if anchor and title:
            kind = "API" if tag == "span" else "Section"
            title = re.sub(r"^\d+(?:\.\d+)*\.?\s+", "", title) if kind == "Section" else title
            self.entries.append((anchor, title, kind, self.heading))


def search_entries(specs, output):
    records = []
    for spec in specs:
        file = f"{spec.id}.html"
        path = output / file
        if not path.is_file():
            continue
        pdf = f"{spec.id}.pdf"
        records.append(dict(title=spec.title, detail=spec.subtitle, kind="Document",
                            href=file, category=spec.category, keywords=f"{spec.id} {spec.status}",
                            pdf=pdf if (output / pdf).is_file() else None))
        for anchor, title, kind, section in DocumentAnchors(path.read_text(encoding="utf-8")).entries:
            detail = spec.title
            if kind == "API" and section:
                detail = f"{section} · {detail}"
            records.append(dict(title=title, detail=detail, kind=kind,
                                href=f"{file}#{quote(anchor)}", category=spec.category, keywords=spec.id))
    return records


def featured_documents(specs, records, output):
    by_id = {spec.id: spec for spec in specs}
    features = (
        ("MUFI-GUIDE-001", "Start here", "Start reading", "Getting started"),
        ("MUFI-STD-001", "Look something up", "Read online", None),
    )
    cards = []
    for doc_id, label, action, section in features:
        spec = by_id.get(doc_id)
        if spec is None:
            continue
        html_file = f"{doc_id}.html"
        pdf_file = f"{doc_id}.pdf"
        links = []
        cover = f'<h3>{escape(spec.title)}</h3>'
        cover_style = "guide" if action == "Start reading" else "reference"
        cover_class = f"book-cover book-cover-{cover_style}"
        if (output / html_file).is_file():
            main_href = next(
                (record["href"] for record in records
                 if record["href"].startswith(html_file + "#")
                 and record["kind"] == "Section" and record["title"] == section),
                html_file,
            )
            cover = f'<a class="{cover_class}" href="{escape(main_href)}">{cover}</a>'
            links.append(f'<a class="feature-primary" href="{escape(main_href)}">{action}</a>')
        else:
            cover = f'<div class="{cover_class}">{cover}</div>'
        if (output / pdf_file).is_file():
            links.append(f'<a href="{pdf_file}" download>Download PDF</a>')
        cards.append(f"""
          <article class="featured-book">
            <div class="book-display">{cover}</div>
            <div class="book-details">
              <p class="feature-label">{label}</p>
              <p>{escape(spec.subtitle)}</p>
              <div class="spec-actions">{" ".join(links)}</div>
              </div>
          </article>""")
    return "".join(cards)


def render_homepage(specs, output):
    records = search_entries(specs, output)
    shelves = []
    featured_ids = {"MUFI-GUIDE-001", "MUFI-STD-001"}
    for category, group in groupby((spec for spec in specs if spec.id not in featured_ids),
                                    key=lambda spec: spec.category):
        entries = [render_spec(spec, output) for spec in group]
        shelves.append(f'<section class="catalog-shelf"><h3>{escape(category)}</h3>'
                       f'<ul class="spec-list">{"".join(entries)}</ul></section>')
    template = Template((ROOT / "src/index.html").read_text(encoding="utf-8"))
    stylesheet = (ROOT / "src/spec.css").read_text(encoding="utf-8")
    logo = b64encode((ROOT / "src/assets/logo-light.svg").read_bytes()).decode("ascii")
    dark_logo = b64encode((ROOT / "src/assets/logo-dark.svg").read_bytes()).decode("ascii")
    theme_script = (ROOT / "src/theme.js").read_text(encoding="utf-8")
    categories = sorted({spec.category for spec in specs}, key=str.casefold)
    options = "\n".join(
        f'<option value="{escape(category)}">{escape(category)}</option>'
        for category in categories if category
    )
    return template.substitute(
        specs="\n".join(shelves), categories=options, stylesheet=stylesheet, logo=logo,
        dark_logo=dark_logo, theme_script=theme_script,
        featured=featured_documents(specs, records, output),
        search_index=json.dumps(records, ensure_ascii=False).replace("<", "\\u003c"),
    )


def render_spec(spec, output):
    title = escape(spec.title)
    subtitle = f"<p>{escape(spec.subtitle)}</p>" if spec.subtitle else ""
    html_file = f"{spec.id}.html"
    pdf_file = f"{spec.id}.pdf"
    links = []
    heading = title
    if (output / html_file).is_file():
        heading = f'<a href="{html_file}">{title}</a>'
        links.append(f'<a href="{html_file}" aria-label="Read {title} online">Read online</a>')
    if (output / pdf_file).is_file():
        links.append(f'<a href="{pdf_file}" download aria-label="Download {title} PDF">Download PDF</a>')
    actions = (
        f'<div class="spec-actions">{" ".join(links)}</div>'
        if links else '<p class="spec-details">No exports available.</p>'
    )
    return f"""<li class="spec-listing">
          <div>
            <p class="spec-id">{spec.id} · {escape(spec.version)} · {escape(spec.status)}</p>
            <h4>{heading}</h4>
            {subtitle}
          </div>
          {actions}
        </li>"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--index-only", action="store_true", help="Update README.md without building the site.")
    mode.add_argument("--export", action="store_true", help="Compile every spec to HTML and PDF before generating the homepage.")
    parser.add_argument("--output-dir", type=Path, default=ROOT / "out", help="Folder used for the homepage and spec exports.")
    args = parser.parse_args()
    if not shutil.which("typst"):
        parser.exit(1, "Typst 0.15.0 or newer must be on PATH.\n")
    try:
        specs = discover_specs()
        readme = ROOT / "README.md"
        original = readme.read_text(encoding="utf-8")
        updated = update_index(original, specs)
        if not args.index_only:
            output = args.output_dir.resolve()
            output.mkdir(parents=True, exist_ok=True)
            if args.export:
                for spec in specs:
                    for extension, options in (("pdf", []), ("html", ["--features", "html"])):
                        subprocess.run(
                            [
                                "typst", "compile", *TYPST_OPTIONS, *options,
                                str(spec.source), str(output / f"{spec.id}.{extension}"),
                            ],
                            cwd=ROOT, check=True,
                        )
            shutil.copyfile(ROOT / "src/assets/favicon.ico", output / "favicon.ico")
            shutil.copytree(ROOT / "src/runner", output / "runner", dirs_exist_ok=True)
            homepage = output / "index.html"
            homepage.write_text(render_homepage(specs, output), encoding="utf-8")
            print(f"Homepage: {homepage}")
        if updated != original:
            readme.write_text(updated, encoding="utf-8")
        print(f"README index is current with {len(specs)} spec(s).")
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"Build failed: {error}\n")


if __name__ == "__main__":
    main()
