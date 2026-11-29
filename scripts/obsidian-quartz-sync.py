# taken from # https://github.com/AbstractGeek/my-dotfiles-macos/blob/main/bin/obsidian-quartz-sync.py

#!/usr/bin/env python3

## Constants
config_default = "~/gitfolder/.dotfiles/scripts/obsidian-quartz-sync.yml"

## Imports
import logging
import os
import re
import subprocess
import sys
from glob import escape, glob
from pathlib import Path
from tempfile import TemporaryDirectory

import frontmatter
import yaml

## Functions
def find_publish_mds(md, ignore):
    '''find md files with publish'''
    # check if md file is not in one of the ignored folders
    for folder in ignore:
        if folder in md:
            return None, None
    # load md file
    post = frontmatter.load(md)
    
    # check if publish and title length
    if "publish" not in post:
        return None, None
    
    if not post["publish"]:
        return None, None
        
    title = post.get("title", "") or ""
    if len(title) < 4:
        logging.debug(f"Skipping {os.path.basename(md)} (title too short: '{title}')")
        return None, None
        
    return True, post["assets"] if "assets" in post else []


def find_asset(src, fn):
    '''find asset in md file'''
    if not isinstance(fn, str) or not fn.startswith("[[") or not fn.endswith("]]"):
        raise ValueError(f"Invalid asset link: {fn!r}")
    name = fn[2:-2]
    if not name or os.path.isabs(name) or ".." in Path(name).parts:
        raise ValueError(f"Invalid asset path: {name!r}")
    files = [file for file in glob(os.path.join(escape(src), "**", escape(name)), recursive=True)
             if os.path.isfile(file)]
    if len(files) != 1:
        raise ValueError(f"Expected one match for asset {name!r}, found {len(files)}")
    if os.path.commonpath((src, os.path.realpath(files[0]))) != src:
        raise ValueError(f"Asset is outside the vault: {files[0]}")
    return files[0]


def public_text(src):
    public = []
    private = False
    with open(src, encoding="utf-8", newline="") as file:
        for line_number, line in enumerate(file, 1):
            markers = re.findall(r"%%private-(start|stop)%%", line)
            if not markers and not private:
                public.append(line)
            for marker in markers:
                starts_private = marker == "start"
                if starts_private == private:
                    raise ValueError(f"{src}:{line_number}: unexpected private-{marker} marker")
                private = starts_private
    if private:
        raise ValueError(f"{src}: unclosed private section")
    return "".join(public)


def walk_files(root):
    def raise_scan_error(error):
        raise error

    for folder, dirs, files in os.walk(root, onerror=raise_scan_error):
        dirs[:] = [name for name in dirs if not name.startswith(".")]
        for name in files:
            if not name.startswith("."):
                yield os.path.join(folder, name)


def write_output(root, dest, write):
    parent = os.path.dirname(dest)
    if os.path.commonpath((root, os.path.realpath(parent))) != root:
        raise ValueError(f"Output directory is outside the Quartz content directory: {parent}")
    os.makedirs(parent, exist_ok=True)
    with TemporaryDirectory(prefix=".quartz-sync-", dir=parent) as directory:
        staged = Path(directory) / os.path.basename(dest)
        write(staged)
        os.replace(staged, dest)

def copy_assets(src, dest, config):
    # check if asset is a pdf
    if (os.path.splitext(src)[1] == '.pdf'):
        # place watermarked pdfs at destination
        watermark_pdf(src, dest, config["pdf"])
    else:
        # place watermarked image
        watermark_image(src, dest, config["img"])

def watermark_pdf(src, dest, config):
    # use ghostscript to add a copyright to pdfs
    subprocess.run(
        [
            'gs',
            '-dBATCH',
            '-dNOPAUSE',
            '-q',
            '-sDEVICE=pdfwrite',
            '-o', dest,
            config["postscript"],
            src,
        ],
        check=True,
    )

def watermark_image(src, dest, config):
    # use imagemagick to add a copyright to images
    subprocess.run(
        [
            "magick",
            src,
            "-gravity",
            "SouthEast",
            "-append",
            "-strip",
            "-pointsize",
            "%%[fx:h*%s]" % (config["fontsize"]),
            "-annotate",
            config["offset"],
            config["copyright"],
            dest,
        ],
        check=True,
    )


