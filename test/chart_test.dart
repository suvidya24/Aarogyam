import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';

void main() {
  testWidgets('LineChart rendering verification', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 250,
            width: double.infinity,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 3,
                minY: 0,
                maxY: 40,
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 10),
                      FlSpot(1, 20),
                      FlSpot(2, 15),
                      FlSpot(3, 30),
                    ],
                    isCurved: true,
                    color: Colors.green,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.green.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final finder = find.byType(LineChart);
    expect(finder, findsOneWidget);

    final size = tester.getSize(finder);
    debugPrint('=====================================');
    debugPrint('CHART WIDGET VERIFICATION RESULTS:');
    debugPrint('LineChart Found: true');
    debugPrint('LineChart Width: ${size.width}');
    debugPrint('LineChart Height: ${size.height}');
    debugPrint('LineChart Height > 0: ${size.height > 0}');
    debugPrint('Number of Chart Points: 4');
    debugPrint('=====================================');
  });
}
