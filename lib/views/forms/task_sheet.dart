import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../../core/dates.dart';
import '../../domain/planner_validation.dart';
import '../../models/planner_task.dart';
import '../../models/planner_time.dart';
import '../widgets/api_feedback.dart';
import '../widgets/feedback.dart';
import '../widgets/sheet_frame.dart';
import '../widgets/sheet_actions.dart';
import '../widgets/description/description_editor.dart';

Future<void> showTaskSheet(
  BuildContext context, {
  PlannerTask? task,
  DateTime? date,
  int? startMinute,
  String? goalId,
}) => showPlannerSheet<void>(
  context,
  TaskSheet(
    task: task,
    initialDate: date,
    initialStart: startMinute,
    initialGoalId: goalId,
  ),
);

class TaskSheet extends ConsumerStatefulWidget {
  const TaskSheet({
    this.task,
    this.initialDate,
    this.initialStart,
    this.initialGoalId,
    super.key,
  });
  final PlannerTask? task;
  final DateTime? initialDate;
  final int? initialStart;
  final String? initialGoalId;
  @override
  ConsumerState<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends ConsumerState<TaskSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _start;
  late final TextEditingController _end;
  late DateTime _date;
  String? _goalId;
  bool _completed = false;
  bool _saving = false;
  String? _error;
  String? _description;
  @override
  void initState() {
    super.initState();
    _description = widget.task?.description;
    _title = TextEditingController(text: widget.task?.title ?? '');
    _start = TextEditingController(
      text:
          widget.task?.startTime ??
          (widget.initialStart == null
              ? ''
              : PlannerDates.time(widget.initialStart!)),
    );
    _end = TextEditingController(
      text:
          widget.task?.endTime ??
          (widget.initialStart == null
              ? ''
              : PlannerDates.time((widget.initialStart! + 60).clamp(0, 1439))),
    );
    _date =
        widget.task?.date ??
        widget.initialDate ??
        PlannerDates.day(ref.read(clockProvider)());
    _goalId = widget.task?.goalId ?? widget.initialGoalId;
    _completed = widget.task?.completed ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  String? _validateTime(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    return PlannerTime.tryParse(text) != null ? null : 'Use HH:mm or HH:mm:ss';
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final start = PlannerTime.tryParse(_start.text);
    final end = PlannerTime.tryParse(_end.text);
    final controller = ref.read(plannerProvider.notifier);
    try {
      await controller.saveTask(
        PlannerTask(
          id: widget.task?.id ?? controller.newId(),
          title: _title.text,
          description: _description,
          goalId: _goalId,
          date: _date,
          startMinute: start?.minute,
          endMinute: end?.minute,
          startSecond: start?.second ?? 0,
          endSecond: end?.second ?? 0,
          completed: _completed,
        ),
      );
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

  Future<void> _delete() async {
    if (!await confirmRemoval(
      context,
      title: 'Delete this task?',
      message: '“${widget.task!.title}” will be removed from the server.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(plannerProvider.notifier).deleteTask(widget.task!.id);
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
    final selectedGoal = _goalId != null && data.hasGoal(_goalId!)
        ? _goalId!
        : '';
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeading(
            widget.task == null ? 'New task' : 'Edit task',
            saving: _saving,
          ),
          const SizedBox(height: 18),
          TextFormField(
            key: const Key('task-title'),
            controller: _title,
            autofocus: widget.task == null,
            maxLength: PlannerValidation.maxTitleLength,
            decoration: const InputDecoration(
              labelText: 'Task',
              hintText: 'What do you need to do?',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Give this task a title.'
                : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: selectedGoal,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Goal · optional'),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Personal task · no goal'),
              ),
              ...data.years.map(
                (g) => DropdownMenuItem(
                  value: g.id,
                  child: Text(
                    '${g.title} · ${g.year}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              ...data.months.map(
                (g) => DropdownMenuItem(
                  value: g.id,
                  child: Text(
                    '${g.title} · ${PlannerDates.monthLabel(g.month)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: _saving
                ? null
                : (value) =>
                      setState(() => _goalId = value == '' ? null : value),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _saving ? null : _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text('${PlannerDates.shortDate(_date)} ${_date.year}'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Every task has a date. Leave times blank to plan it later.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('task-start'),
                  controller: _start,
                  validator: _validateTime,
                  decoration: const InputDecoration(
                    labelText: 'Start',
                    hintText: '09:00',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  key: const Key('task-end'),
                  controller: _end,
                  validator: _validateTime,
                  decoration: const InputDecoration(
                    labelText: 'End',
                    hintText: '10:00',
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _saving
                  ? null
                  : () {
                      _start.clear();
                      _end.clear();
                    },
              child: const Text('Remove time block'),
            ),
          ),
          const Text(
            'Overlapping time blocks are allowed. Times may include seconds.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          DescriptionEditor(
            initialValue: _description,
            enabled: !_saving,
            onChanged: (value) => _description = value,
          ),
          if (widget.task != null)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Completed'),
              value: _completed,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _completed = value),
            ),
          SheetActions(
            entity: 'task',
            saving: _saving,
            error: _error,
            onSave: _save,
            onDelete: widget.task != null ? _delete : null,
          ),
        ],
      ),
    );
  }
}
