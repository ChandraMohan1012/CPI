![CPI — Flutter ERP for polymer manufacturing teams to track stock, material usage and production by unit.](docs/project-cover.svg)

CPI is a Flutter app for polymer manufacturing teams. Supervisors can record stock movements and production for their units. Administrators can review activity across units.

## Follow a production entry

1. Sign in with a test supervisor account and open its unit.
2. Record an incoming stock transaction for a test material.
3. Add a production entry and record the materials used.
4. Review the entries in the unit screen and administrator dashboard.

## Architecture

| Component | Responsibility |
| --- | --- |
| [Flutter screens](lib/screens/) | Sign-in, unit views, transaction forms and the admin dashboard |
| [Provider](lib/providers/app_provider.dart) | Shared application state |
| [Dart models](lib/models/models.dart) | Records used across the app |
| [Supabase schema](supabase_schema.sql) | Profiles, stock, transactions, production entries and material usage |

## Local setup

Install Git and a Flutter SDK that includes Dart 3.11 or a compatible newer 3.x release. Check [pubspec.yaml](pubspec.yaml) for version constraints.

~~~bash
git clone https://github.com/ChandraMohan1012/CPI.git
cd CPI
flutter doctor
flutter pub get
~~~

Use a **separate development Supabase project** with synthetic data. Review and run [supabase_schema.sql](supabase_schema.sql) in the SQL editor of the empty project. In [lib/main.dart](lib/main.dart), point the Supabase initializer at your development URL and client key. Never embed a service role key in a client app.

~~~bash
flutter devices
flutter run
~~~

Create test accounts for the roles you want to exercise. Before using real inventory data, check that database policies enforce the same unit permissions as the interface.

Run `flutter analyze` to check the Dart code and `flutter test` to run the tests.
