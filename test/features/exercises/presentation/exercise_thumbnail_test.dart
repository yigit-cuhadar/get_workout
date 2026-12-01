import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/exercises/presentation/widgets/exercise_thumbnail.dart';
import 'package:get_workout/features/exercises/presentation/widgets/exercise_tile.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/profile/presentation/profile_cubit.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures.dart';

class MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

bool _isDumbbell(Widget widget) =>
    widget is ForgeIcon && widget.icon == ForgeIcons.fitnessCenter;

void main() {
  // An approved recipe whose files `render_thumbnails_test.dart` wrote.
  const known = 'ex_barbell_back_squat';

  Future<void> pumpRows(WidgetTester tester, {Sex? sex}) async {
    final profile = MockProfileCubit();
    whenListen(
      profile,
      const Stream<ProfileState>.empty(),
      initialState: ProfileState(profile: UserProfile(sex: sex)),
    );
    await tester.pumpWidget(
      BlocProvider<ProfileCubit>.value(
        value: profile,
        child: MaterialApp(
          theme: AppPreset.slate.lightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                ExerciseTile(exercise(known, name: 'Back Squat')),
                ExerciseTile(
                  exercise('ex_unknown', name: 'Unknown'),
                  selected: false,
                  onSelect: () {},
                ),
                ExerciseTile(exercise('custom_abc', name: 'Mine')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder thumbnail(int index) => find.byType(ExerciseThumbnail).at(index);

  String? assetOf(WidgetTester tester, int index) {
    final images = find.descendant(
      of: thumbnail(index),
      matching: find.byType(Image),
    );
    if (images.evaluate().isEmpty) return null;
    var provider = tester.widget<Image>(images).image;
    if (provider is ResizeImage) provider = provider.imageProvider;
    return (provider as AssetImage).assetName;
  }

  Finder dumbbell(int index) => find.descendant(
    of: thumbnail(index),
    matching: find.byWidgetPredicate(_isDumbbell),
  );

  testWidgets('a row shows its bundled picture at its start, 52 square', (
    tester,
  ) async {
    await pumpRows(tester);

    expect(tester.getSize(thumbnail(0)), const Size(52, 52));
    expect(assetOf(tester, 0), 'assets/exercise_thumbnails/$known.male.png');
    expect(dumbbell(0), findsNothing);
    expect(
      tester.getTopLeft(thumbnail(0)).dx,
      lessThan(tester.getTopLeft(find.text('Back Squat')).dx),
    );
  });

  testWidgets('the picture is of the profile\'s body', (tester) async {
    await pumpRows(tester, sex: Sex.female);

    expect(assetOf(tester, 0), 'assets/exercise_thumbnails/$known.female.png');
  });

  testWidgets('without a file, or when custom, a row keeps the dumbbell', (
    tester,
  ) async {
    await pumpRows(tester);

    expect(dumbbell(1), findsOneWidget);
    expect(dumbbell(2), findsOneWidget);
    expect(
      find.descendant(of: thumbnail(2), matching: find.byType(Image)),
      findsNothing,
    );
  });
}
