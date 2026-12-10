"""tool/select_tests.py 的自测（标准库 unittest）。

用法：python3 -m unittest discover -s tool/tests -v
覆盖：新增/删除/重命名/未知模块/工作区变化的固定变更列表；
所有输出的测试路径必须真实存在；选测结果必须包含原因。
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from select_tests import discover_all_tests, select  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent  # tool/tests/ -> 项目根目录


class SelectTestsTest(unittest.TestCase):
    def test_all_discovers_real_files(self):
        all_tests = discover_all_tests()
        self.assertGreater(len(all_tests), 6, "--all 不应只有 6 个 Widget 文件")
        for t in all_tests:
            self.assertTrue((ROOT / t).is_file(), f"输出的测试不存在：{t}")

    def test_activity_mapping_includes_new_samples(self):
        tests, _, _ = select(
            ["lib/features/activity/domain/activity_ranking_service.dart"]
        )
        for expected in (
            "test/activity_parsing_test.dart",
            "test/enrollment_window_test.dart",
            "test/activity_card_golden_test.dart",
            "test/my_activities_concurrency_test.dart",
        ):
            self.assertIn(expected, tests)

    def test_core_includes_core_unit_tests(self):
        tests, _, _ = select(["lib/core/network/dio_client.dart"])
        core_tests = [t for t in tests if t.startswith("test/core/")]
        self.assertTrue(core_tests, "core 改动应包含 test/core/ 单元测试")

    def test_unknown_module_falls_back_to_all(self):
        tests, _, reason = select(["lib/features/unknown_xyz/a.dart"])
        self.assertEqual(tests, set(discover_all_tests()))
        self.assertIn("保守全量", reason)

    def test_docs_need_no_tests(self):
        tests, builds, _ = select(["docs/legal/README.md", "README.md"])
        self.assertEqual(tests, set())
        self.assertEqual(builds, [])

    def test_test_file_change_runs_only_itself(self):
        tests, _, _ = select(["test/activity_card_test.dart"])
        self.assertEqual(tests, {"test/activity_card_test.dart"})

    def test_windows_path_is_normalized(self):
        tests, _, _ = select([r"test\activity_card_test.dart"])
        self.assertEqual(tests, {"test/activity_card_test.dart"})

    def test_support_change_runs_all(self):
        tests, _, _ = select(["test/support/stub_adapter.dart"])
        self.assertEqual(tests, set(discover_all_tests()))

    def test_deleted_test_file_is_not_listed(self):
        tests, _, _ = select(["test/does_not_exist_test.dart"])
        self.assertNotIn("test/does_not_exist_test.dart", tests)

    def test_app_router_change_triggers_full_regression(self):
        # Codex 审核意见：宽回归检查不得只嵌在 core 分支内，路由改动必须全量
        tests, _, _ = select(["lib/app/router/app_router.dart"])
        self.assertEqual(tests, set(discover_all_tests()))

    def test_android_change_requires_apk_build(self):
        _, builds, _ = select(["android/app/build.gradle.kts"])
        self.assertTrue(any("apk" in b for b in builds))


if __name__ == "__main__":
    unittest.main()
