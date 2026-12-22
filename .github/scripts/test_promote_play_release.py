import unittest

from promote_play_release import promotion_release


class PromotionReleaseTest(unittest.TestCase):
    def setUp(self):
        self.alpha = {
            "releases": [
                {"status": "completed", "versionCodes": ["20"], "name": "1.3.0"},
                {"status": "completed", "versionCodes": ["21"], "name": "1.3.1",
                 "releaseNotes": [{"language": "ru-RU", "text": "Исправления"}]},
            ]
        }
        self.production = {
            "releases": [{"status": "completed", "versionCodes": ["19"]}]
        }

    def test_promotes_latest_completed_bundle_and_notes(self):
        self.assertEqual(
            promotion_release(self.alpha, self.production, 21),
            {"status": "completed", "versionCodes": ["21"], "name": "1.3.1",
             "releaseNotes": [{"language": "ru-RU", "text": "Исправления"}]},
        )

    def test_rejects_older_alpha_bundle(self):
        with self.assertRaisesRegex(ValueError, "latest completed"):
            promotion_release(self.alpha, self.production, 20)

    def test_rejects_pending_production_release(self):
        self.production["releases"].append(
            {"status": "inProgress", "versionCodes": ["20"]}
        )
        with self.assertRaisesRegex(ValueError, "manual review"):
            promotion_release(self.alpha, self.production, 21)

    def test_rejects_duplicate_version_code(self):
        self.production["releases"][0]["versionCodes"] = ["21"]
        with self.assertRaisesRegex(ValueError, "must exceed"):
            promotion_release(self.alpha, self.production, 21)

    def test_rejects_multi_bundle_release(self):
        self.alpha["releases"][1]["versionCodes"].append("22")
        with self.assertRaisesRegex(ValueError, "one bundle"):
            promotion_release(self.alpha, self.production, 21)


if __name__ == "__main__":
    unittest.main()