## Main
def main(config_file):
    # Load config
    with open(config_file, "r", encoding="utf-8") as f:
        read_data = f.read()
    config = yaml.safe_load(read_data)

    src = os.path.realpath(os.path.expanduser(config["obsidian_folder"]))
    dest = os.path.realpath(os.path.expanduser(config["quartz_folder"]))
    if not os.path.isdir(src):
        raise ValueError(f"Obsidian vault directory does not exist: {src}")
    if os.path.commonpath((src, dest)) in (src, dest):
        raise ValueError("The Obsidian and Quartz directories must not overlap")

    # Set up logging to both file and console
    log_file = os.path.expanduser(config["log_file"])
    logger = logging.getLogger()
    logger.setLevel(logging.DEBUG)
    
    # File handler with timestamps
    os.makedirs(os.path.dirname(log_file) or ".", exist_ok=True)
    file_handler = logging.FileHandler(log_file)
    file_handler.setLevel(logging.DEBUG)
    file_formatter = logging.Formatter("%(asctime)s - %(message)s")
    file_handler.setFormatter(file_formatter)
    
    # Console handler without timestamps  
    console_handler = logging.StreamHandler()
    console_handler.setLevel(logging.DEBUG)
    console_formatter = logging.Formatter("%(message)s")
    console_handler.setFormatter(console_formatter)
    
    logger.addHandler(file_handler)
    logger.addHandler(console_handler)
    
    logging.info("Starting Obsidian-Quartz sync...")

    # Read and validate the entire publish list before changing the destination.
    logging.info(f"Scanning for markdown files in: {src}")
    md_files = [file for file in walk_files(src) if file.endswith(".md")]
    if not md_files:
        raise ValueError(f"No markdown files found in the Obsidian vault: {src}")
    notes = {}
    assets = {}
    for md in md_files:
        should_publish, links = find_publish_mds(md, config["ignore_folders"])
        if not should_publish:
            continue
        if os.path.commonpath((src, os.path.realpath(md))) != src:
            raise ValueError(f"Note is outside the vault: {md}")
        notes[os.path.join(dest, os.path.relpath(md, src))] = public_text(md)
        for link in links:
            asset = find_asset(src, link)
            assets[os.path.join(dest, os.path.relpath(asset, src))] = asset

    watermark = config.get("watermark")
    for asset in assets.values():
        kind = "pdf" if asset.endswith(".pdf") else "img"
        if not watermark or not watermark.get(kind):
            raise ValueError(f"Missing watermark.{kind} configuration for {asset}")

    previous = {file for file in walk_files(dest) if os.path.isfile(file)} if os.path.exists(dest) else set()
    for target, text in notes.items():
        content = text.encode("utf-8")
        if target in previous and not os.path.islink(target) and Path(target).read_bytes() == content:
            continue
        write_output(dest, target, lambda file: file.write_bytes(content))
        logging.info("Published %s", os.path.relpath(target, dest))

    for target, asset in assets.items():
        if target in previous and not os.path.islink(target) and os.path.getmtime(asset) <= os.path.getmtime(target):
            continue
        write_output(dest, target, lambda file: copy_assets(asset, file, watermark))
        logging.info("Published asset %s", os.path.relpath(target, dest))

    for target in sorted(previous - notes.keys() - assets.keys()):
        os.remove(target)
        logging.info("Deleted %s", os.path.relpath(target, dest))
    logging.info("Sync complete: %d published notes, %d assets", len(notes), len(assets))

# get path
if __name__ == "__main__":
    # get argument
    if len(sys.argv) == 1:
        config_file = os.path.expanduser(config_default)
    elif len(sys.argv) == 2:
        config_file = os.path.expanduser(sys.argv[1])         
    else:
        print("Usage: obsidian-quartz-sync <config-path>")
        sys.exit(1)

    # check if config file exists
    if not os.path.exists(config_file):
        print(config_file)
        print("Config file does not exist")
        sys.exit(1)

    # run main
    try:
        main(config_file)
    except (OSError, ValueError, subprocess.CalledProcessError, yaml.YAMLError) as error:
        sys.exit(f"Quartz sync failed: {error}")
