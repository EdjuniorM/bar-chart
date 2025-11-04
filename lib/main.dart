import 'package:flutter/material.dart';
import 'package:testes/bar.dart';

void main() {
  runApp(const MaterialApp(home: DemoScreen()));
}

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = <BarData>[
      BarData(label: 'Jan', value: 150, color: Colors.blue),
      BarData(label: 'Fev', value: 230, color: Colors.green),
      BarData(label: 'Mar', value: 180, color: Colors.orange),
      BarData(label: 'Abr', value: 300, color: Colors.red),
      BarData(label: 'Mai', value: 270, color: Colors.purple),
    ];

    final axis = AxisConfig(
      ySteps: 5,
      xLabelFormatter: (d, _) => d.label,
      yLabelFormatter: (v) => v.toStringAsFixed(0),
      xLabelStyle: const TextStyle(fontSize: 12),
      yLabelStyle: const TextStyle(fontSize: 10),
    );

    final style = const BarChartStyle(
      padding: EdgeInsets.fromLTRB(44, 16, 16, 40),
      barGap: 10,
      barRadius: Radius.circular(6),
      defaultBarColor: Color(0xFF90CAF9),
      hoverBarColor: Color(0xFF64B5F6),
      tapFlashColor: Color(0xFF1976D2),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Bar Chart (clique sem seleção)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: BarChart(
          data: data,
          axis: axis,
          style: style,
          tapHighlightMs: 120, // “flash” rápido; use 0 para nenhum efeito
          onBarTap: (i, entry) async {
            // abre seu modal aqui
            await showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: Text('Clique em ${entry.label}'),
                content: Text('Valor: ${entry.value.toStringAsFixed(0)}'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
