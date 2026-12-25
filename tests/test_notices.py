#!/usr/bin/env python3
"""Every release archive carries THIRD-PARTY-NOTICES. Offline; the fixture product and helpers are test_release's own."""
import hashlib
import json
from pathlib import Path
import re
import runpy
import shutil
import sys
import tarfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test_release

ROOT = test_release.ROOT
CARRIED = ROOT / 'notices/RUNTIME-NOTICES'
LINUX, MAC = 'x86_64-unknown-linux-gnu', 'aarch64-apple-darwin'
NAME = 'THIRD-PARTY-NOTICES'


class NoticesTests(unittest.TestCase):
    setUp = test_release.ReleaseTests.setUp
    tearDown = test_release.ReleaseTests.tearDown
    save = test_release.ReleaseTests.save
    call = test_release.ReleaseTests.call

    def build(self, host=LINUX, ok=True):
        return self.call('build', '--tag', 'v0.1.0', '--host', host, '--test-host', ok=ok)

    def smoke(self, host=LINUX, ok=True):
        return self.call('smoke', '--tag', 'v0.1.0', '--host', host, '--artifacts', str(self.root / 'target/dist'), '--test-host', ok=ok)

    def read(self, name, host=LINUX):
        with tarfile.open(self.root / f'target/dist/example-0.1.0-{host}.tar.gz') as t:
            return t.extractfile(f'example-0.1.0-{host}/{name}').read()

    def repack(self, change, host=LINUX):
        """Unpacks the built archive, lets CHANGE edit its directory, and packs it with a fresh, matching sidecar."""
        archive = self.root / f'target/dist/example-0.1.0-{host}.tar.gz'
        work = self.root / 'repack'
        shutil.rmtree(work, ignore_errors=True)
        with tarfile.open(archive) as t:
            t.extractall(work, filter='data')
        top = work / f'example-0.1.0-{host}'
        change(top)
        runpy.run_path(str(test_release.RELEASE))['pack'](top, archive)
        Path(str(archive) + '.sha256').write_text(f'{hashlib.sha256(archive.read_bytes()).hexdigest()}  {archive.name}\n')

    def wolf(self, line):
        (self.root / 'wolf-toolchain.toml').write_text(f'[wolf]\nversion_line = "{line}"\n')
        (self.root / '.wolf-bin/wolf').write_text(f'#!/bin/sh\nprintf "{line}\\n"\n')

    def test_the_archive_carries_the_runtime_notices(self):
        for host in (LINUX, MAC):
            self.build(host)
            text = self.read(NAME, host)
            self.assertTrue(CARRIED.read_bytes() in text, 'the runtime notices are not in it whole')
            self.assertEqual(b'NOTICES FOR THE C START FILES' in text, host == LINUX)
            record = json.loads(self.read('BUILD.json', host))['notices']
            self.assertEqual(record['sha256'], hashlib.sha256(text).hexdigest())
            self.assertEqual(record['runtime_sha256'], hashlib.sha256(CARRIED.read_bytes()).hexdigest())
            self.assertIn('PASS release-notices', self.smoke(host))

    def test_smoke_refuses_an_archive_without_the_file(self):
        self.build()
        self.repack(lambda top: (top / NAME).unlink())
        self.assertIn('FAIL release-notices', self.smoke(ok=False))

    def test_smoke_refuses_an_archive_whose_record_has_no_notices(self):
        self.build()

        def drop(top):
            record = json.loads((top / 'BUILD.json').read_text())
            del record['notices']
            (top / 'BUILD.json').write_text(json.dumps(record))
        self.repack(drop)
        self.assertIn('FAIL release-notices', self.smoke(ok=False))

    def test_smoke_refuses_altered_runtime_notices_even_with_a_matching_record(self):
        self.build()

        def alter(top):
            data = (top / NAME).read_bytes().replace(b'Copyright (c) 2015 Andrew Gallant', b'Copyright (c) 2015 Somebody Else!', 1)
            (top / NAME).write_bytes(data)
            record = json.loads((top / 'BUILD.json').read_text())
            record['notices']['sha256'] = hashlib.sha256(data).hexdigest()
            (top / 'BUILD.json').write_text(json.dumps(record))
        self.repack(alter)
        self.assertIn('FAIL release-notices', self.smoke(ok=False))

    def test_a_linux_archive_needs_the_start_file_notices(self):
        self.build()

        def cut(top):
            data = (top / NAME).read_bytes().replace(b'NOTICES FOR THE C START FILES', b'NOTICES FOR SOMETHING ELSE...', 1)
            (top / NAME).write_bytes(data)
            record = json.loads((top / 'BUILD.json').read_text())
            record['notices']['sha256'] = hashlib.sha256(data).hexdigest()
            (top / 'BUILD.json').write_text(json.dumps(record))
        self.repack(cut)
        self.assertIn('FAIL release-notices', self.smoke(ok=False))

    def test_a_compiler_with_no_known_notices_is_refused(self):
        self.wolf('wolf 9.9.9 (test)')
        out = self.build(ok=False)
        self.assertIn('FAIL release-notices', out)
        self.assertIn('9.9.9', out)

    def test_the_toolchains_own_notices_win(self):
        self.wolf('wolf 9.9.9 (test)')
        (self.root / '.wolf-bin/RUNTIME-NOTICES').write_text('NOTICES FOR THE WOLF RUNTIME\nof wolf 9.9.9\n')
        self.build()
        text = self.read(NAME)
        self.assertTrue(b'of wolf 9.9.9\n' in text)
        self.assertFalse(CARRIED.read_bytes() in text)
        self.assertEqual(json.loads(self.read('BUILD.json'))['notices']['runtime_from'], 'toolchain')
        self.smoke()

    def test_a_products_own_notices_are_added(self):
        self.config['notices'] = ['notices/TABLES.txt']
        self.save()
        (self.root / 'notices').mkdir()
        (self.root / 'notices/TABLES.txt').write_text('The tables come from somewhere.\n')
        self.build()
        self.assertTrue(b'\nThe tables come from somewhere.\n' in self.read(NAME))
        self.smoke()

    def test_a_missing_or_escaping_product_notice_is_refused(self):
        for path, why in (('notices/ABSENT.txt', 'FAIL release-notices'), ('../outside', 'path must stay inside its root')):
            self.config['notices'] = [path]
            self.save()
            self.assertIn(why, self.build(ok=False))

    def test_the_carried_file_is_the_pinned_one(self):
        pin = json.loads((ROOT / 'notices/runtime.json').read_text())
        self.assertEqual(hashlib.sha256(CARRIED.read_bytes()).hexdigest(), pin['sha256'])
        self.assertEqual(pin['compilers'], [f'0.2.{n}' for n in range(36, 49)])
        for part in ('addr2line 0.25.1', 'object 0.37.3', 'memchr 2.7.6', 'miniz_oxide 0.8.9', 'adler2 2.0.1', 'compiler_builtins 0.1.160'):
            self.assertTrue(f'\n  {part}: '.encode() in CARRIED.read_bytes(), part)

    @unittest.skipUnless(shutil.which('dpkg'), 'only a Debian or Ubuntu system can name the owners of its start files')
    def test_the_build_images_start_files_are_named(self):
        text = runpy.run_path(str(test_release.RELEASE))['start_file_notices']()
        for name in ('Scrt1.o', 'crti.o', 'crtbeginS.o', 'crtendS.o', 'crtn.o', 'libc6-dev', 'RUNTIME LIBRARY EXCEPTION'):
            self.assertTrue(name in text, name)
        self.assertEqual(len(re.findall(r'GNU GENERAL PUBLIC LICENSE\n +Version 3, 29 June 2007', text)), 1)


