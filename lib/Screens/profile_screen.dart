import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                context.go('/sign-in');
              } on FirebaseAuthException {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sign-out failed. Try again.')),
                );
              }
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
