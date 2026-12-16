// T-080: the shared state models of 7-12 and `EmptyState` v0, size `small`
// (table 7-12-a column `small`, table 7-12-b; ST-01, ST-04, ST-05, ST-09,
// ST-10, ST-11, ST-12).
//
// `small` replaces the content of a card (HM-03, LC-07) or a Popover
// (TB-03): a frameless block with one message and at most one `secondary`
// `md` button. The parent gives the outer padding (ST-05). All text comes
// from the copy catalog through the view model (CM-10, ST-09).
//
// Not in this slice (T-080 non-goals): `regular` (its icon is required,
// ST-02, and the icon set waits for ADR-UI-005), `ErrorState` (fixed error
// icon, same ADR, and the retry loading state, BU-04 / MO-13), `Skeleton`
// (MO-12), `FeedbackKind`, `StateAction.loading` / `loadingLabel` (they
// arrive with the AppButton loading slice).
//
// D0 (T-080):
// - Table 7-12-b rounds each line up to whole px at intermediate scales, so
//   the message box has `minHeight = ceil(28 × s)`.
// - The 7-12 sample writes `const EmptyState(...)`; the asserts read fields
//   of `vm`, which Dart does not allow in a const constructor's initializer
//   list, so the constructor is not const (the asserts are the contract).
// - `EmptyState` with `StateSize.regular` asserts in this slice instead of
//   drawing an icon-less block that ST-02 forbids.

import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// `regular` takes the place of MainContent (PG-01); `small` the content of
/// a card or Popover (7-12).
enum StateSize { regular, small }

/// The role of an action button (ST-04).
enum StateEmphasis { primary, secondary }

/// One action of a state block (ST-04): an `AppButton` of size `md`.
final class StateAction {
  /// [label] from the copy catalog, at most three words (BU-03).
  const StateAction({
    required this.label,
    required this.onPressed,
    this.emphasis = StateEmphasis.secondary,
  });

  final String label;
  final VoidCallback onPressed;
  final StateEmphasis emphasis;
}

/// The input of a state block (7-12 contract).
final class StateVM {
  /// An empty state: [title] is the only text in `small` (the message).
  const StateVM.empty({
    required this.title,
    this.description,
    this.icon,
    this.action,
    this.secondaryAction,
  }) : retry = null;

  /// An error state (ST-03): [retry] is required.
  const StateVM.error({
    required this.title,
    this.description,
    required StateAction this.retry,
    this.secondaryAction,
  })  : icon = null,
        action = null;

  final String title;
  final String? description;
  final IconData? icon;
  final StateAction? action;
  final StateAction? secondaryAction;
  final StateAction? retry;
}

/// "Nothing to show" (7-12). Only [StateSize.small] exists in this slice.
class EmptyState extends StatelessWidget {
  EmptyState({super.key, required this.vm, this.size = StateSize.regular})
      : assert(size == StateSize.small,
            'EmptyState regular needs its icon (ST-02): waits for ADR-UI-005'),
        // ST-05: small has only the message and at most one button.
        assert(size != StateSize.small || vm.description == null,
            'ST-05: small has no description'),
        assert(size != StateSize.small || vm.secondaryAction == null,
            'ST-05: small has no secondaryAction'),
        assert(size != StateSize.small || vm.icon == null,
            'ST-05: EmptyState small has no icon'),
        // ST-04, ST-12: small always uses a secondary button.
        assert(
            size != StateSize.small ||
                vm.action == null ||
                vm.action!.emphasis == StateEmphasis.secondary,
            'ST-04: small has only a secondary button'),
        assert(vm.retry == null, 'EmptyState takes StateVM.empty');

  final StateVM vm;
  final StateSize size;

  /// The message text box.
  static const Key messageKey = Key('EmptyState.message');

  @override
  Widget build(BuildContext context) {
    final TokenColors colors = context.colors;
    final double messageLine =
        MediaQuery.textScalerOf(context).scale(DesignTokens.textBody.line);
    final StateAction? action = vm.action;

    // Table 7-12-a, small: message `body` in `text-secondary`, start
    // aligned; it wraps and never cuts (ST-05, CM-07).
    final Widget message = ConstrainedBox(
      key: messageKey,
      constraints: BoxConstraints(minHeight: messageLine.ceilToDouble()),
      child: Text(
        vm.title,
        textAlign: TextAlign.start,
        softWrap: true,
        style: context.text.body.copyWith(color: colors.textSecondary),
      ),
    );

    // ST-11: one container node with the message (no header in small, no
    // live region: being empty is not an event); the button keeps its own
    // node. The block itself is neither tappable nor focusable (ST-10).
    return Semantics(
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          message,
          if (action != null) ...<Widget>[
            const SizedBox(height: DesignTokens.space3),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: action.label,
                onPressed: action.onPressed,
                variant: AppButtonVariant.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
