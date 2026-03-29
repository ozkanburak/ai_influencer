import 'package:ai_influencer/core/storage/app_preferences.dart';
import 'package:ai_influencer/core/prompts/prompt_catalog.dart';
import 'package:ai_influencer/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('first launch routes to onboarding', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final sharedPreferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          promptCatalogProvider.overrideWithValue(PromptCatalog.fallback()),
        ],
        child: const AIInfluencerApp(),
      ),
    );

    expect(find.text('InstaGen'), findsOneWidget);
    expect(find.text('Your Digital Empire Starts Here'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Create Your InstaGen: AI Influencer'), findsOneWidget);
  });
}
