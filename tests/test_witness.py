#!/usr/bin/env python3
"""Check expression contexts in the hosted completion witness."""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / '.github/workflows/release-completion-witness.yml'


class WitnessTests(unittest.TestCase):
    def test_run_scripts_do_not_use_if_only_status_functions(self):
        text = WORKFLOW.read_text()
        runs = re.findall(r'^        run: \|\n((?:          .*\n|\s*\n)*)', text, re.M)
        self.assertGreaterEqual(len(runs), 2)
        for script in runs:
            for expr in re.findall(r'\$\{\{(.*?)\}\}', script, re.S):
                self.assertNotRegex(expr, r'\b(?:always|cancelled|success|failure)\s*\(',
                                    'status functions are unavailable in steps.run')


if __name__ == '__main__':
    unittest.main(verbosity=2)
