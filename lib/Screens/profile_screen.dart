import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, authSnapshot) {
          if (authSnapshot.hasError) {
            return const Center(child: Text('Could not load the signed-in user.'));
          }

          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = authSnapshot.data;
          if (user == null) {
            return const Center(child: Text('Please sign in to view your profile.'));
          }

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.hasError) {
                return const Center(child: Text('Could not load your profile.'));
              }

              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final profile = profileSnapshot.data;
              final roleValue = profile?.data()?['role'];
              final role = roleValue is String && roleValue.trim().isNotEmpty
                  ? roleValue
                  : 'Not set';

              return SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(
                    Theme.of(context).extension<AppSpacing>()!.medium,
                  ),
                  child: Column(
                    spacing: Theme.of(context).extension<AppSpacing>()!.medium,
                    children: [
                      const CircleAvatar(
                        radius: 50,
                        child: Icon(Icons.person, size: 45),
                      ),
                      ListTile(
                        leading: const Icon(Icons.email),
                        title: const Text('Email'),
                        subtitle: Text(user.email ?? 'No email available'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.work),
                        title: const Text('Role'),
                        subtitle: Text(role),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
