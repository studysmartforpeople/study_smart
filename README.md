# Study Smart

Study Smart គឺជា Flutter app សម្រាប់ការសិក្សា ដែលមាន Student និង Admin flow។ App ប្រើ Firebase Authentication សម្រាប់ sign in និង Cloud Firestore សម្រាប់ student profiles និង role។

## បច្ចេកវិទ្យា

- Flutter និង Dart (`sdk: ^3.13.7`)
- Firebase Authentication (`firebase_auth`)
- Cloud Firestore (`cloud_firestore`)
- Firestore រក្សាទុករូប Profile ដែលបានបង្រួម (កំណត់ត្រឹម 250 KB)
- Firebase Core (`firebase_core`)
- `image_picker` សម្រាប់ជ្រើសរូបភាព

## Project structure

```text
lib/
├── app.dart
├── main.dart
├── firebase_options.dart
├── core/
│   ├── services/
│   │   └── user_role_service.dart
│   └── utils/
│       ├── auth_validators.dart
│       └── firebase_error_message.dart
├── features/
│   ├── admin/
│   │   └── presentation/
│   │       └── admin_dashboard_screen.dart
│   ├── auth/
│   │   └── presentation/
│   │       ├── admin_login_screen.dart
│   │       ├── auth_gate.dart
│   │       ├── landing_screen.dart
│   │       ├── student_login_screen.dart
│   │       └── student_register_screen.dart
│   └── student/
│       └── presentation/
│           ├── student_dashboard_screen.dart
│           └── pages/
│               ├── lessons_page.dart
│               ├── progress_page.dart
│               ├── quizzes_page.dart
│               ├── settings_page.dart
│               ├── student_home_page.dart
│               ├── student_profile_page.dart
│               └── subject_list_page.dart
└── shared/
    └── widgets/
        ├── select_subject_prompt.dart
        └── stat_card.dart

firestore.rules
firebase.json
test/
└── widget_test.dart
```

### តួនាទីឯកសារសំខាន់ៗ

- `lib/main.dart` ចាប់ផ្ដើម Flutter និង initialize Firebase។
- `lib/app.dart` កំណត់ `StudySmartApp` និង export screens/helpers ដើម្បីរក្សា imports។
- `lib/core/services/user_role_service.dart` អាន និងផ្ទៀងផ្ទាត់ role របស់ user ពី `users/{uid}`។
- `lib/core/utils/` មាន Gmail validation និងការបម្លែង Firebase errors ទៅជាសារបង្ហាញ។
- `lib/features/auth/` មាន landing, student/admin login, registration និង auth gate។
- `lib/features/student/` មាន student dashboard, Profile/Progress, Subjects, Lessons និង Quizzes។ មាន 4 មុខវិជ្ជា មួយៗមាន 10 មេរៀន; មេរៀននីមួយៗមានតេស្ត 10 សំណួរ។ សិស្សអាចជ្រើសមុខវិជ្ជាច្រើន; ការជ្រើសត្រូវបានរក្សាទុកក្នុង `users/{uid}/learningProgress/current` ហើយ Lessons/Quizzes បង្ហាញតាមមុខវិជ្ជាដែលបានជ្រើស។ ឆ្លង quiz បាន 80% ដើម្បីដោះសោមេរៀនបន្ទាប់ក្នុងមុខវិជ្ជាដូចគ្នា។
- `lib/features/student/data/learning_curriculum.dart` ជាប្រភពទិន្នន័យសម្រាប់មុខវិជ្ជា មេរៀន មាតិកា និងសំណួរ quiz។
- `lib/features/student/data/learning_progress_repository.dart` រក្សាទុកមុខវិជ្ជាដែលបានជ្រើស ពិន្ទុ quiz និងមេរៀនដែលបានដោះសោនៅ Firestore។
- `lib/features/student/data/profile_photo_repository.dart` រក្សាទុក និងអានរូប Profile ដែលបង្រួមនៅ `users/{uid}/profilePhotos/current`។
- `lib/features/admin/` មាន admin dashboard ដែលបង្ហាញស្ថិតិ និង progress របស់សិស្ស អាចស្វែងរកសិស្ស និងមើល quiz scores/មេរៀនដែលបានដោះសោ។ Dashboard ក៏មាន Dark mode toggle ដែលប្រើការកំណត់ theme រួមរបស់ app។
- `lib/shared/widgets/` មាន widget ដែលប្រើរួម ដូចជា `StatCard`។
- `firestore.rules` កំណត់សិទ្ធិអាន/សរសេរ Firestore។ `firebase.json` ភ្ជាប់ Firebase CLI ទៅ rules file នេះ។

## ដំណើរការកម្មវិធី

