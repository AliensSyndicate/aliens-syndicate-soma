import 'package:bruci/domain/plus/group_billing.dart';
import 'package:bruci/domain/plus/plus_plans.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlusPlans', () {
    test('tier lookup and the 100-member ceiling', () {
      expect(PlusPlans.forMembers(5)!.maxMembers, 5);
      expect(PlusPlans.forMembers(6)!.maxMembers, 10);
      expect(PlusPlans.forMembers(101), isNull);
      expect(PlusPlans.nextAbove(50)!.maxMembers, 100);
      expect(PlusPlans.nextAbove(100), isNull);
    });

    test('no invite beyond capacity without an upgrade', () {
      expect(
        PlusPlans.decideInvite(members: 4, capacity: 5).kind,
        InviteDecisionKind.allowed,
      );
      final InviteDecision full = PlusPlans.decideInvite(members: 5, capacity: 5);
      expect(full.kind, InviteDecisionKind.upgradeRequired);
      expect(full.nextTier!.maxMembers, 10);
      // No teto não se sugere plano inexistente.
      final InviteDecision top = PlusPlans.decideInvite(members: 100, capacity: 100);
      expect(top.kind, InviteDecisionKind.ceilingReached);
      expect(top.nextTier, isNull);
    });
  });

  group('GroupBilling', () {
    final DateTime due = DateTime.utc(2026, 1, 31, 12);

    test('7 days active, 7 days inactive, then deleted', () {
      final GroupBilling b = GroupBilling(paidThrough: due);
      expect(b.statusAt(due), GroupAccessStatus.active);
      expect(b.statusAt(due.add(const Duration(days: 7, milliseconds: -1))), GroupAccessStatus.active);
      expect(b.statusAt(due.add(const Duration(days: 7))), GroupAccessStatus.inactive);
      expect(b.statusAt(due.add(const Duration(days: 14, milliseconds: -1))), GroupAccessStatus.inactive);
      expect(b.statusAt(due.add(const Duration(days: 14))), GroupAccessStatus.deleted);
    });

    test('voluntary cancellation has no grace by default', () {
      final GroupBilling b = GroupBilling(paidThrough: due, cancelledVoluntarily: true);
      expect(b.statusAt(due), GroupAccessStatus.inactive);
    });

    test('paying again moves the due date and restores access', () {
      final DateTime inactiveMoment = due.add(const Duration(days: 9));
      expect(GroupBilling(paidThrough: due).statusAt(inactiveMoment), GroupAccessStatus.inactive);
      final GroupBilling renewed = GroupBilling(paidThrough: due.add(const Duration(days: 30)));
      expect(renewed.statusAt(inactiveMoment), GroupAccessStatus.active);
    });
  });
}
