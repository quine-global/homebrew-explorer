import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:homebrew_explorer/brew/askpass.dart';
import 'package:homebrew_explorer/brew/brew_client.dart';
import 'package:homebrew_explorer/brew/models.dart';
import 'package:homebrew_explorer/ui/task_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// A brew whose command is [script], with the helper in $SUDO_ASKPASS.
/// Like sudo, a shell runs the helper as its own child.
BrewTask fakeTask(Askpass askpass, String script) => BrewClient(
  brewPath: '/fake/bin/brew',
  askpass: askpass,
  starter: (exe, args, env) =>
      Process.start('/bin/sh', ['-c', script], environment: env),
).uninstall('mactex', PackageKind.cask);

Future<void> until(bool Function() done) async {
  for (var i = 0; i < 500 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(done(), isTrue, reason: 'timed out');
}

const ask = r'p=$("$SUDO_ASKPASS" Password:); echo "rc $? [$p]"';

void main() {
  late Askpass askpass;
  setUp(() async => askpass = (await Askpass.start())!);
  tearDown(() => askpass.close());

  test('hands sudo the password exactly', () async {
    const password = r"""p  w'"$HOME`\é%s """;
    final task = fakeTask(
      askpass,
      r'"$SUDO_ASKPASS" Password: | while IFS= read -r p; do '
      r'''printf '[%s]\n' "$p"; done''',
    );
    final done = task.run();
    await until(() => askpass.pending != null);
    expect(askpass.pending!.wrongPassword, isFalse);
    askpass.answer(password);
    await done;
    expect(task.lines.last, '[$password]');
    expect(askpass.pending, isNull);
  });

  test('the same sudo asking again means a wrong password', () async {
    final task = fakeTask(askpass, '$ask; $ask; /bin/sh -c \'$ask\'; true');
    final done = task.run();
    final wrong = <bool>[];
    for (final p in ['one', 'two', 'three']) {
      await until(() => askpass.pending != null);
      wrong.add(askpass.pending!.wrongPassword);
      askpass.answer(p);
    }
    await done;
    expect(wrong, [false, true, false]);
    expect(task.lines.skip(1), ['rc 0 [one]', 'rc 0 [two]', 'rc 0 [three]']);
  });

  test('cancelling the task releases sudo', () async {
    final task = fakeTask(askpass, 'trap "" TERM; $ask');
    final done = task.run();
    await until(() => askpass.pending != null);
    task.cancel();
    await done.timeout(const Duration(seconds: 5));
    expect(task.lines.last, 'rc 1 []');
  });

  test('nothing can ask while no task runs', () async {
    final r = await Process.run(askpass.helperPath!, []);
    expect(r.exitCode, 1);
    expect(r.stdout, isEmpty);
    expect(askpass.pending, isNull);
  });

  test('only this user can reach the helper, and close removes it', () async {
    final other = (await Askpass.start())!;
    final dir = File(other.helperPath!).parent;
    expect(dir.statSync().mode & 0x3f, 0);
    await other.close();
    expect(dir.existsSync(), isFalse);
  });

  testWidgets('the progress dialog asks for the password', (tester) async {
    final task = fakeTask(askpass, '$ask; $ask');
    Future<void> settle(bool Function() done) async {
      await tester.runAsync(() => until(done));
      await tester.pump();
      await tester.pump();
    }

    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: TaskDialog(task: task)));
    });
    expect(find.byType(TextField), findsNothing);

    await settle(() => askpass.pending != null);
    expect(find.text('Password for this Mac'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
    // An empty password isn't sent.
    await tester.tap(find.text('Continue'));
    expect(askpass.pending, isNotNull);

    final first = askpass.pending;
    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.runAsync(() => tester.tap(find.text('Continue')));
    await settle(() => askpass.pending != null && askpass.pending != first);
    expect(find.textContaining("didn't work"), findsOneWidget);
    expect(find.text('wrong'), findsNothing);

    await tester.enterText(find.byType(TextField), 'right');
    await tester.runAsync(() => tester.tap(find.text('Continue')));
    await settle(() => !task.running);
    expect(find.byType(TextField), findsNothing);
    expect(task.lines.skip(1), ['rc 0 [wrong]', 'rc 0 [right]']);
    expect(find.text('Close'), findsOneWidget);
  });
}
