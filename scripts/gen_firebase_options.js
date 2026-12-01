// Membuat lib/firebase_options.dart dari google-services.json (diunduh dari Firebase Console).
const fs = require('fs');
const j = JSON.parse(fs.readFileSync('google-services.json', 'utf8'));
const pkg = 'id.kajianberdua.kajian_berdua';
const client =
  j.client.find((c) => c.client_info.android_client_info.package_name === pkg) || j.client[0];
const out = `// GENERATED dari google-services.json
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = FirebaseOptions(
    apiKey: '${client.api_key[0].current_key}',
    appId: '${client.client_info.mobilesdk_app_id}',
    messagingSenderId: '${j.project_info.project_number}',
    projectId: '${j.project_info.project_id}',
    storageBucket: '${j.project_info.storage_bucket || ''}',
  );
}
`;
fs.writeFileSync('lib/firebase_options.dart', out);
console.log('lib/firebase_options.dart dibuat untuk project', j.project_info.project_id);
