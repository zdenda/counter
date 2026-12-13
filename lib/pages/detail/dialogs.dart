import 'package:counter/model/app_model.dart';
import 'package:counter/model/objects/counter.dart';
import 'package:counter/model/objects/event.dart';
import 'package:counter/utils/extensions.dart';
import 'package:counter/utils/first_day_of_week.dart';
import 'package:counter/utils/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jiffy/jiffy.dart';
import 'package:provider/provider.dart';


class Dialogs {

  static void showEditDialog(BuildContext context, Counter? counter) async {
    final appModel = Provider.of<AppModel>(context, listen: false);

    String? newName = await showDialog<String>(
        context: context,
        builder: (BuildContext context) {
          String? name; // stays null until the user types
          return AlertDialog(
            title: const Text('Edit counter'),
            content: TextFormField(
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name'),
              initialValue: counter!.name,
              onChanged: (value) => name = value.trim(),
            ),
            actions: <Widget>[
              MyTextButton(text: 'CANCEL', onPressed: () => Navigator.of(context).pop()),
              MyTextButton(text: 'OK', onPressed: () => Navigator.of(context).pop(name)),
            ],
          );
        });

    if (!newName.isNullOrEmpty()) {
      counter!.name = newName!;
      await appModel.updateCounter(counter);
    }
  }

  static void showRemoveDialog(BuildContext context, Counter? counter) async {
    final appModel = Provider.of<AppModel>(context, listen: false);

    bool? result = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Remove this counter?'),
            //content: Text("Permanently remove the counter \"${counter.name}\"?"),
            actions: <Widget>[
              MyTextButton(text: 'CANCEL', onPressed: () => Navigator.of(context).pop(false)),
              MyTextButton(text: 'REMOVE', onPressed: () => Navigator.of(context).pop(true)),
            ],
          );
        }
    );

    if (result == true) {
      await appModel.deleteCounter(counter!);
      Navigator.pop(context);
    }
  }

  static void showDeleteEventDialog(BuildContext context, Event event) async {
    final appModel = Provider.of<AppModel>(context, listen: false);

    bool? result = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Remove event?'),
            //content: Text("Permanently remove the counter \"${counter.name}\"?"),
            actions: <Widget>[
              MyTextButton(text: 'CANCEL', onPressed: () => Navigator.of(context).pop(false)),
              MyTextButton(text: 'REMOVE', onPressed: () => Navigator.of(context).pop(true)),
            ],
          );
        }
    );

    if (result == true) {
      await appModel.deleteEvent(event);
    }
  }

  static void showEditNoteDialog(BuildContext context, Event event) async {
    final appModel = Provider.of<AppModel>(context, listen: false);

    String? note = await showDialog<String>(
        context: context,
        builder: (BuildContext context) {
          String? result;
          return StatefulBuilder(builder: (context, setState) {
            return AlertDialog(
              title: const Text('Edit event note'),
              content: TextFormField(
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Note'),
                initialValue: event.note ?? "",
                onChanged: (value) {
                  result = value.trim();
                },
              ),
              actions: <Widget>[
                MyTextButton(text: 'CANCEL', onPressed: () => Navigator.of(context).pop()),
                MyTextButton(text: 'OK', onPressed: () => Navigator.of(context).pop(result)),
              ],
            );
          });
        });

    if (note != null) {
      await appModel.addNote(event, note);
    }
  }

  static void showEditNoteTimeDialog(BuildContext context, Event event) async {
    final appModel = Provider.of<AppModel>(context, listen: false);

    Future<void> pickDate(DateTime initialDate, void Function(DateTime) onDatePicked) async {
      // asked every time, so a change in Android's settings shows at once
      final int? firstDayOfWeek = await SystemFirstDayOfWeek.index();
      if (!context.mounted) return;

      final DateTime? value = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          builder: (context, child) => firstDayOfWeek == null
              ? child!
              : Localizations.override(
                  context: context,
                  delegates: [FirstDayOfWeekLocalizationsDelegate(firstDayOfWeek)],
                  child: child,
                ));
      if (value != null) onDatePicked(value);
    }

    pickTime(DateTime initialDate, void Function(TimeOfDay) onTimePicked) => {
          showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(initialDate),
          ).then((value) => {if (value != null) onTimePicked(value)})
        };

    DateTime? time = await showDialog<DateTime>(
        context: context,
        builder: (BuildContext context) {
          DateTime result = event.time.copy();
          return AlertDialog(
            title: const Text('Edit event time'),
            content: StatefulBuilder(builder: (context, setState) {
              return Column(children: [
                InkWell(
                    onTap: () =>
                        pickDate(result, (date) => setState(() => result = result.applyDate(date))),
                    child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(Jiffy.parseFromDateTime(result).yMMMd),
                          const Icon(Icons.edit, size: 18)
                        ]))),
                InkWell(
                    onTap: () =>
                        pickTime(result, (time) => setState(() => result = result.applyTime(time))),
                    child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [Text(Jiffy.parseFromDateTime(result).Hm), const Icon(Icons.edit, size: 18)]))),
              ]);
            }),
            scrollable: true,
            actions: [
              MyTextButton(text: 'CANCEL', onPressed: () => Navigator.of(context).pop()),
              MyTextButton(text: 'OK', onPressed: () => Navigator.of(context).pop(result))
            ],
          );
        });

    if (time != null) {
      await appModel.updateTime(event, time);
    }
  }

}
