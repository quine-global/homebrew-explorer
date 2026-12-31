import 'package:material_ui/material_ui.dart';

import '../brew/askpass.dart';
import '../brew/brew_client.dart';

/// Runs a [BrewTask] and shows its output as it streams in.
class TaskDialog extends StatefulWidget {
  const TaskDialog({super.key, required this.task});

  final BrewTask task;

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.task.addListener(_onOutput);
    widget.task.run();
  }

  @override
  void dispose() {
    widget.task.removeListener(_onOutput);
    _scroll.dispose();
    super.dispose();
  }

  void _onOutput() {
    if (!mounted) return;
    // Follow the output, unless the user scrolled up to read something.
    final follow =
        !_scroll.hasClients ||
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 40;
    setState(() {});
    if (follow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final scheme = Theme.of(context).colorScheme;
    final Widget status = task.running
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : task.succeeded
        ? Icon(Icons.check_circle, color: scheme.primary)
        : Icon(Icons.error, color: scheme.error);

    return AlertDialog(
      title: Row(
        children: [
          status,
          const SizedBox(width: 12),
          Expanded(child: Text(task.title)),
        ],
      ),
      content: SizedBox(
        width: 720,
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(
                  controller: _scroll,
                  child: SelectableText(
                    task.lines.join('\n'),
                    style: const TextStyle(fontFamily: 'Menlo', fontSize: 12),
                  ),
                ),
              ),
            ),
            if (task.askpass case final askpass?)
              ListenableBuilder(
                listenable: askpass,
                builder: (context, _) => switch (askpass.pending) {
                  final request? => PasswordForm(
                    // A new request starts with an empty field.
                    key: ObjectKey(request),
                    request: request,
                    onSubmit: askpass.answer,
                  ),
                  null => const SizedBox.shrink(),
                },
              ),
          ],
        ),
      ),
      actions: [
        if (!task.running && !task.succeeded)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              'Exited with code ${task.exitCode}',
              style: TextStyle(color: scheme.error),
            ),
          ),
        if (task.running)
          TextButton(onPressed: task.cancel, child: const Text('Cancel'))
        else
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
      ],
    );
  }
}

/// Asks for the password that `sudo` is waiting for.
class PasswordForm extends StatefulWidget {
  const PasswordForm({
    super.key,
    required this.request,
    required this.onSubmit,
  });

  final PasswordRequest request;
  final ValueChanged<String> onSubmit;

  @override
  State<PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<PasswordForm> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    // The helper takes an empty answer for a cancelled one.
    if (_password.text.isNotEmpty) widget.onSubmit(_password.text);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _password,
            autofocus: true,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              labelText: 'Password for this Mac',
              helperText: 'Homebrew needs it to change files as administrator.',
              errorText: widget.request.wrongPassword
                  ? "That password didn't work. Try again."
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FilledButton(
            onPressed: _submit,
            child: const Text('Continue'),
          ),
        ),
      ],
    ),
  );
}
