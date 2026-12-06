import 'package:flutter/material.dart';
import 'package:smart_store_lite/Screens/auth_screen.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Profile'),
        elevation: 10.0,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                (route) => false,
              );
            },
            icon: Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(
            Theme.of(context).extension<AppSpacing>()!.medium,
          ),
          child: Column(
            spacing: Theme.of(context).extension<AppSpacing>()!.medium,
            children: [
              CircleAvatar(radius: 50, child: Icon(Icons.person, size: 45)),
              SizedBox(
                height: Theme.of(context).extension<AppSpacing>()!.medium,
              ),
              ListTile(
                leading: Icon(Icons.person),
                title: Text('Name'),
                subtitle: Text('User Full Name'),
              ),
              ListTile(
                leading: Icon(Icons.email),
                title: Text('Email'),
                subtitle: Text('User Email'),
              ),
              ListTile(
                leading: Icon(Icons.phone),
                title: Text('Phone'),
                subtitle: Text('User Phone Number'),
              ),
              ListTile(
                leading: Icon(Icons.work),
                title: Text('Position'),
                subtitle: Text('Manager/Staff'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
