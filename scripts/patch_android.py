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
