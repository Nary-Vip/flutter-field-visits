import 'package:material_ui/material_ui.dart';

import '../../common/theme/app_motion.dart';
import '../../common/theme/app_theme.dart';
import '../../common/widgets/app_action_bar.dart';
import '../../common/widgets/app_button.dart';
import '../../common/widgets/app_entrance.dart';
import '../../common/widgets/app_select_field.dart';
import '../../common/widgets/app_text_field.dart';
import '../../core/log_error.dart';
import '../../core/validators/visit_validators.dart';
import '../../data/database.dart';
import '../../data/visit_repository.dart';
import 'widgets/outcome_label.dart';

class LogVisitPage extends StatefulWidget {
  const LogVisitPage({
    required this.repository,
    required this.onSaved,
    super.key,
  });

  final VisitRepository repository;
  final VoidCallback onSaved;

  @override
  State<LogVisitPage> createState() => _LogVisitPageState();
}

class _LogVisitPageState extends State<LogVisitPage> {
  final _formKey = GlobalKey<FormState>();
  final _shopName = TextEditingController();
  final _note = TextEditingController();
  VisitOutcome? _outcome;
  bool _saving = false;
  bool _saveFailed = false;

  @override
  void dispose() {
    _shopName.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final outcome = _outcome;
    if (!_formKey.currentState!.validate() || outcome == null) return;
    final onSaved = widget.onSaved;

    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.repository.addVisit(
        shopName: _shopName.text,
        outcome: outcome,
        note: _note.text.trim().isEmpty ? null : _note.text,
      );
    } catch (error, stackTrace) {
      logError('Could not save the visit', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop();
    onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 552),
              child: AppEntrance(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          'Log a visit',
                          style: AppTextStyles.pageTitle,
                        ),
                      ),
                      const SizedBox(height: 28),
                      AppTextField(
                        label: 'Shop name',
                        controller: _shopName,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.words,
                        validator: validateShopName,
                      ),
                      const SizedBox(height: 16),
                      AppSelectField<VisitOutcome>(
                        label: 'Outcome',
                        options: VisitOutcome.values,
                        labelFor: (outcome) => outcome.label,
                        initialValue: _outcome,
                        onChanged: _saving ? null : (value) => _outcome = value,
                        validator: validateOutcome,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Note (optional)',
                        controller: _note,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 3,
                        maxLines: 5,
                        validator: validateNote,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: AppMotion.duration(context, AppMotion.quick),
              curve: AppMotion.curve,
              child: _saveFailed
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          'Could not save the visit. Try again.',
                          style: AppTextStyles.supporting.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            AppButton(
              label: _saving ? 'Saving…' : 'Save',
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
