import 'package:flutter/material.dart';

import 'database.dart';
import 'models.dart';
import 'theme.dart';

class AestheticPickerScreen extends StatefulWidget {
  const AestheticPickerScreen({
    super.key,
    required this.user,
    required this.onSaved,
    required this.onLogout,
    this.onCancel,
  });

  final User user;
  final void Function(String) onSaved;
  final VoidCallback onLogout;
  final VoidCallback? onCancel;

  @override
  State<AestheticPickerScreen> createState() => _AestheticPickerScreenState();
}

class _AestheticPickerScreenState extends State<AestheticPickerScreen> {
  late String? _selected = widget.user.aesthetic;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final selected = _selected;
    if (_saving || selected == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await db.setAesthetic(widget.user.id, selected);
      if (mounted) widget.onSaved(selected);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save your aesthetic. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picked = aestheticById(_selected);
    final accent = picked == null ? AppColors.brand : Color(picked.color);

    // The whole screen takes the colour of the card you tap.
    return AnimatedTheme(
      data: appTheme(accent, brightness: theme.brightness),
      child: Scaffold(
        extendBody: true,
        body: GlowBackground(
          color: accent,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _topBar(theme)),
                    SliverToBoxAdapter(child: _heading(theme, accent)),
                    if (_error != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          child: ErrorBanner(_error!),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 130),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 240,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 0.8,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => _AestheticCard(
                            a: aesthetics[i],
                            selected: aesthetics[i].id == _selected,
                            onTap: _saving
                                ? null
                                : () => setState(
                                    () => _selected = aesthetics[i].id,
                                  ),
                          ),
                          childCount: aesthetics.length,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: _saveBar(theme, picked),
      ),
    );
  }

  Widget _topBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
      child: Row(
        children: [
          if (widget.onCancel != null)
            IconButton(
              tooltip: 'Back to my wardrobe',
              onPressed: _saving ? null : widget.onCancel,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          const Spacer(),
          TextButton.icon(
            onPressed: _saving ? null : widget.onLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Log out'),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(ThemeData theme, Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow('Hey ${displayName(widget.user.email)}'),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: "What's your "),
                TextSpan(
                  text: 'vibe?',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: readable(accent, theme.brightness),
                  ),
                ),
              ],
            ),
            style: serif(44),
          ),
          const SizedBox(height: 10),
          Text(
            'Pick the aesthetic that feels most like you. '
            'You can change it any time.',
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  /// "Save my aesthetic" button, floating over a dark fade at the bottom.
  Widget _saveBar(ThemeData theme, Aesthetic? picked) {
    final background = theme.scaffoldBackgroundColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.45, 1],
          colors: [
            background.withValues(alpha: 0),
            background.withValues(alpha: 0.9),
            background,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: picked == null || _saving ? null : _save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    picked == null ? 'Pick an aesthetic' : 'Save my aesthetic',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AestheticCard extends StatelessWidget {
  const _AestheticCard({
    required this.a,
    required this.selected,
    required this.onTap,
  });

  final Aesthetic a;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Color(a.color);
    final radius = BorderRadius.circular(24);
    return AnimatedScale(
      scale: selected ? 1.03 : 1.0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            stops: const [0, 0.8],
            colors: [
              c.withValues(alpha: selected ? 0.85 : 0.5),
              const Color(0xFF16161B),
            ],
          ),
          border: Border.all(
            color: selected ? c : Colors.white.withValues(alpha: 0.08),
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: c.withValues(alpha: 0.45),
                blurRadius: 30,
                spreadRadius: -6,
                offset: const Offset(0, 12),
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.25),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Icon(
                          aestheticIcon(a.id),
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: selected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                key: ValueKey('on'),
                                color: Colors.white,
                                size: 26,
                              )
                            : const SizedBox.shrink(key: ValueKey('off')),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(a.name, style: serif(22, color: Colors.white)),
                  const SizedBox(height: 6),
                  Text(
                    a.vibe,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
