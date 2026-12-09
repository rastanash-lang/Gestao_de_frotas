import os
import re


def atualizar_manifest():
    manifest = "android/app/src/main/AndroidManifest.xml"
    if not os.path.exists(manifest):
        return

    with open(manifest, "r", encoding="utf-8") as f:
        c = f.read()

    perms = """
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
    """
    if "POST_NOTIFICATIONS" not in c:
        c = c.replace("<application", perms + "\n    <application")
    elif "android.permission.CAMERA" not in c:
        c = c.replace(
            "<application",
            '    <uses-permission android:name="android.permission.CAMERA"/>\n    <application',
        )

    mlkit_meta = """
        <meta-data
            android:name="com.google.mlkit.vision.DEPENDENCIES"
            android:value="barcode" />
    """
    if "com.google.mlkit.vision.DEPENDENCIES" not in c:
        c = c.replace("</application>", mlkit_meta + "\n    </application>")

    receivers = """
    <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
    <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
        <intent-filter>
            <action android:name="android.intent.action.BOOT_COMPLETED"/>
            <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
        </intent-filter>
    </receiver>
    """
    if "ScheduledNotificationReceiver" not in c:
        c = c.replace("</application>", receivers + "\n    </application>")

    with open(manifest, "w", encoding="utf-8") as f:
        f.write(c)


def criar_proguard_rules():
    os.makedirs("android/app", exist_ok=True)
    proguard_path = "android/app/proguard-rules.pro"
    rules = """# Regras para manter MLKit, CameraX e mobile_scanner no build Release
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class androidx.camera.** { *; }
-keep class dev.steenbakker.mobile_scanner.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn androidx.camera.**
"""
    with open(proguard_path, "w", encoding="utf-8") as f:
        f.write(rules)


def atualizar_app_gradle():
    criar_proguard_rules()

    for grad in ["android/app/build.gradle", "android/app/build.gradle.kts"]:
        if not os.path.exists(grad):
            continue

        with open(grad, "r", encoding="utf-8") as f:
            gc = f.read()

        is_kts = grad.endswith(".kts")

        gc = re.sub(r"compileSdk\s*=.*", "compileSdk = 36", gc)
        gc = re.sub(r"compileSdkVersion\s+.*", "compileSdkVersion 36", gc)
        gc = re.sub(r"targetSdk\s*=.*", "targetSdk = 36", gc)
        gc = re.sub(r"targetSdkVersion\s+.*", "targetSdkVersion 36", gc)

        if "coreLibraryDesugaring" not in gc:
            desug_dep = (
                '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
                if is_kts
                else '    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.4"'
            )
            desug_opt = (
                "isCoreLibraryDesugaringEnabled = true"
                if is_kts
                else "coreLibraryDesugaringEnabled true"
            )
            gc = re.sub(
                r"compileOptions\s*\{",
                f"compileOptions {{\n        {desug_opt}",
                gc,
            )
            if "dependencies {" in gc:
                gc = gc.replace("dependencies {", f"dependencies {{\n{desug_dep}")
            else:
                gc += f"\ndependencies {{\n{desug_dep}\n}}\n"

        # Empacota o leitor de barcode do MLKit localmente no APK
        if "com.google.mlkit:barcode-scanning" not in gc:
            mlkit_dep = (
                '    implementation("com.google.mlkit:barcode-scanning:17.3.0")'
                if is_kts
                else '    implementation "com.google.mlkit:barcode-scanning:17.3.0"'
            )
            if "dependencies {" in gc:
                gc = gc.replace("dependencies {", f"dependencies {{\n{mlkit_dep}")
            else:
                gc += f"\ndependencies {{\n{mlkit_dep}\n}}\n"

        # Garante regras do ProGuard no buildTypes release
        if "proguard-rules.pro" not in gc:
            proguard_cfg = (
                '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")'
                if is_kts
                else '            proguardFiles getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro"'
            )
            gc = re.sub(
                r"(release\s*\{)",
                f"\\1\n{proguard_cfg}",
                gc,
                count=1,
            )

        # Desabilita lintVitalAnalyzeRelease para evitar bug do Lint no JDK 17 (List.removeLast)
        if "checkReleaseBuilds" not in gc:
            lint_block = (
                "\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n"
                if is_kts
                else "\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n"
            )
            gc = re.sub(r"(android\s*\{)", f"\\1{lint_block}", gc, count=1)

        with open(grad, "w", encoding="utf-8") as f:
            f.write(gc)


def atualizar_root_gradle():
    root_grad_kts = "android/build.gradle.kts"
    root_grad_groovy = "android/build.gradle"
    marker = "// FORCE_COMPILE_SDK_36"

    if os.path.exists(root_grad_kts):
        with open(root_grad_kts, "r", encoding="utf-8") as f:
            rg = f.read()
        if marker not in rg:
            rg += f"""
{marker}
fun applyCompileSdk36(p: Project) {{
    val androidExt = p.extensions.findByName("android")
    if (androidExt != null) {{
        try {{
            val setCompileSdk = androidExt.javaClass.getMethod("setCompileSdk", Int::class.javaPrimitiveType)
            setCompileSdk.invoke(androidExt, 36)
        }} catch (_: Exception) {{
            try {{
                val setCompileSdkVersion = androidExt.javaClass.getMethod("compileSdkVersion", Int::class.javaPrimitiveType)
                setCompileSdkVersion.invoke(androidExt, 36)
            }} catch (_: Exception) {{}}
        }}
        try {{
            val getLint = androidExt.javaClass.getMethod("getLint")
            val lintObj = getLint.invoke(androidExt)
            lintObj.javaClass.getMethod("setCheckReleaseBuilds", Boolean::class.javaPrimitiveType).invoke(lintObj, false)
            lintObj.javaClass.getMethod("setAbortOnError", Boolean::class.javaPrimitiveType).invoke(lintObj, false)
        }} catch (_: Exception) {{}}
    }}
}}

subprojects {{
    if (state.executed) {{
        applyCompileSdk36(this)
    }} else {{
        afterEvaluate {{
            applyCompileSdk36(this)
        }}
    }}
}}
"""
            with open(root_grad_kts, "w", encoding="utf-8") as f:
                f.write(rg)

    elif os.path.exists(root_grad_groovy):
        with open(root_grad_groovy, "r", encoding="utf-8") as f:
            rg = f.read()
        if marker not in rg:
            rg += f"""
{marker}
def applyCompileSdk36Groovy(p) {{
    if (p.hasProperty("android")) {{
        p.android {{
            compileSdk 36
            lint {{
                checkReleaseBuilds false
                abortOnError false
            }}
        }}
    }}
}}

subprojects {{
    if (state.executed) {{
        applyCompileSdk36Groovy(project)
    }} else {{
        afterEvaluate {{
            applyCompileSdk36Groovy(project)
        }}
    }}
}}
"""
            with open(root_grad_groovy, "w", encoding="utf-8") as f:
                f.write(rg)


if __name__ == "__main__":
    atualizar_manifest()
    atualizar_app_gradle()
    atualizar_root_gradle()
