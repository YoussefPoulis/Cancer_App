import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math';

class DashboardPage extends StatelessWidget {
  final List<Map<String, dynamic>> history;

  const DashboardPage({Key? key, required this.history}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text("Prediction Statistics")),
        body: const Center(
          child: Text(
            "No data available yet.\nMake some predictions to view statistics.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    /// ----- Aggregate Data -----
    Map<String, int> cancerCounts = {};
    Map<String, double> confidenceAverages = {};
    Map<String, int> subclassCounts = {};

    for (var item in history) {
      String main = item["main"]?.split("(")[0].trim() ?? "Unknown";
      String subclass = item["sub"]?.split("(")[0].trim() ?? "Unknown";

      cancerCounts[main] = (cancerCounts[main] ?? 0) + 1;
      subclassCounts[subclass] = (subclassCounts[subclass] ?? 0) + 1;

      // Confidence parsing
      final confMatch = RegExp(
        r'Confidence: ([\d.]+)%',
      ).firstMatch(item["main"] ?? "");
      if (confMatch != null) {
        double conf = double.tryParse(confMatch.group(1) ?? "0") ?? 0;
        confidenceAverages[main] = ((confidenceAverages[main] ?? 0) + conf) / 2;
      }
    }

    /// ----- Prepare Pie Chart -----
    List<PieChartSectionData> pieSections = cancerCounts.entries.map((entry) {
      final color =
          Colors.primaries[entry.key.hashCode %
              Colors.primaries.length]; // random color
      return PieChartSectionData(
        color: color,
        title: entry.key,
        value: entry.value.toDouble(),
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    /// ----- Prepare Bar Chart (Subclasses) -----
    List<BarChartGroupData> barGroups = [];
    int index = 0;
    subclassCounts.entries.take(8).forEach((entry) {
      barGroups.add(
        BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: entry.value.toDouble(),
              color: Colors.tealAccent.shade700,
              width: 16,
              borderRadius: BorderRadius.circular(6),
            ),
          ],
        ),
      );
      index++;
    });

    /// ----- Prepare Line Chart (Confidence trend) -----
    List<FlSpot> confidenceSpots = [];
    for (int i = 0; i < history.length; i++) {
      final confMatch = RegExp(
        r'Confidence: ([\d.]+)%',
      ).firstMatch(history[i]["main"] ?? "");
      if (confMatch != null) {
        double conf = double.tryParse(confMatch.group(1) ?? "0") ?? 0;
        confidenceSpots.add(FlSpot(i.toDouble(), conf));
      }
    }

    /// ----- Find Top 3 Cancer Types -----
    List<MapEntry<String, int>> top3 = cancerCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    top3 = top3.take(3).toList();

    return Scaffold(
      appBar: AppBar(title: const Text("Prediction Statistics Dashboard")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Summary
            Text(
              "📊 Total Predictions: ${history.length}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Text(
              "🏆 Top 3 Most Common Cancers:",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            for (var t in top3)
              Text(
                "• ${t.key} (${t.value} cases)",
                style: const TextStyle(fontSize: 14),
              ),

            const SizedBox(height: 25),

            /// Pie Chart (Cancer Type Distribution)
            const Text(
              "Cancer Type Distribution",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 250,
              child: PieChart(
                PieChartData(
                  sections: pieSections,
                  centerSpaceRadius: 50,
                  sectionsSpace: 3,
                ),
              ),
            ),
            const Divider(height: 30),

            /// Bar Chart (Subclass Counts)
            const Text(
              "Subclass Prediction Frequency",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, _) {
                          final name = subclassCounts.keys.elementAt(
                            val.toInt(),
                          );
                          return Transform.rotate(
                            angle: -pi / 4,
                            child: Text(
                              name,
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: barGroups,
                ),
              ),
            ),
            const Divider(height: 30),

            /// Line Chart (Real-time Confidence Trend)
            const Text(
              "Real-Time Confidence Trend",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  lineBarsData: [
                    LineChartBarData(
                      spots: confidenceSpots,
                      isCurved: true,
                      color: Colors.blueAccent,
                      dotData: FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.blueAccent.withOpacity(0.2),
                      ),
                    ),
                  ],
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (v, _) {
                          return Text(
                            v.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
