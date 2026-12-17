import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

const androidDir = resolve(process.argv[2] || 'android');
const javaDir = join(androidDir, 'app', 'src', 'main', 'java', 'com', 'flowpomodoro', 'app');
mkdirSync(javaDir, { recursive: true });

cpSync('scripts/MainActivity.java', join(javaDir, 'MainActivity.java'));
cpSync('native/android/FlowPomodoroWidgetProvider.java', join(javaDir, 'FlowPomodoroWidgetProvider.java'));
cpSync('native/android/FlowTimerWidgetProvider.java', join(javaDir, 'FlowTimerWidgetProvider.java'));
cpSync('native/android/res', join(androidDir, 'app', 'src', 'main', 'res'), { recursive: true });

// Ensure minSdkVersion >= 26 for Health Connect
const varsPath = join(androidDir, 'variables.gradle');
if (existsSync(varsPath)) {
  let vars = readFileSync(varsPath, 'utf8');
  vars = vars.replace(/minSdkVersion\s*=\s*\d+/, (m) => {
    const num = Number(m.split('=')[1].trim());
    return num < 26 ? 'minSdkVersion = 26' : m;
  });
  // Google Play requires targetSdk 36 (Capacitor 7 template ships 35)
  vars = vars.replace(/compileSdkVersion\s*=\s*\d+/, 'compileSdkVersion = 36').replace(/targetSdkVersion\s*=\s*\d+/, 'targetSdkVersion = 36');
  writeFileSync(varsPath, vars);
  const propsPath = join(androidDir, 'gradle.properties');
  const props = existsSync(propsPath) ? readFileSync(propsPath, 'utf8') : '';
  if (!props.includes('suppressUnsupportedCompileSdk')) writeFileSync(propsPath, props + '\nandroid.suppressUnsupportedCompileSdk=36\n');
}

// Add Health Connect dependency in app/build.gradle
const gradlePath = join(androidDir, 'app', 'build.gradle');
if (existsSync(gradlePath)) {
  let gradle = readFileSync(gradlePath, 'utf8');
  if (!gradle.includes('androidx.health.connect:connect-client')) {
    gradle = gradle.replace(
      /dependencies\s*\{/,
      'dependencies {\n    implementation "androidx.health.connect:connect-client:1.1.0-alpha11"'
    );
    writeFileSync(gradlePath, gradle);
  }
}

// Add Health Connect permission, rationale intent-filter, and Widget receiver in AndroidManifest.xml
const manifestPath = join(androidDir, 'app', 'src', 'main', 'AndroidManifest.xml');
if (existsSync(manifestPath)) {
  let manifest = readFileSync(manifestPath, 'utf8');
  if (!manifest.includes('android.permission.health.WRITE_MINDFULNESS')) {
    manifest = manifest.replace(
      '<application',
      '    <uses-permission android:name="android.permission.health.WRITE_MINDFULNESS" />\n    <queries>\n        <package android:name="com.google.android.apps.healthdata" />\n    </queries>\n\n    <application'
    );
  }
  if (!manifest.includes('ACTION_SHOW_PERMISSIONS_RATIONALE')) {
    manifest = manifest.replace(
      '</activity>',
      '            <intent-filter>\n                <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" />\n            </intent-filter>\n        </activity>'
    );
  }
  if (!manifest.includes('ViewPermissionUsageActivity')) {
    manifest = manifest.replace(
      '</application>',
      '        <activity-alias android:name="ViewPermissionUsageActivity" android:exported="true" android:targetActivity=".MainActivity" android:permission="android.permission.START_VIEW_PERMISSION_USAGE">\n            <intent-filter>\n                <action android:name="android.intent.action.VIEW_PERMISSION_USAGE" />\n                <category android:name="android.intent.category.HEALTH_PERMISSIONS" />\n            </intent-filter>\n        </activity-alias>\n    </application>'
    );
  }
  if (!manifest.includes('FlowPomodoroWidgetProvider')) {
    manifest = manifest.replace(
      '</application>',
      '        <receiver android:name=".FlowPomodoroWidgetProvider" android:exported="true">\n            <intent-filter>\n                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />\n            </intent-filter>\n            <meta-data android:name="android.appwidget.provider" android:resource="@xml/fp_widget_info" />\n        </receiver>\n        <receiver android:name=".FlowTimerWidgetProvider" android:exported="true">\n            <intent-filter>\n                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />\n            </intent-filter>\n            <meta-data android:name="android.appwidget.provider" android:resource="@xml/fp_widget_info" />\n        </receiver>\n    </application>'
    );
  }
  writeFileSync(manifestPath, manifest);
}

console.log('Android Health Connect & Widget configured in', androidDir);
