import 'package:material_ui/material_ui.dart';

/// Keeps long forms scrollable above the keyboard and within safe areas.
class LifeOsScreen extends StatelessWidget {
  const LifeOsScreen({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.actionStatus,
    this.contentKey,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? actionStatus;
  final Key? contentKey;

  @override
  Widget build(BuildContext context) {
    final hasFooter = actions.isNotEmpty || actionStatus != null;
    // A fixed footer can consume a short landscape viewport when multiple
    // buttons wrap, accessibility text grows, or the keyboard opens. Keep
    // everything reachable in the same scroll instead of clipping the form.
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    final inlineActions =
        hasFooter &&
        (availableHeight < 480 ||
            MediaQuery.textScalerOf(context).scale(16) >= 24);
    Widget actionButtons() => Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: actions,
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        bottom: !hasFooter || inlineActions,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: contentKey,
              padding: const EdgeInsets.all(16),
              children: [
                ...children,
                if (inlineActions) ...[
                  const SizedBox(height: 16),
                  if (actionStatus case final status?) ...[
                    status,
                    const SizedBox(height: 8),
                  ],
                  if (actions.isNotEmpty) actionButtons(),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: !hasFooter || inlineActions
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (actionStatus case final status?) ...[
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 640,
                          maxHeight: MediaQuery.sizeOf(context).height * 0.34,
                        ),
                        child: SingleChildScrollView(
                          primary: false,
                          child: status,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (actions.isNotEmpty) actionButtons(),
                  ],
                ),
              ),
            ),
    );
  }
}

class LifeOsNotice extends StatelessWidget {
  const LifeOsNotice({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.busy = false,
  });

  final String title;
  final String message;
  final Widget? action;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              Text(message),
              if (busy) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(semanticsLabel: title),
              ],
              if (action != null) ...[const SizedBox(height: 8), action!],
            ],
          ),
        ),
      ),
    );
  }
}
