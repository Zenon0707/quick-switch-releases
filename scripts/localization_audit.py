#!/usr/bin/env python3
"""Offline audit for the project's existing Xcode String Catalogs."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PLACEHOLDER = re.compile(
    r'%%|%(?:(?P<position>\d+)\$)?[-+# 0]*\d*(?:\.\d+)?'
    r'(?P<type>(?:hh|ll|[hljztLq])?[@diuoxXfFeEgGaAcsp])'
    r'|(?P<named>%#@[\w.-]+@|\{[A-Za-z_][A-Za-z0-9_]*\})'
)


def placeholders(value: str) -> list[str]:
    arguments = []
    position = 0
    for match in PLACEHOLDER.finditer(value):
        if match.group('named'):
            arguments.append(match.group('named'))
        elif match.group('type'):
            position += 1
            arguments.append(f'{match.group("position") or position}:{match.group("type")}')
    return sorted(arguments)


def units(node, path=()):
    """Yield string units and their variation paths."""
    if not isinstance(node, dict):
        return
    if isinstance(node.get('value'), str):
        yield path, node
        return
    for key, value in node.items():
        if key not in ('stringUnit', 'variations'):
            yield from units(value, path + (key,))
        else:
            yield from units(value, path)


def source_units(entry):
    return dict(units(entry.get('localizations', {}).get('en', {})))


def audit_catalog(path: Path, baseline: Path | None, locale: str, errors: list[str], warnings: list[str]):
    try:
        data = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, json.JSONDecodeError) as exc:
        errors.append(f'{path}: cannot read valid JSON: {exc}')
        return
    if data.get('sourceLanguage', 'en').split('-')[0] != 'en':
        errors.append(f'{path}: expected canonical English sourceLanguage, got {data.get("sourceLanguage")!r}')
    strings = data.get('strings')
    if not isinstance(strings, dict):
        errors.append(f'{path}: missing strings object')
        return
    baseline_strings = {}
    if baseline:
        try:
            baseline_strings = json.loads(baseline.read_text(encoding='utf-8')).get('strings', {})
        except (OSError, json.JSONDecodeError) as exc:
            errors.append(f'{baseline}: cannot read baseline catalog: {exc}')
    for key, entry in strings.items():
        english_units = source_units(entry)
        loc = entry.get('localizations', {}).get(locale)
        if entry.get('shouldTranslate') is False:
            continue
        if not loc:
            warnings.append(f'{path}: missing {locale} translation: {key!r}')
            continue
        translated_units = dict(units(loc))
        if not translated_units:
            warnings.append(f'{path}: {locale} has no translated value: {key!r}')
            continue
        for variant, unit in translated_units.items():
            if 'plural' in variant:
                plural_index = variant.index('plural') + 1
                other = variant[:plural_index] + ('other',) + variant[plural_index + 1:]
                if other not in translated_units:
                    errors.append(f'{path}: {locale} plural missing required other form: {key!r} {variant}')
            else:
                other = variant
            source_unit = english_units.get(variant, english_units.get(other, english_units.get((), {})))
            source = source_unit.get('value', key)
            value = unit['value']
            if source == value or not value.strip():
                warnings.append(f'{path}: {locale} appears untranslated: {key!r} {variant}')
            expected = placeholders(source)
            if placeholders(value) != expected:
                errors.append(f'{path}: placeholder mismatch for {key!r} {variant}: source {expected}, translation {placeholders(value)}')
            if unit.get('state') in ('needs_review', 'new', 'stale'):
                warnings.append(f'{path}: {locale} state is {unit["state"]}: {key!r} {variant}')
    if baseline:
        for key in baseline_strings.keys() & strings.keys():
            old_source = {variant: unit['value'] for variant, unit in source_units(baseline_strings[key]).items()}
            new_source = {variant: unit['value'] for variant, unit in source_units(strings[key]).items()}
            if old_source != new_source:
                warnings.append(f'{path}: English source changed since baseline: {key!r}')
        for key in baseline_strings.keys() - strings.keys():
            warnings.append(f'{path}: source entry removed since baseline: {key!r}')
        for key in strings.keys() - baseline_strings.keys():
            warnings.append(f'{path}: source entry added since baseline: {key!r}')


def audit_resource_coverage(errors: list[str], warnings: list[str]):
    # All three shipped targets are included deliberately: the app catalog,
    # widget catalog, and each target's localized InfoPlist.strings.
    expected = [
        ROOT / 'CameraControlRouter/Localizable.xcstrings',
        ROOT / 'CameraControlRouterWidgetExtension/Localizable.xcstrings',
        ROOT / 'CameraControlRouter/nb.lproj/InfoPlist.strings',
        ROOT / 'CameraControlRouterCaptureExtension/nb.lproj/InfoPlist.strings',
    ]
    for path in expected:
        if not path.is_file():
            errors.append(f'missing localized resource for shipped target: {path.relative_to(ROOT)}')
    for path in expected[2:]:
        text = path.read_text(encoding='utf-8') if path.is_file() else ''
        if not text.strip():
            warnings.append(f'{path.relative_to(ROOT)} is empty; verify permission/system-facing strings are covered')


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--locale', default='nb', help='locale to audit (default: nb; does not add locales)')
    parser.add_argument('--baseline-dir', type=Path, help='optional directory mirroring catalog paths, for added/removed key reporting')
    args = parser.parse_args()
    catalogs = sorted(ROOT.glob('**/*.xcstrings'))
    errors: list[str] = []
    warnings: list[str] = []
    if not catalogs:
        errors.append('no String Catalogs found')
    for path in catalogs:
        baseline = args.baseline_dir / path.relative_to(ROOT) if args.baseline_dir else None
        audit_catalog(path, baseline if baseline and baseline.exists() else None, args.locale, errors, warnings)
    audit_resource_coverage(errors, warnings)
    print(f'Localization audit: {len(catalogs)} catalog(s), locale={args.locale}')
    for item in warnings:
        print('WARN:', item)
    for item in errors:
        print('ERROR:', item)
    print(f'{len(errors)} error(s), {len(warnings)} warning(s)')
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
