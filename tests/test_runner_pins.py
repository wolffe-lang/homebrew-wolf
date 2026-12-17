import re
import unittest
from pathlib import Path


WORKFLOWS = Path(__file__).resolve().parents[1] / '.github' / 'workflows'
JOBS = {
    'aur': ('install', 'live-drift', 'notify'),
    'doors-fresh': ('fresh',),
    'doors-unattended': ('aur-install', 'linuxbrew-install', 'sleep-alarm', 'notify'),
}


def job(workflow, name):
    text = (WORKFLOWS / f'{workflow}.yml').read_text().split('\njobs:\n', 1)[1]
    found = re.search(rf'^  {re.escape(name)}:\n(.*?)(?=^  [\w-]+:\n|\Z)', text, re.M | re.S)
    return found[1] if found else ''


class RunnerPins(unittest.TestCase):
    def test_linux_jobs_use_fixed_runners(self):
        for workflow, names in JOBS.items():
            for name in names:
                with self.subTest(workflow=workflow, job=name):
                    self.assertEqual(re.findall(r'^    runs-on: (\S+)\s*$', job(workflow, name), re.M),
                                     ['ubuntu-24.04'])

    def test_doors_pins_the_lobo_linux_matrix_row(self):
        found = re.findall(r'^\s+- \{ os: (ubuntu-\S+), formula: lobo \}\s*$', job('doors', 'install'), re.M)
        self.assertEqual(found, ['ubuntu-24.04'])


if __name__ == '__main__':
    unittest.main()
