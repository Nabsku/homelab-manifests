import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

source = Path(__file__).resolve().parents[1] / 'apps/executor/integrations/setup.py'
spec = importlib.util.spec_from_file_location('setup_entry', source)
entry = importlib.util.module_from_spec(spec)
spec.loader.exec_module(entry)


class EntryTests(unittest.TestCase):
    @patch.object(entry.writer, 'login')
    @patch.object(entry.bootstrap, 'bootstrap')
    def test_isolate_membership_only(self, bootstrap, login):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'owner-password').write_text('test password')
            config = {'admin_only': True, 'adoption': {'organization_id': 'org', 'owner_user_id': 'user'}}
            (root / 'identity.json').write_text(json.dumps(config))
            entry.main(root)
            login.assert_not_called()
            bootstrap.assert_called_once_with(config, 'test password', None)

    @patch.object(entry.writer, 'login')
    @patch.object(entry.bootstrap, 'bootstrap')
    def test_authenticate_before_setup(self, bootstrap, login):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'identity.json').write_text('{"fresh":true}')
            for key in ('owner-password', 'project-id', 'client-id', 'client-secret'):
                (root / key).write_text(key)
            login.side_effect = RuntimeError('denied')
            with self.assertRaises(RuntimeError):
                entry.main(root)
            bootstrap.assert_not_called()
            login.side_effect = None
            entry.main(root)
            bootstrap.assert_called_once_with({'fresh': True}, 'owner-password', login.return_value)
