"""Integration tests for the HTTP dashboard and its Verilog process."""
import json
from functools import partial
from http.server import ThreadingHTTPServer
from pathlib import Path
import shutil
import sys
import tempfile
import threading
import unittest
from urllib.error import HTTPError
from urllib.request import urlopen

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from run import DashboardHandler, compile_simulation


class DashboardTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        binary = Path(cls.temp.name) / 'gui.vvp'
        compile_simulation(shutil.which('iverilog'), 'tb_obstacle_gui', binary)
        cls.server = ThreadingHTTPServer(('127.0.0.1', 0), partial(
            DashboardHandler, page=b'test', vvp=shutil.which('vvp'), binary=binary))
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
        cls.url = f'http://127.0.0.1:{cls.server.server_port}/api/measure?'

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join()
        cls.temp.cleanup()

    def test_examples(self):
        for speed, distance, level, brake in [
            (60, 35, 0, False), (60, 20, 2, False), (60, 9, 2, True),
            (80, 55, 0, False), (80, 40, 2, False), (80, 29, 2, True),
            (100, 75, 0, False), (100, 45, 1, False), (100, 44, 2, False),
            (100, 34, 2, True), (120, 34, 2, True),
        ]:
            with self.subTest(speed=speed, distance=distance):
                with urlopen(self.url + f'distance={distance}&speed={speed}') as response:
                    data = json.load(response)
                self.assertEqual(data['level'], level)
                self.assertTrue(data['valid'])
                self.assertEqual(data['outputs'][3:], [level == 2, brake])

    def test_missing_data(self):
        with urlopen(self.url + 'distance=5&speed=100&no_data=1') as response:
            data = json.load(response)
        self.assertFalse(data['valid'])
        self.assertEqual(data['outputs'], [False, True, True, False, False])

    def test_invalid_inputs(self):
        for query in ['distance=20', 'distance=-1&speed=60', 'distance=401&speed=60',
                      'distance=20&speed=301', 'distance=20&speed=-1',
                      'distance=1.5&speed=60', 'distance=20&speed=60&no_data=2']:
            with self.subTest(query=query), self.assertRaises(HTTPError) as error:
                urlopen(self.url + query)
            self.assertEqual(error.exception.code, 400)


if __name__ == '__main__':
    unittest.main()
