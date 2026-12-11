#!/usr/bin/env python3
"""Update the README spec index and build the static specification site."""

import argparse
from base64 import b64encode
from dataclasses import dataclass
from html import escape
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


def render_homepage(specs, output):
    entries = []
    for spec in specs:
        title = escape(spec.title)
        subtitle = f"<p>{escape(spec.subtitle)}</p>" if spec.subtitle else ""
        details = " · ".join(map(escape, (spec.category, f"v{spec.version}", spec.status)))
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
        category = escape(spec.category)
        search_text = escape(" ".join((spec.id, spec.title, spec.subtitle, spec.category, spec.status)))
        entries.append(f"""<li class="spec-listing" data-category="{category}" data-search="{search_text}">
          <div>
            <p class="spec-id">{spec.id}</p>
            <h2>{heading}</h2>
            {subtitle}
            <p class="spec-details">{details}</p>
          </div>
          {actions}
        </li>""")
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
        specs="\n".join(entries), categories=options, stylesheet=stylesheet, logo=logo,
        dark_logo=dark_logo, theme_script=theme_script,
    )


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