1. `main.dart` initialize Firebase ដោយប្រើ `DefaultFirebaseOptions`។
2. `AuthGate` ស្តាប់ Firebase Authentication state។
3. បន្ទាប់ពី sign in, app អាន `users/{uid}.role`។
4. `role: student` បើក Student Dashboard; `role: admin` បើក Admin Dashboard។
5. Account ដែលគ្មាន profile ឬមាន role មិនត្រឹមត្រូវ នឹងមិនអាចចូល dashboard បាន។

## រៀបចំ Firebase

1. បង្កើត ឬជ្រើស Firebase project ហើយភ្ជាប់ Flutter platforms ជាមួយ Firebase។
2. នៅ Firebase Authentication បើក **Email/Password** sign-in provider។
3. បង្កើត admin account នៅ **Authentication → Users**។ អ៊ីមែល `admin@studysmart.com` ត្រូវបានបំពេញជាមុននៅទំព័រ Admin Login ប៉ុន្តែអាចកែបាន។ កំណត់ ឬប្តូរ password នៅ Firebase Console; កុំដាក់ password ក្នុង source code ឬ README។ កម្មវិធីមិនមាន admin self-registration ទេ ដើម្បីកុំឲ្យអ្នកប្រើអាចផ្ដល់សិទ្ធិ admin ដល់ខ្លួនឯង។
4. ចម្លង UID របស់ admin account។
5. នៅ Cloud Firestore បង្កើត collection `users` និង document ដែល ID ស្មើ UID នោះ។ បន្ថែម fields យ៉ាងហោចណាស់៖

   | Field | Type | Value |
   | --- | --- | --- |
   | `uid` | string | UID របស់ Firebase Authentication account |
   | `email` | string | Email របស់ admin |
   | `role` | string | `admin` |

6. ពិនិត្យ Firestore Rules នៅ Firebase Console ថាត្រូវនឹង `firestore.rules` របស់ project។ Rules ទាំងនេះអនុញ្ញាតឲ្យ admin អាន student profiles និង learning progress ដើម្បីបង្ហាញនៅ dashboard។ Deploy rules បន្ទាប់ពី login Firebase CLI និងជ្រើស project ត្រឹមត្រូវ៖

   ```bash
   firebase deploy --only firestore:rules
   ```
7. រូប Profile ត្រូវបានបង្រួម ហើយរក្សាទុកនៅ `users/{uid}/profilePhotos/current` ក្នុង Firestore។ Rules កំណត់ឲ្យ user អាន និងកែតែរូបរបស់ខ្លួន ហើយកំណត់ទំហំរូបអតិបរមា 250 KB។

Student registration រក្សាទុក `firstName`, `lastName` និង `fullName` រួមទាំងថ្ងៃខែឆ្នាំកំណើតជា `dateOfBirth` ទម្រង់ `YYYY-MM-DD` ហើយបង្កើត Student Code ជាលំដាប់ `SDS2026-0001`, `SDS2026-0002`, ... ដោយ Firestore transaction។ Counter នៅ `systemCounters/studentCode` និង student profile ត្រូវបានសរសេរជា transaction តែមួយ ដើម្បីកុំឲ្យលេខស្ទួនពេលមានការចុះឈ្មោះដំណាលគ្នា។ ត្រូវ deploy `firestore.rules` មុនប្រើ registration ជាមួយ counter ថ្មីនេះ។ ប្រសិនបើមាន Student Code ចាស់ដែលប្រើ prefix `SDS2026-` សូមកំណត់ `systemCounters/studentCode.lastNumber` ទៅលេខ suffix ធំបំផុតដែលមានស្រាប់ មុនចុះឈ្មោះសិស្សថ្មី; បើគ្មានទេ ការចុះឈ្មោះដំបូងនឹងបង្កើតលេខ `0001`។

### Quiz credits និងការដោះសោមេរៀន

