import 'package:bloc_test/bloc_test.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/profile/presentation/profile_cubit.dart';

class _FakeProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

/// A profile cubit holding an empty profile (so the male body), for screens
/// whose tests only need the thumbnails' sex.
ProfileCubit fakeProfile([Sex? sex]) {
  final cubit = _FakeProfileCubit();
  whenListen(
    cubit,
    const Stream<ProfileState>.empty(),
    initialState: ProfileState(profile: UserProfile(sex: sex)),
  );
  return cubit;
}
