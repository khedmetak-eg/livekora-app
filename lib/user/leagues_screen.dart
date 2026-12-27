import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/brand.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'league_screen.dart';

class LeaguesScreen extends StatelessWidget {
  const LeaguesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final leagues = state.data?.leagues ?? const <LeagueData>[];
    return Scaffold(
      appBar: AppBar(title: const Text('الدوريات')),
      body: leagues.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
              itemCount: leagues.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final l = leagues[i];
                final top = l.table.take(3).toList();
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LeagueScreen(slug: l.slug, fallback: l)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(l.name, style: Brand.t(16, weight: FontWeight.w800)),
                              ),
                              Text('${l.table.length} فريقاً',
                                  style: Brand.t(11.5, color: Brand.muted)),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_left, size: 20),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final row in top)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 22,
                                    child: Text('${row.pos}', style: Brand.t(12, color: Brand.muted)),
                                  ),
                                  Expanded(
                                    child: Text(row.team, style: Brand.t(13.5, weight: FontWeight.w600)),
                                  ),
                                  Text('${row.pts}', style: Brand.t(13, weight: FontWeight.w800)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
