import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// The exercise page's tab bar on the page's ground, [tabs] in Forge's
/// theme.
Widget _tabs(BuildContext context, List<String> tabs) => DefaultTabController(
  length: tabs.length,
  child: ColoredBox(
    color: ForgeStyle.of(context).colors.ground,
    child: TabBar(tabs: [for (final tab in tabs) Tab(text: tab)]),
  ),
);

@widgetbook.UseCase(name: 'Exercise page', type: TabBar)
Widget exerciseTabs(BuildContext context) =>
    _tabs(context, const ['How to do it', 'Details', 'Performance']);

@widgetbook.UseCase(name: 'Preview, without Performance', type: TabBar)
Widget exercisePreviewTabs(BuildContext context) =>
    _tabs(context, const ['How to do it', 'Details']);
