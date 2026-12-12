#!/usr/bin/env python3
"""Read-only local checks for a NOYRO .app or .xcarchive. Does not upload or contact Apple."""
import argparse
from pathlib import Path
import plistlib
import subprocess
from urllib.parse import urlsplit


def plist(path):
    with path.open('rb') as stream:
        return plistlib.load(stream)


def public_url(value):
    try:
        parts = urlsplit(value)
        host = parts.hostname or ''
        return (parts.scheme == 'https' and '.' in host and parts.username is None
                and parts.password is None and not host.endswith(('.invalid', '.local', '.test'))
                and host not in ('example.com', 'example.net', 'example.org', '127.0.0.1'))
    except ValueError:
        return False


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('bundle', type=Path)
args = parser.parse_args()
app = args.bundle
if app.suffix == '.xcarchive':
    app = app / 'Products/Applications/NOYRO.app'
widget = app / 'PlugIns/NoyroWidgets.appex'
errors = []
warnings = []


def require(condition, note):
    if not condition:
        errors.append(note)


def verify_target(path, expected_id, expected_reasons):
    info = plist(path / 'Info.plist')
    require(info['CFBundleIdentifier'] == expected_id, f'{path.name}: Bundle-ID prüfen')
    require(not info.get('NSAppTransportSecurity', {}).get('NSAllowsArbitraryLoads'), 'ATS-Ausnahme')
    manifest = plist(path / 'PrivacyInfo.xcprivacy')
    require(manifest.get('NSPrivacyTracking') is False, f'{path.name}: Tracking-Angabe prüfen')
    reasons = {reason for item in manifest['NSPrivacyAccessedAPITypes']
               if item['NSPrivacyAccessedAPIType'] == 'NSPrivacyAccessedAPICategoryUserDefaults'
               for reason in item['NSPrivacyAccessedAPITypeReasons']}
    require(expected_reasons <= reasons, f'{path.name}: UserDefaults-Gründe fehlen')
    if 'iPhoneOS' in info.get('CFBundleSupportedPlatforms', []):
        result = subprocess.run(['codesign', '-d', '--entitlements', ':-', str(path)], capture_output=True)
        rights = plistlib.loads(result.stdout) if result.stdout else {}
        require('group.de.noyro.focus' in rights.get('com.apple.security.application-groups', []),
                f'{path.name}: signierte App Group fehlt')
        if expected_id == 'de.noyro.focus':
            require('Default' in rights.get('com.apple.developer.applesignin', []),
                    'Mit Apple anmelden fehlt in der Signatur')
        require(not rights.get('get-task-allow'), f'{path.name}: Debug-Entitlement aktiv')
        require(bool(rights.get('com.apple.developer.team-identifier')), f'{path.name}: Team fehlt')
        require(subprocess.run(['codesign', '--verify', '--strict', str(path)]).returncode == 0,
                f'{path.name}: ungültige Signatur')
    return info


try:
    main = verify_target(app, 'de.noyro.focus', {'CA92.1', '1C8F.1'})
    ext = verify_target(widget, main['CFBundleIdentifier'] + '.widgets', {'1C8F.1'})
    require('iPhoneOS' in main.get('CFBundleSupportedPlatforms', []), 'Gerätearchiv statt Simulator-Build erforderlich')
    for key in ['CFBundleVersion', 'CFBundleShortVersionString']:
        require(main.get(key) and main[key] == ext.get(key), f'{key}: Versionen abgleichen')
    require(main.get('ITSAppUsesNonExemptEncryption') is False, 'Verschlüsselungsangabe neu prüfen')
    require('UILaunchScreen' in main and 'CFBundleIcons' in main, 'Startbildschirm oder App-Icon fehlt')
    require(not any(app.rglob('*.storekit')) and not any(app.rglob('*.xctest')), 'Testinhalt im Bundle')
    schemes = {entry for group in main.get('CFBundleURLTypes', []) for entry in group.get('CFBundleURLSchemes', [])}
    require({'noyro', main['CFBundleIdentifier']} <= schemes, 'Aufgaben- oder E-Mail-Rücksprung fehlt')
    google = main.get('NoyroGoogleClientID', '')
    require(google.endswith('.apps.googleusercontent.com') and '.'.join(reversed(google.split('.'))) in schemes,
            'Google-Client-ID und Rücksprung abgleichen')
    require(not any(p.suffix.lower() in {'.p8', '.p12', '.pem', '.key'} for p in app.rglob('*')),
            'Potenzieller privater Schlüssel im Bundle')
    for key in ['NoyroPrivacyURL', 'NoyroSupportURL', 'NoyroTermsURL']:
        require(public_url(main.get(key, '')), f'{key}: öffentliche HTTPS-URL fehlt')
    if not public_url(main.get('NoyroImprintURL', '')):
        warnings.append('NoyroImprintURL fehlt. Impressum für die Zielmärkte klären.')
        require(all(main.get('NoyroProvider' + key, '').strip() for key in ('Name', 'Street', 'City', 'Country')),
                'Anbieterangaben fehlen in Config/Provider.local.xcconfig')
except (OSError, KeyError, plistlib.InvalidFileException, ValueError) as error:
    errors.append(f'Bundle oder Manifest nicht lesbar: {error}')

for error in errors:
    print('OFFEN:', error)
for warning in warnings:
    print('HINWEIS:', warning)
print('Die Erreichbarkeit der Seiten, StoreKit-Sandbox, Metadaten und Review-Zugang separat prüfen.')
print('Lokale Prüfungen bestanden.' if not errors else 'Noch nicht einreichen.')
raise SystemExit(1 if errors else 0)
