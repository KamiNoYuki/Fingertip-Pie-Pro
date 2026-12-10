#!/usr/bin/env python3
"""按 Git Diff 自动判断需要执行哪些测试。

用法：
  python3 tool/select_tests.py                 # 对比 merge-base(main)...HEAD + 工作区改动
  python3 tool/select_tests.py --base HEAD~1   # 对比指定基线
  python3 tool/select_tests.py --all           # 全量（实际发现 test/ 下全部测试）

输出：要跑的测试文件列表（每行一个），以及验收分级建议。
退出码：0=有可跑的测试或无需测试；1=用法错误；2=无基线/映射异常（按全量回退并报错）。

映射规则（与仓库现有布局一致；未知模块一律保守全量回退）：
- lib/features/<f>/...        -> 该模块对应的测试文件（见 MODULE_TESTS）
- lib/core/...                -> test/core/** 核心单元测试 + Widget 套件
- lib/app/...                -> 全量回归（路由/入口/主题影响面广，见 WIDE_PREFIXES）
- lib/shared/...              -> 全量 Widget/流程测试（影响面广）
- test/** 本身改动            -> 只跑被改的测试文件；test/support/、test/goldens/、
                                 fixtures 改动 -> 全量（消费者太多，保守处理）
- android/、ios/、windows/、pubspec.*、assets -> 触发对应平台构建验证（不跑 FTL）
- docs/**、*.md                -> 无需测试
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

MODULE_TESTS = {
    "activity": [
        "test/activity_ranking_service_test.dart",
        "test/activity_domain_components_test.dart",
        "test/activity_page_test.dart",
        "test/activity_card_test.dart",
        "test/activity_card_golden_test.dart",
        "test/activity_detail_page_test.dart",
        "test/activity_detail_realtime_test.dart",
        "test/activity_parsing_test.dart",
        "test/enrollment_window_test.dart",
        "test/my_activities_concurrency_test.dart",
        "test/user_and_activity_repository_test.dart",
    ],
    "auth": [
        "test/auth_repository_test.dart",
        "test/app_flow_test.dart",
        "test/privacy_permission_test.dart",
    ],
    "profile": ["test/user_and_activity_repository_test.dart"],
    "network_inspector": ["test/network_inspector_page_test.dart"],
    "settings": ["test/settings_about_pages_test.dart", "test/update_check_test.dart"],
}

WIDGET_SUITE = [
    "test/activity_card_test.dart",
    "test/activity_page_test.dart",
    "test/activity_detail_page_test.dart",
    "test/app_flow_test.dart",
    "test/foundation_components_test.dart",
    "test/app_theme_test.dart",
    "test/update_check_test.dart",
]

# 影响面广的改动：扩大回归到全量
WIDE_PREFIXES = (
    "lib/core/network/",
    "lib/core/security/",
    "lib/app/router/",
    "lib/app/",
)


def discover_all_tests() -> list[str]:
    """实际发现 test/ 下全部 *_test.dart（--all 必须用它，不能写死清单）。"""
    return sorted(
        p.relative_to(ROOT).as_posix()
        for p in ROOT.glob("test/**/*_test.dart")
        if p.is_file()
    )


def _run_git(args: list[str]) -> list[str]:
    out = subprocess.run(
        ["git", "-c", "core.quotePath=false", *args],
        capture_output=True, encoding="utf-8", cwd=ROOT,
    )
    if out.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} 失败: {out.stderr.strip()}")
    return [line.strip() for line in out.stdout.splitlines() if line.strip()]


def changed_files(base: str) -> list[str]:
    """合并：merge-base 差异 + 工作区（暂存/未暂存）+ 未跟踪文件。

    只用 `git diff base...HEAD` 会漏掉尚未提交的工作区改动；
    删除的文件仍按原路径参与映射（映射只看路径不看存在），
    但输出的测试文件会过滤掉已不存在的。
    """
    try:
        merge_base = _run_git(["merge-base", base, "HEAD"])[0]
    except (RuntimeError, IndexError):
        raise RuntimeError(f"找不到基线 {base}（无 merge-base），请检查分支或用 --base 指定")
    files: set[str] = set()
    files.update(_run_git(["diff", "--name-only", f"{merge_base}...HEAD"]))
    files.update(_run_git(["diff", "--name-only"]))            # 未暂存
    files.update(_run_git(["diff", "--name-only", "--cached"]))  # 暂存
    for line in _run_git(["status", "--porcelain"]):
        # "?? path" 未跟踪；" D path" 已删除（diff 已覆盖，跳过即可）
        if line.startswith("?? "):
            files.add(line[3:].strip().strip('"'))
    return sorted(files)


def select(files: list[str]) -> tuple[set[str], list[str], str]:
    """返回 (测试文件集合, 平台构建提示列表, 原因说明)。"""
    tests: set[str] = set()
    builds: list[str] = []
    reason: list[str] = []
    all_tests = discover_all_tests()
    for path in files:
        f = path.replace("\\", "/")
        if f.startswith("test/") and f.endswith("_test.dart"):
            tests.add(f)
        elif f == "test/flutter_test_config.dart" or f.startswith(
            ("test/support/", "test/goldens/", "test/fixtures/")
        ):
            tests.update(all_tests)
            reason.append(f"{f} 改动影响全体测试，保守全量")
        elif f.startswith("lib/features/"):
            mod = f.split("/")[2]
            if mod in MODULE_TESTS:
                tests.update(MODULE_TESTS[mod])
                reason.append(f"业务模块 {mod}")
            else:
                tests.update(all_tests)
                reason.append(f"未知业务模块 {mod}，保守全量回退")
        elif f.startswith("lib/core/") or f.startswith("lib/app/"):
            # Codex 审核意见（2026-11-05）：宽回归检查不得嵌在 core 分支内，
            # 否则 lib/app/（含路由）改动永远走不到它。先判宽回归，再分 core/app。
            if f.startswith(WIDE_PREFIXES):
                tests.update(all_tests)
                reason.append("网络/安全/路由/app 改动，扩大全量回归")
            elif f.startswith("lib/core/"):
                tests.update(
                    [t for t in all_tests if t.startswith("test/core/")]
                    + WIDGET_SUITE
                )
                reason.append("core 改动，含核心单元测试 + Widget 套件")
            else:
                tests.update(WIDGET_SUITE)
                reason.append("app 改动，影响面广")
        elif f.startswith("lib/shared/"):
            tests.update(WIDGET_SUITE)
            reason.append("shared 改动，影响面广")
        elif f.startswith("android/") or f in ("pubspec.yaml", "pubspec.lock"):
            builds.append("flutter build apk --debug（本地构建验证，不提交 FTL）")
            reason.append("原生/依赖改动，需验证构建")
        elif f.startswith("ios/"):
            builds.append("flutter build ios --no-codesign（本地构建验证）")
            reason.append("iOS 工程改动，需验证构建")
        elif f.startswith("windows/"):
            builds.append("flutter build windows（本地构建验证）")
            reason.append("Windows 工程改动，需验证构建")
        elif f.endswith(".md") or f.startswith("docs/"):
            continue
        else:
            tests.update(all_tests)
            reason.append(f"未分类文件 {f}，保守全量回退")
    # 只输出实际存在的测试文件（已删除的测试文件跑不了）
    tests = {t for t in tests if (ROOT / t).is_file()}
    return tests, sorted(set(builds)), "; ".join(sorted(set(reason)))


def main() -> int:
    base = "main"
    if "--all" in sys.argv:
        for t in discover_all_tests():
            print(t)
        print("# 验收：全量本地测试；通过= PASS，否则= FAIL；需真机才判 NEEDS_DEVICE_TEST")
        return 0
    if "--base" in sys.argv:
        base = sys.argv[sys.argv.index("--base") + 1]
    try:
        files = changed_files(base)
    except RuntimeError as e:
        print(f"# 错误：{e}", file=sys.stderr)
        print("# 按全量回退：", file=sys.stderr)
        for t in discover_all_tests():
            print(t)
        return 2
    if not files:
        print("# 无改动，无需测试")
        return 0
    tests, builds, reason = select(files)
    for t in sorted(tests):
        print(t)
    print(f"# 原因：{reason}")
    for b in builds:
        print(f"# 另需：{b}")
    print("# 验收：本地测试全过= PASS；有失败= FAIL；本地全过但涉及真机特有能力"
          "（相机/扫码/推送/原生插件/系统权限）= NEEDS_DEVICE_TEST")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
