import 'package:bookmypoojapandit/core/app_update/force_update.dart';
import 'package:bookmypoojapandit/core/app_update/force_update_gate.dart';
import 'package:bookmypoojapandit/core/config/env.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

bool _required(Map config, {String version = '2.0.2', int build = 32}) =>
    ForceUpdate.evaluate(config, version: version, build: build).required;

void main() {
  group('force update rule', () {
    test('version code', () {
      Map c(Object? min) => {'compareBy': 'versionCode', 'minimumVersionCode': min, 'minimumVersion': '9.0.0'};
      expect(_required(c(27)), isFalse);
      expect(_required(c(32)), isFalse);
      expect(_required(c(33)), isTrue);
      expect(_required(c(null)), isFalse);
    });
    test('version name compares numerically', () {
      Map c(String min) => {'compareBy': 'versionName', 'minimumVersion': min, 'minimumVersionCode': 99};
      expect(_required(c('2.0.2')), isFalse);
      expect(_required(c('2.0')), isFalse);
      expect(_required(c('2.0.3')), isTrue);
      expect(_required(c('2.0.10')), isTrue);
      expect(_required(c('2.0.2'), version: '2.0.10'), isFalse);
      expect(_required(c('2.1'), version: '2.0.9+40'), isTrue);
    });
    test('missing or malformed config never blocks', () {
      expect(_required({}), isFalse);
      expect(_required({'compareBy': 'versionName', 'minimumVersion': 'abc'}), isFalse);
    });
    test('store url falls back to the default listing', () {
      expect(ForceUpdate.evaluate({'playStoreUrl': ' '}, version: '1', build: 1).storeUrl, Env.appDownloadUrl);
    });
  });

  group('force update gate', () {
    Future<void> pump(WidgetTester tester, Future<ForceUpdate?> Function() check) async {
      await tester.pumpWidget(MaterialApp(home: ForceUpdateGate(check: check, child: const Text('app'))));
      await tester.pump();
    }

    testWidgets('allows a supported build, and any build when the check fails', (tester) async {
      await pump(tester, () async => const ForceUpdate(required: false, storeUrl: ''));
      expect(find.text('Update Required'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, () async => null);
      expect(find.text('Update Required'), findsNothing);
    });

    testWidgets('blocks, stays blocked on a failed re-check, then unblocks', (tester) async {
      ForceUpdate? answer = const ForceUpdate(required: true, storeUrl: '');
      await pump(tester, () async => answer);
      expect(find.text('Update Required'), findsOneWidget);
      expect(find.text('app').hitTestable(), findsNothing);

      Future<void> resume() async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        await tester.pump();
      }

      answer = null;
      await resume();
      expect(find.text('Update Required'), findsOneWidget);
      answer = const ForceUpdate(required: false, storeUrl: '');
      await resume();
      expect(find.text('Update Required'), findsNothing);
      expect(find.text('app').hitTestable(), findsOneWidget);
    });
  });
}
