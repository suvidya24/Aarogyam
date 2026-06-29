import 'package:aarogyam/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class DashboardTile {
  const DashboardTile(this.title, this.icon);
  final String title;
  final IconData icon;
}

class BaseDashboardScaffold extends StatelessWidget {
  const BaseDashboardScaffold({
    super.key,
    required this.title,
    required this.tiles,
  });

  final String title;
  final List<DashboardTile> tiles;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useSidebar = width >= 900;
    final body = GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: width > 1200 ? 4 : width > 700 ? 2 : 1,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.6,
      ),
      itemCount: tiles.length,
      itemBuilder: (context, i) {
        final tile = tiles[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(tile.icon, size: 32, color: Theme.of(context).colorScheme.primary),
                const Spacer(),
                Text(tile.title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        );
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            onPressed: () => context.read<AppAuthProvider>().signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Row(
        children: [
          if (useSidebar)
            NavigationRail(
              selectedIndex: 0,
              labelType: NavigationRailLabelType.all,
              destinations: tiles
                  .map((tile) => NavigationRailDestination(
                        icon: Icon(tile.icon),
                        label: Text(tile.title),
                      ))
                  .toList(),
            ),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: useSidebar
          ? null
          : NavigationBar(
              selectedIndex: 0,
              destinations: tiles
                  .take(4)
                  .map((tile) => NavigationDestination(icon: Icon(tile.icon), label: tile.title))
                  .toList(),
            ),
    );
  }
}
