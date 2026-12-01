#!/usr/bin/env bash
# Membuat kerangka Android dan menyesuaikannya (minSdk 23, izin, nama aplikasi).
set -euo pipefail
if [ ! -d android ]; then
  flutter create --org id.kajianberdua --project-name kajian_berdua --platforms android _gen
  cp -R _gen/android ./android
  rm -rf _gen
fi
for f in android/app/build.gradle android/app/build.gradle.kts; do
  [ -f "$f" ] && sed -i -E 's/minSdk(Version)?( =)? *flutter\.minSdkVersion/minSdk\1\2 23/' "$f"
done
M=android/app/src/main/AndroidManifest.xml
grep -q POST_NOTIFICATIONS "$M" || sed -i -E '0,/<manifest[^>]*>/s//&\
    <uses-permission android:name="android.permission.INTERNET"\/>\
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"\/>/' "$M"
sed -i 's/android:label="[^"]*"/android:label="Remind Me"/' "$M"
cp -R assets/android_res/. android/app/src/main/res/
grep -q default_notification_icon "$M" || sed -i 's#</application>#    <meta-data android:name="com.google.firebase.messaging.default_notification_icon" android:resource="@drawable/ic_notification"/>\
        <meta-data android:name="com.google.firebase.messaging.default_notification_color" android:resource="@color/notification_color"/>\
    </application>#' "$M"
grep -n "minSdk" android/app/build.gradle* || true

# Matikan lint rilis (pemeriksa otomatis ini macet pada plugin WebView dan tidak perlu untuk APK).
for f in android/app/build.gradle.kts; do
  [ -f "$f" ] && ! grep -q checkReleaseBuilds "$f" && sed -i -E '0,/^android \{/s//android {\
    lint {\
        checkReleaseBuilds = false\
        abortOnError = false\
    }/' "$f"
done
for f in android/app/build.gradle; do
  [ -f "$f" ] && ! grep -q checkReleaseBuilds "$f" && sed -i -E '0,/^android \{/s//android {\
    lint {\
        checkReleaseBuilds false\
        abortOnError false\
    }/' "$f"
done
grep -n -A4 "lint {" android/app/build.gradle* || true
