#!/usr/bin/env python3
"""Check that each page of a static site is in the directory its canonical URL names.

Ghost gives every page its own canonical URL, so a mismatch suggests that another page was saved over it.
The exit status is 1 if the home page is wrong. Other mismatches only give a warning, because Ghost lets an author
set a different canonical URL on a post or page."""

import argparse
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urljoin, urlsplit


class CanonicalParser(HTMLParser):
    canonical = None

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'link' and self.canonical is None and 'canonical' in (attrs.get('rel') or '').lower().split():
            self.canonical = attrs.get('href')


def find_canonical(path):
    parser = CanonicalParser()
    parser.feed(path.read_text(encoding='utf-8', errors='replace'))
    return parser.canonical


def location(url):
    """The host and path of a URL, so that the protocol, query, escaping and a trailing slash don't matter"""
    parts = urlsplit(url)
    return parts.netloc.lower(), unquote(parts.path).rstrip('/')


def main(site_domain, site_dir):
    root = Path(site_dir)
    home = root / 'index.html'
    if not home.is_file():
        print(f'ERROR: there is no home page at {home}', file=sys.stderr)
        return 1
    home_ok = True
    for page in sorted(root.rglob('index.html')):
        directory = page.relative_to(root).parent
        if '.git' in directory.parts:
            continue
        expected = f'https://{site_domain}/' + ''.join(f'{part}/' for part in directory.parts)
        canonical = find_canonical(page)
        if canonical is None:
            if page == home:
                print('Warning: the home page has no canonical URL, so it could not be checked', file=sys.stderr)
        elif location(urljoin(expected, canonical)) != location(expected):
            home_ok = home_ok and page != home
            level = 'ERROR' if page == home else 'Warning'
            print(f'{level}: {page.relative_to(root)} has the canonical URL {canonical}, not {expected}', file=sys.stderr)
    return 0 if home_ok else 1


if __name__ == '__main__':
    arg_parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    arg_parser.add_argument('site_domain', help='domain that the static site is published at')
    arg_parser.add_argument('site_dir', help='directory that holds the static site')
    args = arg_parser.parse_args()
    sys.exit(main(args.site_domain, args.site_dir))
