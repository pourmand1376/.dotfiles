import fcntl
from pathlib import Path
import runpy
import tempfile
import unittest
from unittest.mock import Mock, patch


SCRIPT = Path(__file__).resolve().parents[1] / "check_electricity.py"


class ElectricitySyncTest(unittest.TestCase):
    def test_overlapping_sync_skips_calendar(self):
        with tempfile.TemporaryDirectory() as directory, patch.dict("os.environ", {
            "ELEC_STATE_DIR": directory, "ELEC_BILL_ID": "fixture", "ELEC_TOKEN": "fixture",
            "ELEC_DRY_RUN": "0",
        }):
            main = runpy.run_path(str(SCRIPT))["main"]
            fetch = Mock(return_value=[{
                "outage_date": "1405/09/08", "outage_start_time": "11:00",
                "outage_stop_time": "12:00", "tracking_code": "fixture-event",
            }])
            add = Mock()
            main.__globals__.update(fetch_blackouts=fetch, add_event=add, log=Mock())

            with (Path(directory) / "sync.lock").open("a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                main()
                fetch.assert_not_called()
                add.assert_not_called()

            main()
            main()
            add.assert_called_once()
