import 'package:material_ui/material_ui.dart';

import '../../core/database/encrypted_title_store.dart';
import '../../core/domain/repositories.dart';
import '../design/lifeos_screen.dart';

/// Source-only editor; not routable until private feature acceptance.
/// The caller supplies a lease and its revocation notifier from the real
/// authenticated session coordinator, and an opaque preallocated record ID.
class PrivateTitleEditor extends StatefulWidget {
  const PrivateTitleEditor({
    super.key,
    required this.store,
    required this.lease,
    required this.leaseChanges,
    required this.id,
    required this.kind,
    required this.editExisting,
    required this.onSaved,
  });

  final EncryptedTitleStore store;
  final PrivateAccessLease lease;
  final Listenable leaseChanges;
  final RecordId id;
  final PrivateTitleKind kind;
  final bool editExisting;
  final VoidCallback onSaved;

  @override
  State<PrivateTitleEditor> createState() => _PrivateTitleEditorState();
}

class _PrivateTitleEditorState extends State<PrivateTitleEditor>
    with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  final _controller = TextEditingController();
  final _focus = FocusNode();
  int? _revision;
  bool _locked = false;
  bool _loading = false;
  bool _saving = false;
  bool _dirty = false;
  bool _loadFailed = false;
  bool _confirmingExit = false;
  String? _message;

  bool get _busy => _loading || _saving;
  String get _label => widget.kind == PrivateTitleKind.task ? 'Task' : 'Habit';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.leaseChanges.addListener(_checkAccess);
    _checkAccess();
    if (!_locked && widget.editExisting) _load();
  }

  @override
  void didUpdateWidget(covariant PrivateTitleEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.leaseChanges, widget.leaseChanges)) {
      oldWidget.leaseChanges.removeListener(_checkAccess);
      widget.leaseChanges.addListener(_checkAccess);
      _lock();
    }
    if (!identical(oldWidget.lease, widget.lease) ||
        !identical(oldWidget.store, widget.store) ||
        oldWidget.id != widget.id ||
        oldWidget.kind != widget.kind ||
        oldWidget.editExisting != widget.editExisting) {
      // A new record or session must get a fresh editor state.
      _lock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _lock();
  }

  void _checkAccess() {
    if (_locked) return;
    try {
      widget.lease.requireActive();
    } catch (_) {
      _lock();
    }
  }

  void _lock() {
    if (!mounted || _locked) return;
    _focus.unfocus();
    _controller.clear();
    setState(() {
      _locked = true;
      _dirty = false;
      _message = null;
    });
  }

  Future<void> _load() async {
    _checkAccess();
    if (_locked || _busy) return;
    setState(() {
      _loading = true;
      _loadFailed = false;
      _message = null;
    });
    try {
      final stored = await widget.store.read(widget.lease, widget.id);
      if (!mounted) return;
      _checkAccess();
      if (_locked) return;
      if (stored == null) {
        setState(() {
          _loadFailed = true;
          _message = 'This record is no longer available.';
        });
        return;
      }
      _controller.text = stored.title;
      setState(() {
        _revision = stored.revision;
        _dirty = false;
      });
    } catch (_) {
      if (!mounted) return;
      _checkAccess();
      if (!_locked) {
        setState(() {
          _loadFailed = true;
          _message = 'Could not open the record. Try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    _checkAccess();
    if (_locked ||
        _busy ||
        _loadFailed ||
        _form.currentState?.validate() != true) {
      return;
    }
    if (widget.editExisting && _revision == null) return;
    setState(() {
      _saving = true;
      _message = null;
    });
    var saved = false;
    try {
      final revision = _revision;
      final result = revision == null
          ? await widget.store.create(
              widget.lease,
              id: widget.id,
              title: _controller.text,
            )
          : await widget.store.rename(
              widget.lease,
              id: widget.id,
              expectedRevision: revision,
              title: _controller.text,
            );
      if (!mounted) return;
      _checkAccess();
      if (_locked) return;
      setState(() {
        _revision = result.revision;
        _controller.text = result.title;
        _dirty = false;
      });
      saved = true;
    } on PrivateTitleConflict {
      if (!mounted) return;
      _checkAccess();
      if (!_locked) {
        setState(
          () => _message =
              'This record changed. Close and reopen it before saving.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _checkAccess();
      if (!_locked) {
        setState(() => _message = 'Could not save. Your draft is still here.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted && !_locked && saved) widget.onSaved();
  }

  Future<void> _confirmDiscard() async {
    if (_busy || _locked || !_dirty || _confirmingExit) return;
    _confirmingExit = true;
    bool? leave;
    try {
      leave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Discard unsaved changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
    } finally {
      _confirmingExit = false;
    }
    if (!mounted || leave != true || _locked || _busy) return;
    _controller.clear();
    setState(() => _dirty = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.leaseChanges.removeListener(_checkAccess);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: LifeOsScreen(
        title: widget.editExisting ? 'Edit $_label' : 'New $_label',
        children: [
          if (_locked)
            const LifeOsNotice(
              title: 'LifeOS is locked',
              message: 'The draft was cleared. Unlock and reopen the editor.',
            )
          else if (_loading)
            const LifeOsNotice(
              title: 'Opening record',
              message: 'Reading from private local storage.',
              busy: true,
            )
          else if (_loadFailed)
            LifeOsNotice(
              title: 'Record unavailable',
              message: _message ?? 'Open the record again to continue.',
              action: OutlinedButton(
                onPressed: _load,
                child: const Text('Retry'),
              ),
            )
          else
            Form(
              key: _form,
              child: TextFormField(
                controller: _controller,
                focusNode: _focus,
                enabled: !_saving,
                decoration: InputDecoration(labelText: '$_label title'),
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                autofillHints: null,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (!_dirty || _message != null) {
                    setState(() {
                      _dirty = true;
                      _message = null;
                    });
                  }
                },
                onFieldSubmitted: (_) => _save(),
                validator: (raw) {
                  final title = raw?.trim() ?? '';
                  if (title.isEmpty) return 'Enter a title.';
                  if (title.length > 160) return 'Use 160 characters or fewer.';
                  if (RegExp(r'[\x00-\x1f\x7f]').hasMatch(title)) {
                    return 'Use a single line without control characters.';
                  }
                  return null;
                },
              ),
            ),
          if (!_locked && _saving)
            const LifeOsNotice(
              title: 'Saving securely',
              message: 'Keep this screen open.',
              busy: true,
            ),
          if (!_locked && !_loadFailed && _message != null)
            LifeOsNotice(title: 'Save not completed', message: _message!),
        ],
        actions: [
          if (!_locked && !_loadFailed && !_loading)
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Save'),
            ),
        ],
      ),
    );
  }
}
