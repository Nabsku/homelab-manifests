import unittest
from unittest.mock import patch

from check_tuppr import check


class UpgradeTest(unittest.TestCase):
    def test_patch_and_desired_state_correction_need_no_lookup(self) -> None:
        with patch("check_tuppr.fetch") as fetch:
            check("v1.37.4", "v1.37.5", "v1.14.8")
            check("v1.38.0", "v1.37.4", "v1.14.8")
            fetch.assert_not_called()

    def test_upgrade_follows_talos_dependency(self) -> None:
        for last in (37, 38, 39):
            with self.subTest(last=last), patch("check_tuppr.fetch") as fetch:
                fetch.side_effect = [
                    "github.com/siderolabs/go-kubernetes v0.2.41\n",
                    f'func (p *Path) IsSupported() bool {{\n switch p.String() {{\n case\n "1.37->1.{last}":\n return true\n }}\n}}',
                ]
                if last == 38:
                    check("v1.37.4", "v1.38.0", "v1.14.8")
                else:
                    with self.assertRaisesRegex(ValueError, "1.37->1.38"):
                        check("v1.37.4", "v1.38.0", "v1.14.8")
                self.assertEqual(fetch.call_args.args[1], "v0.2.41")

    def test_unknown_dependency_fails_closed(self) -> None:
        with patch("check_tuppr.fetch", return_value=""):
            with self.assertRaises(ValueError):
                check("v1.37.4", "v1.38.0", "v1.14.8")
