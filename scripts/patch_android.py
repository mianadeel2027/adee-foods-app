"""Patches the generated Android project: label, INTERNET permission and release signing."""
import pathlib
import re
import sys

root = pathlib.Path("android")
manifest = root / "app/src/main/AndroidManifest.xml"
m = manifest.read_text()
if "android.permission.INTERNET" not in m:
    m = m.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
m = re.sub(r'android:label="[^"]*"', 'android:label="Adee Foods"', m, count=1)
manifest.write_text(m)

kts = root / "app/build.gradle.kts"
groovy = root / "app/build.gradle"
if kts.exists():
    g = kts.read_text()
    block = '''
    signingConfigs {
        create("release") {
            val props = Properties()
            props.load(FileInputStream(rootProject.file("key.properties")))
            keyAlias = props.getProperty("keyAlias")
            keyPassword = props.getProperty("keyPassword")
            storeFile = file(props.getProperty("storeFile"))
            storePassword = props.getProperty("storePassword")
        }
    }
'''
    g = "import java.io.FileInputStream\nimport java.util.Properties\n" + g
    g = g.replace("android {", "android {" + block, 1)
    g = g.replace('signingConfigs.getByName("debug")', 'signingConfigs.getByName("release")')
    kts.write_text(g)
elif groovy.exists():
    g = groovy.read_text()
    block = '''
    signingConfigs {
        release {
            def props = new Properties()
            props.load(new FileInputStream(rootProject.file("key.properties")))
            keyAlias props['keyAlias']
            keyPassword props['keyPassword']
            storeFile file(props['storeFile'])
            storePassword props['storePassword']
        }
    }
'''
    g = g.replace("android {", "android {" + block, 1)
    g = g.replace("signingConfigs.debug", "signingConfigs.release")
    groovy.write_text(g)
else:
    sys.exit("No Android gradle file found")
print("Android project patched")

# Android lint "vital" crashes inside some plugins on new JDKs; it is not needed to produce the APK.
for name, snippet in (
    ("build.gradle.kts", '\nsubprojects {\n    tasks.configureEach {\n        if (name.startsWith("lintVital") || name.startsWith("lintAnalyze")) {\n            enabled = false\n        }\n    }\n}\n'),
    ("build.gradle", "\nsubprojects {\n    tasks.configureEach { task ->\n        if (task.name.startsWith('lintVital') || task.name.startsWith('lintAnalyze')) {\n            task.enabled = false\n        }\n    }\n}\n"),
):
    f = root / name
    if f.exists():
        f.write_text(f.read_text() + snippet)
        print("lint disabled in", name)
        break