- សិស្សអាចជ្រើសមុខវិជ្ជាច្រើននៅ Subjects។ ការជ្រើស និង progress រក្សាទុករួមគ្នានៅ `users/{uid}/learningProgress/current`; ជ្រើសមុខវិជ្ជាដោះសោមេរៀនដំបូងរបស់វា។
- មុខវិជ្ជានីមួយៗមាន 10 មេរៀន និងតេស្ត 10 សំណួរដែលបង្កើតពីគោលគំនិតក្នុងមេរៀន។ សិស្សអាចជ្រើស English ឬ Khmer នៅ Settings > Preferred language; ជម្រើសនេះប្ដូរភាសាខ្លឹមសារមេរៀន និងសំណួរ/ចម្លើយ Quiz ហើយរក្សាទុកលើ student profile។ ពិន្ទុ 80% ឡើងទៅផ្ដល់ 1 credit និងដោះសោមេរៀនបន្ទាប់ក្នុងមុខវិជ្ជាដូចគ្នា។
- ពិន្ទុល្អបំផុត, quizzes ដែលជាប់, មុខវិជ្ជាដែលបានជ្រើស, មេរៀនដែលបានចាប់ផ្តើម/បញ្ចប់ និង lessons ដែលបានដោះសោ ត្រូវរក្សាទុកនៅ `users/{uid}/learningProgress/current`។ ទិន្នន័យ legacy ដែលមិនមាន `startedLessonIds` ឬ `completedLessonIds` នៅតែអាចអានបាន។
- ប្រវត្តិ quiz attempts រក្សាទុកនៅ `users/{uid}/quizAttempts/{attemptId}` រួមមាន quiz, ភាសា, ចម្លើយ, ពិន្ទុ និងពេលវេលាធ្វើ។ App បង្ហាញ attempts ថ្មីៗបំផុត 30 និងអាចបើក review ចម្លើយបាន។ ត្រូវ deploy `firestore.rules` ដើម្បីអនុញ្ញាតការរក្សាទុក និងអានប្រវត្តិនេះ។
- Quiz content ដែលមានស្រាប់ទាំងអស់ជា multiple choice មាន 10 សំណួរ; quiz instructions បង្ហាញកម្រិត និងពិន្ទុជាប់ ខណៈពេលកំណត់ពេលមិនទាន់មានទិន្នន័យ ដូច្នេះបង្ហាញជា untimed។ ការពន្យល់ចម្លើយមិនមានក្នុង curriculum ទាំងអស់ទេ ហើយ UI បង្ហាញតែពេលមានទិន្នន័យ explanation។
- ត្រូវ deploy `firestore.rules` បន្ទាប់ពីការកែប្រែ មុនពេលប្រើការរក្សាទុក quiz progress។
- ការគណនាពិន្ទុបច្ចុប្បន្នធ្វើនៅ Flutter client ដូច្នេះវាសមស្របសម្រាប់ការរៀន/ការលេងប៉ុណ្ណោះ មិនមែនការប្រឡងផ្លូវការទេ។ ប្រសិនបើត្រូវការពិន្ទុដែលមិនអាចកែប្រែពី client បាន សូមផ្លាស់ប្ដូរការកំណត់ពិន្ទុទៅ trusted server ឬ Cloud Function។

### សុវត្ថិភាព

- Password ត្រូវគ្រប់គ្រងដោយ Firebase Authentication; កុំរក្សាទុក password ក្នុង Firestore, source code ឬ repository។
- Firestore Rules អនុញ្ញាតឲ្យ user បង្កើតតែ student profile និងមិនអនុញ្ញាតឲ្យ user កែ `role` ឬ Student Code របស់ខ្លួន។ Counter Student Code អាចកើនបានតែមួយលេខ រួមជាមួយការបង្កើត profile ក្នុង transaction តែមួយ។
- រូប Profile រក្សាទុកក្នុង Firestore ជា Base64 ដែលបានកំណត់ទំហំអតិបរមា 250 KB; វាប្រើ quota អាន/សរសេរ និងទំហំផ្ទុករបស់ Firestore។
- Firestore Rules អនុញ្ញាតឲ្យ user លុបតែឯកសាររូប Profile របស់ខ្លួន; ការលុបមិនលុប profile ឬទិន្នន័យ quiz ទេ។
- Admin profile គួរបង្កើតដោយផ្ទាល់តាម Firebase Console ឬ trusted server/Admin SDK; កុំបន្ថែមមុខងារ client ដែលអាចផ្ដល់ `role: admin`។
- Rules ក្នុង repository មានប្រសិទ្ធភាពលើ Firebase តែបន្ទាប់ពី deploy រួច។ កុំប្រើ permissive rules ដូចជា allow read/write to everyone។
- Firebase client configuration មិនមែនជាកន្លែងរក្សា password ឬ service-account private key ទេ។ កុំដាក់ service-account key ក្នុង Flutter app។
- Demo password គួររក្សាទុកក្រៅ repository ហើយប្ដូរទៅ password ខ្លាំង ប្រសិនបើ app នឹងប្រើជាមួយទិន្នន័យពិត។

## ដំឡើង និងរត់

ត្រូវមាន Flutter SDK និង Firebase configuration សម្រាប់ platform ដែលចង់រត់។

```bash
flutter pub get
flutter run
```

ដើម្បីរត់ជា Web នៅ Chrome៖

```bash
flutter run -d chrome
```

## ពិនិត្យកូដ

```bash
flutter analyze
flutter test
```

## កែ Firebase project

បើប្ដូរ Firebase project ឬបន្ថែម platform សូមកំណត់ Firebase configuration ថ្មីសម្រាប់ platform នោះ និងធ្វើបច្ចុប្បន្នភាព `lib/firebase_options.dart` និងឯកសារ platform ដែល Firebase ត្រូវការ។ កុំដាក់ private credentials ឬ service-account keys ក្នុង repository។
