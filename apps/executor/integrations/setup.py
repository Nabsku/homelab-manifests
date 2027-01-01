"""One-shot entry point, separate from the recurring app reconciler."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bootstrap
import writer
from deploy import require, unique_object


def main(root=Path('/bootstrap')):
    config = json.loads((root / 'identity.json').read_text(), object_pairs_hook=unique_object)
    password = (root / 'owner-password').read_text()
    require(set(config) <= {'owner_email', 'admin_email', 'organization_name', 'fresh',
                            'admin_only', 'adoption'}, 'Unknown identity field')
    save = None
    if config.get('admin_only') is not True:
        save = writer.login(*[(root / key).read_text().strip() for key in
                              ('project-id', 'client-id', 'client-secret')])
    bootstrap.bootstrap(config, password, save)
    print('Executor bootstrap request completed; verify membership after SSO')


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        sys.exit(f'Bootstrap failed: {type(error).__name__}')
