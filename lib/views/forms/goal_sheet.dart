import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/dates.dart';
import '../../domain/planner_validation.dart';
import '../../models/month_goal.dart';
import '../../models/year_goal.dart';
import '../widgets/api_feedback.dart';
import '../widgets/feedback.dart';
import '../widgets/sheet_frame.dart';
import '../widgets/sheet_actions.dart';
import '../widgets/description/description_editor.dart';

Future<void> showYearGoalSheet(
  BuildContext context, {
  YearGoal? goal,
  required int year,
}) => showPlannerSheet<void>(
  context,
  GoalSheet(yearGoal: goal, initialPeriod: DateTime(year)),
);
Future<void> showMonthGoalSheet(
  BuildContext context, {
  MonthGoal? goal,
  required DateTime month,
  String? yearGoalId,
}) => showPlannerSheet<void>(
  context,
  GoalSheet(
    isMonthly: true,
    monthGoal: goal,
    initialPeriod: month,
    yearGoalId: yearGoalId,
  ),
);

class GoalSheet extends ConsumerStatefulWidget {
  const GoalSheet({
    required this.initialPeriod,
    this.isMonthly = false,
    this.yearGoal,
    this.monthGoal,
    this.yearGoalId,
    super.key,
  });
  final DateTime initialPeriod;
  final bool isMonthly;
  final YearGoal? yearGoal;
  final MonthGoal? monthGoal;
  final String? yearGoalId;
  @override
  ConsumerState<GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends ConsumerState<GoalSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _year;
  late int _month;
  late bool _monthly;
  String? _parentId;
  bool _saving = false;
  String? _error;
  String? _description;
  String? get _id => widget.yearGoal?.id ?? widget.monthGoal?.id;
  @override
  void initState() {
    super.initState();
    _monthly = widget.isMonthly;
    _description =
        widget.yearGoal?.description ?? widget.monthGoal?.description;
    final period =
        widget.monthGoal?.month ??
        (widget.yearGoal == null
            ? widget.initialPeriod
            : DateTime(widget.yearGoal!.year));
    _title = TextEditingController(
      text: widget.yearGoal?.title ?? widget.monthGoal?.title ?? '',
    );
    _year = TextEditingController(text: '${period.year}');
    _month = period.month;
    _parentId = widget.monthGoal?.yearGoalId ?? widget.yearGoalId;
  }

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final controller = ref.read(plannerProvider.notifier);
    final router = GoRouter.of(context);
    final year = int.parse(_year.text);
    final id = _id ?? controller.newId();
    try {
      final savedId = _monthly
          ? await controller.saveMonthGoal(
              MonthGoal(
                id: id,
                month: DateTime(year, _month),
                title: _title.text,
                description: _description,
                yearGoalId: _parentId,
              ),
            )
          : await controller.saveYearGoal(
              YearGoal(
                id: id,
                year: year,
                title: _title.text,
                description: _description,
                reason: widget.yearGoal?.reason ?? '',
              ),
            );
      if (!mounted) return;
      ref.read(navigationProvider.notifier)
        ..selectYear(year)
        ..selectMonth(DateTime(year, _month));
      final destination = _id != null && _monthly != widget.isMonthly
          ? '/${_monthly ? 'month' : 'year'}/$savedId'
          : null;
      final sheetRoute = ModalRoute.of(context);
      Navigator.pop(context);
      if (destination != null) {
        // Let the root sheet release its focus before replacing shell routes.
        await sheetRoute?.completed;
        router.go(destination);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = planningError(error);
        });
      }
    }
  }

  Future<void> _delete() async {
    if (!await confirmRemoval(
      context,
      title: 'Delete this goal?',
      message: 'Linked tasks and monthly outcomes will be kept. Their connection to this goal will be removed.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      final controller = ref.read(plannerProvider.notifier);
      if (widget.isMonthly) {
        await controller.deleteMonthGoal(_id!);
      } else {
        await controller.deleteYearGoal(_id!);
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = planningError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(plannerProvider).asData?.value;
    if (data == null) return const Text('Refreshing your plan…');
    final parents = data.years
        .where((g) => g.year == int.tryParse(_year.text) && g.id != _id)
        .toList();
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeading(_id == null ? 'New goal' : 'Edit goal', saving: _saving),
          const SizedBox(height: 18),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Yearly')),
              ButtonSegment(value: true, label: Text('Monthly')),
            ],
            selected: {_monthly},
            onSelectionChanged: _saving
                ? null
                : (values) => setState(() {
                    _monthly = values.first;
                    _parentId = null;
                  }),
          ),
          const SizedBox(height: 20),
          TextFormField(
            key: const Key('goal-title'),
            controller: _title,
            autofocus: _id == null,
            maxLength: PlannerValidation.maxTitleLength,
            decoration: InputDecoration(
              labelText: _monthly
                  ? 'This month’s outcome'
                  : 'What do you want to achieve?',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Give this goal a title.'
                : null,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('goal-year'),
                  controller: _year,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Year'),
                  validator: (value) {
                    final year = int.tryParse(value ?? '');
                    return year == null || year < 1 || year > 9999
                        ? 'Use a year from 1 to 9999.'
                        : null;
                  },
                  onChanged: (_) => setState(() => _parentId = null),
                ),
              ),
              if (_monthly) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _month,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Month'),
                    items: List.generate(
                      12,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text(PlannerDates.months[i]),
                      ),
                    ),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _month = value!),
                  ),
                ),
              ],
            ],
          ),
          if (_monthly) ...[
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              key: ValueKey(_year.text),
              initialValue: parents.any((g) => g.id == _parentId)
                  ? _parentId!
                  : '',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Yearly goal · optional',
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Personal outcome · no parent'),
                ),
                ...parents.map(
                  (g) => DropdownMenuItem(
                    value: g.id,
                    child: Text(g.title, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: _saving
                  ? null
                  : (value) =>
                        setState(() => _parentId = value == '' ? null : value),
            ),
          ],
          const SizedBox(height: 20),
          DescriptionEditor(
            initialValue: _description,
            enabled: !_saving,
            onChanged: (value) => _description = value,
          ),
          SheetActions(
            entity: 'goal',
            saving: _saving,
            error: _error,
            onSave: _save,
            onDelete: _id != null ? _delete : null,
          ),
        ],
      ),
    );
  }
}
