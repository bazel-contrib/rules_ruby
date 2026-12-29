load(":bundle_install_coverage_tests.bzl", "bundle_install_coverage_test_suite")
load(":download_tests.bzl", "download_test_suite")
load(":jars_downloader_tests.bzl", "jars_downloader_test_suite")
load(":repository_proxy_tests.bzl", "repository_proxy_test_suite")
load(":toolchain_selection_tests.bzl", "toolchain_selection_test_suite")
load(":utils_tests.bzl", "utils_test_suite")

jars_downloader_test_suite()

repository_proxy_test_suite()

utils_test_suite()

toolchain_selection_test_suite()

download_test_suite()

bundle_install_coverage_test_suite(name = "bundle_install_data_without_coverage_test")
