import 'package:flutter/material.dart';

class AdminOrderScreen extends StatelessWidget {
  const AdminOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: DataTable(
        columns: const [
          DataColumn(label: Text("Name")),
          DataColumn(label: Text("Email")),
          DataColumn(label: Text("Role")),
          DataColumn(label: Text("Status")),
          DataColumn(label: Text("Actions")),
        ],
        rows: List.generate(5, (index) {
          return DataRow(
            cells: [
              DataCell(Text("User $index")),
              DataCell(Text("user$index@gmail.com")),
              const DataCell(Text("Buyer")),
              const DataCell(Text("Active")),
              DataCell(
                Row(
                  children: const [
                    Icon(Icons.edit, color: Colors.blue),
                    SizedBox(width: 10),
                    Icon(Icons.delete, color: Colors.red),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