class RecipeTests(unittest.TestCase):
    def recipes(self, product, **kw):
        generate = runpy.run_path(str(test_release.PACKAGE))['generate']
        got = generate(product, '0.1.0', dict(MAC_SHA256='1' * 64, LINUX_SHA256='2' * 64), **kw)
        return got[f'Formula/{product}.rb'].decode(), got[f'aur/{product}-bin/PKGBUILD'].decode()

    def test_recipes_install_the_notices(self):
        for product in ('den', 'paxage', 'pelt', 'boreutils'):
            formula, recipe = self.recipes(product)
            self.assertIn(f'"{NAME}"', formula, product)
            self.assertIn(f'install -Dm644 {NAME} "$pkgdir/usr/share/licenses/$pkgname/{NAME}"', recipe, product)

    def test_recipes_for_an_archive_without_the_file_do_not_name_it(self):
        for product in ('den', 'boreutils'):
            for text in self.recipes(product, notices=False):
                self.assertNotIn(NAME, text)
                self.assertNotIn('@@', text)

    def test_the_one_change_allowed_to_a_public_release_is_documented(self):
        text = re.sub(r'\s+', ' ', (ROOT / 'README.md').read_text())
        self.assertIn('The one exception to leaving a public release untouched is adding a notices file', text)


if __name__ == '__main__':
    unittest.main(verbosity=2)
