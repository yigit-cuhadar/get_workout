import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_account/forge_account.dart';
import 'package:mocktail/mocktail.dart';

class _AnsweredConsentCubit extends MockCubit<ConsentState>
    implements ConsentCubit {}

/// A consent cubit whose user has answered, for the Profile tab's privacy
/// section.
BlocProvider<ConsentCubit> answeredConsent() {
  final cubit = _AnsweredConsentCubit();
  when(() => cubit.state).thenReturn(
    const ConsentState(
      collectUnanswered: true,
      stored: (consent: false, fromServer: true),
    ),
  );
  return BlocProvider<ConsentCubit>.value(value: cubit);
}
