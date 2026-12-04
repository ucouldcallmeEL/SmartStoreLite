import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';
import 'package:smart_store_lite/theme/theme_provider.dart';
import 'package:smart_store_lite/profile_screen.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  @override
    void initState() {
      super.initState();
    }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings', 
          style: Theme.of(context).textTheme.titleMedium,
          ),
        actions: [
          IconButton(
            onPressed: () {
              context.read<ThemeProvider>().toggleTheme();
              }, 
            icon: 
              Icon(Theme.of(context).brightness == Brightness.dark
                ? Icons.sunny
                : Icons.nightlight_round, 
              )
          ),
          TextButton(
            onPressed: (){
              //allow the user to toggle language (?)
            },
            child: Text(
              'En',
              style: TextStyle(
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (BuildContext context) => const ProfileScreen(),
                ),
              );
            }, 
            icon: Icon(
              Icons.person, 
            )
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(Theme.of(context).extension<AppSpacing>()!.medium),
        children: [
          Text('Locations:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(height: Theme.of(context).extension<AppSpacing>()!.small),
          ListTile(
            leading:Icon(Icons.location_on_outlined),
            title: const Text('Location 1'),
            subtitle: Text('Cairo'),
            onTap: () {
              // Handle location selection
            },
          ),
          ListTile(
            leading:Icon(Icons.location_on_outlined),
            title: const Text('Location 2'),
            subtitle: Text('Alexandria'),
            onTap: () {
              // Handle location selection
            },
          ),
          const Divider(),
          Text(
            'Low-Stock Thresholds:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(height: Theme.of(context).extension<AppSpacing>()!.small),
          ListTile(
            leading:Icon(Icons.shopping_bag),
            title: const Text('Threshold 1'),
            subtitle: Text('10 items'),
            onTap: () {
              // Handle threshold selection
            },
            trailing: IconButton(
              icon: Icon(Icons.edit),
              onPressed: () {
                // Handle edit action
              },
            ),
          ),
          ListTile(
            leading:Icon(Icons.shopping_bag),
            title: const Text('Threshold 1'),
            subtitle: Text('10 items'),
            onTap: () {
              // Handle threshold selection
            },
            trailing: IconButton(
              icon: Icon(Icons.edit),
              onPressed: () {
                // Handle edit action
              },
            ),
          ),
        ],
      ),
    );
  }
}