import 'package:flutter_test/flutter_test.dart';
import 'package:syncpace_couchbaselite/services/insights.dart';

void main() {
  group('Weekly insights', () {
    test('calculates the last seven calendar days', () {
      final result = calculateWeeklyInsights(
        now: DateTime(2026, 12, 3),
        tasks: [
          InsightTask(date: DateTime(2026, 11, 27), completed: true),
          InsightTask(date: DateTime(2026, 11, 28), completed: false),
          InsightTask(date: DateTime(2026, 12, 3), completed: true),
          InsightTask(date: DateTime(2026, 11, 26), completed: true),
        ],
        focusSessions: [
          InsightFocusSession(
            date: DateTime(2026, 12, 1),
            minutes: 25,
          ),
          InsightFocusSession(
            date: DateTime(2026, 12, 3),
            minutes: 50,
          ),
        ],
        checkIns: [
          InsightCheckIn(
            date: DateTime(2026, 12, 1),
            stress: 6,
            mood: 'Happy',
          ),
          InsightCheckIn(
            date: DateTime(2026, 12, 3),
            stress: 8,
            mood: 'Happy',
          ),
        ],
      );

      expect(result.startDate, DateTime(2026, 11, 27));
      expect(result.endDate, DateTime(2026, 12, 3));
      expect(result.plannedTasks, 3);
      expect(result.completedTasks, 2);
      expect(result.focusMinutes, 75);
      expect(result.averageStress, 7);
      expect(result.checkInCount, 2);
      expect(result.suggestions.length, greaterThanOrEqualTo(3));
    });
  });

  group('Monthly insights', () {
    test('handles an empty month', () {
      final result = calculateMonthlyInsights(
        month: DateTime(2026, 12, 15),
        tasks: [],
        focusSessions: [],
        checkIns: [],
      );

      expect(result.month, DateTime(2026, 12, 1));
      expect(result.plannedTasks, 0);
      expect(result.completedTasks, 0);
      expect(result.focusMinutes, 0);
      expect(result.averageStress, isNull);
      expect(result.checkInCount, 0);
      expect(result.bestProductivePeriod, 'No focus sessions recorded');
      expect(result.previousMonthTaskDifference, 0);
      expect(result.suggestions.length, greaterThanOrEqualTo(3));
    });

    test('calculates a month containing data', () {
      final result = calculateMonthlyInsights(
        month: DateTime(2026, 12, 10),
        tasks: [
          InsightTask(date: DateTime(2026, 12, 2), completed: true),
          InsightTask(date: DateTime(2026, 12, 9), completed: true),
          InsightTask(date: DateTime(2026, 12, 15), completed: false),
          InsightTask(date: DateTime(2026, 11, 20), completed: true),
        ],
        focusSessions: [
          InsightFocusSession(
            date: DateTime(2026, 12, 2),
            minutes: 30,
          ),
          InsightFocusSession(
            date: DateTime(2026, 12, 9),
            minutes: 60,
          ),
          InsightFocusSession(
            date: DateTime(2026, 12, 15),
            minutes: 45,
          ),
        ],
        checkIns: [
          InsightCheckIn(
            date: DateTime(2026, 12, 2),
            stress: 4,
            mood: 'Calm',
          ),
          InsightCheckIn(
            date: DateTime(2026, 12, 15),
            stress: 6,
            mood: 'Happy',
          ),
        ],
      );

      expect(result.plannedTasks, 3);
      expect(result.completedTasks, 2);
      expect(result.focusMinutes, 135);
      expect(result.averageStress, 5);
      expect(result.checkInCount, 2);
      expect(result.weeklyFocusMinutes['Week 1'], 30);
      expect(result.weeklyFocusMinutes['Week 2'], 60);
      expect(result.weeklyFocusMinutes['Week 3'], 45);
      expect(result.bestProductivePeriod, 'Week 2 (60 minutes)');
      expect(result.previousMonthTaskDifference, 1);
      expect(result.previousMonthComparison, '+1 tasks vs last month');
    });

    test('respects calendar month boundaries', () {
      final result = calculateMonthlyInsights(
        month: DateTime(2026, 2, 1),
        tasks: [
          InsightTask(date: DateTime(2026, 1, 31), completed: true),
          InsightTask(date: DateTime(2026, 2, 1), completed: true),
          InsightTask(date: DateTime(2026, 2, 28), completed: false),
          InsightTask(date: DateTime(2026, 3, 1), completed: true),
        ],
        focusSessions: [],
        checkIns: [],
      );

      expect(result.plannedTasks, 2);
      expect(result.completedTasks, 1);
    });

    test('compares completed tasks with the previous month', () {
      final result = calculateMonthlyInsights(
        month: DateTime(2026, 12, 1),
        tasks: [
          InsightTask(date: DateTime(2026, 11, 5), completed: true),
          InsightTask(date: DateTime(2026, 11, 8), completed: true),
          InsightTask(date: DateTime(2026, 11, 9), completed: false),
          InsightTask(date: DateTime(2026, 12, 2), completed: true),
          InsightTask(date: DateTime(2026, 12, 3), completed: true),
          InsightTask(date: DateTime(2026, 12, 4), completed: true),
        ],
        focusSessions: [],
        checkIns: [],
      );

      expect(result.previousMonthTaskDifference, 1);
      expect(result.previousMonthComparison, '+1 tasks vs last month');
    });

    test('reports a negative previous-month comparison', () {
      final result = calculateMonthlyInsights(
        month: DateTime(2026, 12, 1),
        tasks: [
          InsightTask(date: DateTime(2026, 11, 5), completed: true),
          InsightTask(date: DateTime(2026, 11, 8), completed: true),
          InsightTask(date: DateTime(2026, 12, 2), completed: true),
        ],
        focusSessions: [],
        checkIns: [],
      );

      expect(result.previousMonthTaskDifference, -1);
      expect(result.previousMonthComparison, '-1 tasks vs last month');
    });
  });
}
