#!/usr/bin/env python3
"""Generate SupplementWatch.xcodeproj from sources (no XcodeGen required)."""
from __future__ import annotations

import os
import uuid
from pathlib import Path

IOS_ROOT = Path(__file__).resolve().parent
APP_DIR = IOS_ROOT / "SupplementWatch"
OUT = IOS_ROOT / "SupplementWatch.xcodeproj" / "project.pbxproj"


def uid() -> str:
    return uuid.uuid4().hex[:24].upper()


def main() -> None:
    swift_files = sorted(
        str(p.relative_to(IOS_ROOT)).replace("\\", "/")
        for p in APP_DIR.rglob("*.swift")
    )
    resource_files: list[str] = []
    resources_dir = APP_DIR / "Resources"
    assets_catalog = resources_dir / "Assets.xcassets"
    if assets_catalog.is_dir():
        resource_files.append(
            str(assets_catalog.relative_to(IOS_ROOT)).replace("\\", "/")
        )
    storekit = resources_dir / "StoreKit.storekit"
    if storekit.is_file():
        resource_files.append(str(storekit.relative_to(IOS_ROOT)).replace("\\", "/"))
    privacy_manifest = resources_dir / "PrivacyInfo.xcprivacy"
    if privacy_manifest.is_file():
        resource_files.append(str(privacy_manifest.relative_to(IOS_ROOT)).replace("\\", "/"))

    ids = {k: uid() for k in [
        "project", "target", "product", "sources", "frameworks", "resources",
        "pkgref", "pkgdep", "pkgdep_build", "proj_dbg", "proj_rel", "tgt_dbg", "tgt_rel",
        "main_grp", "app_grp", "views_grp", "services_grp", "resources_grp", "prod_grp",
        "proj_bcl", "tgt_bcl",
    ]}
    file_ids = {f: (uid(), uid()) for f in swift_files}
    resource_ids = {f: (uid(), uid()) for f in resource_files}

    o: list[str] = []
    o.append("// !$*UTF8*$!")
    o.append("{")
    o.append("\tarchiveVersion = 1;")
    o.append("\tclasses = {};")
    o.append("\tobjectVersion = 60;")
    o.append("\tobjects = {")

    o.append("\n/* Begin PBXBuildFile section */")
    for f, (_, bf) in file_ids.items():
        name = os.path.basename(f)
        fr = file_ids[f][0]
        o.append(f"\t\t{bf} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {name} */; }};")
    o.append(
        f'\t\t{ids["pkgdep_build"]} /* SupplementWatchCore in Frameworks */ = '
        f'{{isa = PBXBuildFile; productRef = {ids["pkgdep"]} /* SupplementWatchCore */; }};'
    )
    for f, (_, bf) in resource_ids.items():
        name = os.path.basename(f)
        fr = resource_ids[f][0]
        o.append(f"\t\t{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {name} */; }};")
    o.append("/* End PBXBuildFile section */")

    o.append("\n/* Begin PBXFileReference section */")
    o.append(
        f'\t\t{ids["product"]} /* SupplementWatch.app */ = {{isa = PBXFileReference; '
        f'explicitFileType = wrapper.application; includeInIndex = 0; path = SupplementWatch.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
    )
    for f, (fr, _) in file_ids.items():
        name = os.path.basename(f)
        o.append(
            f"\t\t{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; "
            f'path = "{f}"; sourceTree = SOURCE_ROOT; }};'
        )
    for f, (fr, _) in resource_ids.items():
        name = os.path.basename(f)
        if f.endswith(".xcassets"):
            o.append(
                f'\t\t{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; '
                f'path = "{f}"; sourceTree = SOURCE_ROOT; }};'
            )
        elif f.endswith(".storekit"):
            o.append(
                f'\t\t{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = text; '
                f'path = "{f}"; sourceTree = SOURCE_ROOT; }};'
            )
        elif f.endswith(".xcprivacy"):
            o.append(
                f'\t\t{fr} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = text.plist; '
                f'path = "{f}"; sourceTree = SOURCE_ROOT; }};'
            )
        else:
            o.append(
                f'\t\t{fr} /* {name} */ = {{isa = PBXFileReference; path = "{f}"; sourceTree = SOURCE_ROOT; }};'
            )
    o.append("/* End PBXFileReference section */")

    o.append("\n/* Begin PBXFrameworksBuildPhase section */")
    o.append(f"\t\t{ids['frameworks']} /* Frameworks */ = {{")
    o.append("\t\t\tisa = PBXFrameworksBuildPhase;")
    o.append("\t\t\tbuildActionMask = 2147483647;")
    o.append("\t\t\tfiles = (")
    o.append(f'\t\t\t\t{ids["pkgdep_build"]} /* SupplementWatchCore in Frameworks */,')
    o.append("\t\t\t);")
    o.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    o.append("\t\t};")
    o.append("/* End PBXFrameworksBuildPhase section */")

    o.append("\n/* Begin PBXGroup section */")
    view_refs = [file_ids[f][0] for f in swift_files if "/Views/" in f]
    svc_refs = [file_ids[f][0] for f in swift_files if "/Services/" in f]
    root_refs = [file_ids[f][0] for f in swift_files if "/Views/" not in f and "/Services/" not in f]

    o.append(f"\t\t{ids['prod_grp']} /* Products */ = {{isa = PBXGroup; children = ({ids['product']} /* SupplementWatch.app */); name = Products; sourceTree = \"<group>\"; }};")
    o.append(f"\t\t{ids['views_grp']} /* Views */ = {{isa = PBXGroup; children = ({', '.join(view_refs)}); name = Views; sourceTree = \"<group>\"; }};")
    o.append(f"\t\t{ids['services_grp']} /* Services */ = {{isa = PBXGroup; children = ({', '.join(svc_refs)}); name = Services; sourceTree = \"<group>\"; }};")
    resource_refs = [resource_ids[f][0] for f in resource_files if f.endswith((".xcassets", ".storekit"))]
    if resource_refs:
        o.append(
            f"\t\t{ids['resources_grp']} /* Resources */ = {{isa = PBXGroup; children = ({', '.join(resource_refs)}); "
            f'name = Resources; path = SupplementWatch/Resources; sourceTree = SOURCE_ROOT; }};'
        )
    group_children = root_refs + [ids["views_grp"], ids["services_grp"]]
    if resource_refs:
        group_children.append(ids["resources_grp"])
    o.append(
        f"\t\t{ids['app_grp']} /* SupplementWatch */ = {{isa = PBXGroup; children = "
        f"({', '.join(group_children)}); "
        f'name = SupplementWatch; path = SupplementWatch; sourceTree = "<group>"; }};'
    )
    o.append(
        f"\t\t{ids['main_grp']} = {{isa = PBXGroup; children = ({ids['app_grp']} /* SupplementWatch */, {ids['prod_grp']} /* Products */); sourceTree = \"<group>\"; }};"
    )
    o.append("/* End PBXGroup section */")

    o.append("\n/* Begin PBXNativeTarget section */")
    o.append(f"\t\t{ids['target']} /* SupplementWatch */ = {{")
    o.append("\t\t\tisa = PBXNativeTarget;")
    o.append(f"\t\t\tbuildConfigurationList = {ids['tgt_bcl']} /* Build configuration list for PBXNativeTarget \"SupplementWatch\" */;")
    o.append(f"\t\t\tbuildPhases = ({ids['sources']} /* Sources */, {ids['frameworks']} /* Frameworks */, {ids['resources']} /* Resources */);")
    o.append("\t\t\tbuildRules = ();")
    o.append("\t\t\tdependencies = ();")
    o.append("\t\t\tname = SupplementWatch;")
    o.append(f"\t\t\tpackageProductDependencies = ({ids['pkgdep']} /* SupplementWatchCore */);")
    o.append("\t\t\tproductName = SupplementWatch;")
    o.append(f"\t\t\tproductReference = {ids['product']} /* SupplementWatch.app */;")
    o.append('\t\t\tproductType = "com.apple.product-type.application";')
    o.append("\t\t};")
    o.append("/* End PBXNativeTarget section */")

    o.append("\n/* Begin PBXProject section */")
    o.append(f"\t\t{ids['project']} /* Project object */ = {{")
    o.append("\t\t\tisa = PBXProject;")
    o.append(f"\t\t\tbuildConfigurationList = {ids['proj_bcl']} /* Build configuration list for PBXProject \"SupplementWatch\" */;")
    o.append('\t\t\tcompatibilityVersion = "Xcode 15.0";')
    o.append("\t\t\tdevelopmentRegion = en;")
    o.append("\t\t\thasScannedForEncodings = 0;")
    o.append("\t\t\tknownRegions = (en, Base);")
    o.append(f"\t\t\tmainGroup = {ids['main_grp']};")
    o.append(f"\t\t\tpackageReferences = ({ids['pkgref']} /* XCLocalSwiftPackageReference \"../SupplementWatchCore\" */);")
    o.append(f"\t\t\tproductRefGroup = {ids['prod_grp']} /* Products */;")
    o.append('\t\t\tprojectDirPath = "";')
    o.append('\t\t\tprojectRoot = "";')
    o.append(f"\t\t\ttargets = ({ids['target']} /* SupplementWatch */);")
    o.append("\t\t};")
    o.append("/* End PBXProject section */")

    o.append("\n/* Begin PBXResourcesBuildPhase section */")
    o.append(f"\t\t{ids['resources']} /* Resources */ = {{")
    o.append("\t\t\tisa = PBXResourcesBuildPhase;")
    o.append("\t\t\tbuildActionMask = 2147483647;")
    o.append("\t\t\tfiles = (")
    for f, (_, bf) in resource_ids.items():
        if f.endswith((".xcassets", ".storekit")):
            o.append(f"\t\t\t\t{bf} /* {os.path.basename(f)} in Resources */,")
    o.append("\t\t\t);")
    o.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    o.append("\t\t};")
    o.append("/* End PBXResourcesBuildPhase section */")

    o.append("\n/* Begin PBXSourcesBuildPhase section */")
    o.append(f"\t\t{ids['sources']} /* Sources */ = {{")
    o.append("\t\t\tisa = PBXSourcesBuildPhase;")
    o.append("\t\t\tbuildActionMask = 2147483647;")
    o.append("\t\t\tfiles = (")
    for f, (_, bf) in file_ids.items():
        o.append(f"\t\t\t\t{bf} /* {os.path.basename(f)} in Sources */,")
    o.append("\t\t\t);")
    o.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    o.append("\t\t};")
    o.append("/* End PBXSourcesBuildPhase section */")

    ios_common = [
        "IPHONEOS_DEPLOYMENT_TARGET = 17.0;",
        "SDKROOT = iphoneos;",
        "SWIFT_VERSION = 5.0;",
        "TARGETED_DEVICE_FAMILY = 1;",
    ]

    o.append("\n/* Begin XCBuildConfiguration section */")
    for cid, name, kind in [
        (ids["proj_dbg"], "Debug", "project"),
        (ids["proj_rel"], "Release", "project"),
        (ids["tgt_dbg"], "Debug", "target"),
        (ids["tgt_rel"], "Release", "target"),
    ]:
        o.append(f"\t\t{cid} /* {name} */ = {{")
        o.append("\t\t\tisa = XCBuildConfiguration;")
        o.append("\t\t\tbuildSettings = {")
        if kind == "project":
            o.append("\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;")
            o.append("\t\t\t\tCLANG_ENABLE_MODULES = YES;")
            if name == "Debug":
                o.append("\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;")
                o.append("\t\t\t\tENABLE_TESTABILITY = YES;")
                o.append("\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;")
                o.append("\t\t\t\tONLY_ACTIVE_ARCH = YES;")
                o.append("\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;")
                o.append("\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
            else:
                o.append("\t\t\t\tENABLE_NS_ASSERTIONS = NO;")
                o.append("\t\t\t\tVALIDATE_PRODUCT = YES;")
            for line in ios_common:
                o.append(f"\t\t\t\t{line}")
        else:
            if name == "Debug":
                o.append("\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
            o.append("\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
            o.append("\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
            o.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
            o.append("\t\t\t\tCURRENT_PROJECT_VERSION = 1;")
            o.append('\t\t\t\tDEVELOPMENT_TEAM = "";')
            o.append("\t\t\t\tENABLE_PREVIEWS = YES;")
            o.append("\t\t\t\tGENERATE_INFOPLIST_FILE = YES;")
            o.append('\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "Supplement Watch";')
            o.append(
                '\t\t\t\tINFOPLIST_KEY_NSCameraUsageDescription = "Scan supplement barcodes when you choose to add a product by barcode.";'
            )
            o.append('\t\t\t\tINFOPLIST_KEY_WorkerBaseURL = "";')
            o.append('\t\t\t\tINFOPLIST_KEY_WorkerRegistrationSecret = "";')
            o.append('\t\t\t\tINFOPLIST_KEY_UIBackgroundModes = "fetch remote-notification";')
            o.append(
                '\t\t\t\tINFOPLIST_KEY_BGTaskSchedulerPermittedIdentifiers = "com.supplementwatch.app.fda-refresh";'
            )
            o.append("\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;")
            o.append("\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;")
            o.append('\t\t\t\tLD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks");')
            o.append("\t\t\t\tMARKETING_VERSION = 1.0;")
            o.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.supplementwatch.app;")
            o.append('\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";')
            for line in ios_common:
                o.append(f"\t\t\t\t{line}")
        o.append("\t\t\t};")
        o.append(f"\t\t\tname = {name};")
        o.append("\t\t};")
    o.append("/* End XCBuildConfiguration section */")

    o.append("\n/* Begin XCConfigurationList section */")
    o.append(f"\t\t{ids['proj_bcl']} /* Build configuration list for PBXProject \"SupplementWatch\" */ = {{")
    o.append("\t\t\tisa = XCConfigurationList;")
    o.append("\t\t\tbuildConfigurations = (")
    o.append(f"\t\t\t\t{ids['proj_dbg']} /* Debug */,")
    o.append(f"\t\t\t\t{ids['proj_rel']} /* Release */,")
    o.append("\t\t\t);")
    o.append("\t\t\tdefaultConfigurationIsVisible = 0;")
    o.append("\t\t\tdefaultConfigurationName = Release;")
    o.append("\t\t};")
    o.append(f"\t\t{ids['tgt_bcl']} /* Build configuration list for PBXNativeTarget \"SupplementWatch\" */ = {{")
    o.append("\t\t\tisa = XCConfigurationList;")
    o.append("\t\t\tbuildConfigurations = (")
    o.append(f"\t\t\t\t{ids['tgt_dbg']} /* Debug */,")
    o.append(f"\t\t\t\t{ids['tgt_rel']} /* Release */,")
    o.append("\t\t\t);")
    o.append("\t\t\tdefaultConfigurationIsVisible = 0;")
    o.append("\t\t\tdefaultConfigurationName = Release;")
    o.append("\t\t};")
    o.append("/* End XCConfigurationList section */")

    o.append("\n/* Begin XCLocalSwiftPackageReference section */")
    o.append(f'\t\t{ids["pkgref"]} /* XCLocalSwiftPackageReference "../SupplementWatchCore" */ = {{')
    o.append("\t\t\tisa = XCLocalSwiftPackageReference;")
    o.append('\t\t\trelativePath = ../SupplementWatchCore;')
    o.append("\t\t};")
    o.append("/* End XCLocalSwiftPackageReference section */")

    o.append("\n/* Begin XCSwiftPackageProductDependency section */")
    o.append(f'\t\t{ids["pkgdep"]} /* SupplementWatchCore */ = {{')
    o.append("\t\t\tisa = XCSwiftPackageProductDependency;")
    o.append(f'\t\t\tpackage = {ids["pkgref"]} /* XCLocalSwiftPackageReference "../SupplementWatchCore" */;')
    o.append("\t\t\tproductName = SupplementWatchCore;")
    o.append("\t\t};")
    o.append("/* End XCSwiftPackageProductDependency section */")

    o.append("\t};")
    o.append(f"\trootObject = {ids['project']} /* Project object */;")
    o.append("}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(o) + "\n", encoding="utf-8")
    workspace = OUT.parent / "project.xcworkspace" / "contents.xcworkspacedata"
    workspace.parent.mkdir(parents=True, exist_ok=True)
    workspace.write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<Workspace version="1.0">\n'
        '   <FileRef location="self:"></FileRef>\n'
        '</Workspace>\n',
        encoding="utf-8",
    )
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    main()