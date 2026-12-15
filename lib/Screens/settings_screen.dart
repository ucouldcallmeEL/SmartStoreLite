import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';
import 'package:smart_store_lite/theme/theme_provider.dart';
import 'package:smart_store_lite/view_models/settings_view_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Future<void> _initialization;

  Widget _buildRoleAwareBody(SettingsViewModel viewModel) {
  return StreamBuilder<User?>(
    stream: FirebaseAuth.instance.userChanges(),
    builder: (context, authSnapshot) {
      if (authSnapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      final user = authSnapshot.data;
      if (user == null) {
        return _buildSettingsList(
          viewModel,
          isManager: false,
          roleNotice: 'Sign in to manage settings.',
        );
      }

      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, profileSnapshot) {
          final role = profileSnapshot.data?.data()?['role'];
          final isManager = role == 'Manager';

          final roleNotice = profileSnapshot.hasError
              ? 'Could not verify your role. Editing is disabled.'
              : profileSnapshot.connectionState == ConnectionState.waiting
              ? 'Checking manager access...'
              : null;

          return _buildSettingsList(
            viewModel,
            isManager: isManager,
            roleNotice: roleNotice,
          );
        },
      );
    },
  );
}

Widget _buildSettingsList(
  SettingsViewModel viewModel, {
  required bool isManager,
  required String? roleNotice,
}) {
  return FutureBuilder<void>(
    future: _initialization,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text('Could not load settings: ${snapshot.error}'),
        );
      }

      if (viewModel.isLoading &&
          viewModel.locations.isEmpty &&
          viewModel.productThresholds.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }

      return ListView(
        padding: EdgeInsets.all(
          Theme.of(context).extension<AppSpacing>()!.medium,
        ),
        children: [
          if (roleNotice != null)
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(roleNotice),
            ),
          if (viewModel.syncMessage != null)
            ListTile(
              leading: const Icon(Icons.cloud_sync_outlined),
              title: Text(viewModel.syncMessage!),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Locations:',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (isManager)
                IconButton(
                  tooltip: 'Add location',
                  onPressed: viewModel.isSaving
                      ? null
                      : () => _showLocationDialog(viewModel),
                  icon: const Icon(Icons.add),
                ),
              IconButton(
                tooltip: 'Sync settings',
                onPressed: viewModel.isSyncing ? null : viewModel.syncNow,
                icon: const Icon(Icons.sync),
              ),
            ],
          ),
          for (final location in viewModel.locations)
            ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: Text(location['name'] as String),
              subtitle: Text(location['address'] as String),
              trailing: isManager
                  ? IconButton(
                      tooltip: 'Edit location',
                      icon: const Icon(Icons.edit),
                      onPressed: viewModel.isSaving
                          ? null
                          : () => _showLocationDialog(
                                viewModel,
                                location: location,
                              ),
                    )
                  : null,
            ),
          const Divider(),
          Text(
            'Low-Stock Thresholds:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final product in viewModel.productThresholds)
            ListTile(
              leading: const Icon(Icons.shopping_bag),
              title: Text(product['name'] as String),
              subtitle: Text(
                '${product['low_stock_threshold']} items',
              ),
              trailing: isManager
                  ? IconButton(
                      tooltip: 'Edit threshold',
                      icon: const Icon(Icons.edit),
                      onPressed: viewModel.isSaving
                          ? null
                          : () => _showThresholdDialog(viewModel, product),
                    )
                  : null,
            ),
        ],
      );
    },
  );
}

Future<void> _showLocationDialog(
  SettingsViewModel viewModel, {
  Map<String, Object?>? location,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(
    text: location?['name'] as String? ?? '',
  );
  final addressController = TextEditingController(
    text: location?['address'] as String? ?? '',
  );
  final messenger = ScaffoldMessenger.of(context);

  try {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(location == null ? 'Add location' : 'Edit location'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a name.'
                    : null,
              ),
              TextFormField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter an address.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final id = location == null
        ? FirebaseFirestore.instance
            .collection('stores')
            .doc('default')
            .collection('locations')
            .doc()
            .id
        : location['id'] as String;
    

    await viewModel.saveLocation(
      id: id,
      name: nameController.text,
      address: addressController.text,
    );
  } on DatabaseException {
    _showMessage(messenger, 'Could not save the location. Check whether its address is already in use.');
  } on ArgumentError catch (error) {
    _showMessage(messenger, error.message.toString());
  } on StateError catch (error) {
    _showMessage(messenger, error.message.toString());
  } finally {
    nameController.dispose();
    addressController.dispose();
  }
}
void _showMessage(
  ScaffoldMessengerState messenger,
  String message,
) {
  if (!mounted || !messenger.mounted) return;

  messenger.showSnackBar(
    SnackBar(content: Text(message)),
  );
}


Future<void> _showThresholdDialog(
  SettingsViewModel viewModel,
  Map<String, Object?> product,
) async {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController(
    text: '${product['low_stock_threshold']}',
  );  
  final messenger = ScaffoldMessenger.of(context);


  try {
    final threshold = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Threshold for ${product['name']}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Low-stock threshold',
              suffixText: 'items',
            ),
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              return parsed == null || parsed < 0
                  ? 'Enter a non-negative whole number.'
                  : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogContext, int.parse(controller.text));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (threshold == null || !mounted) return;

    await viewModel.setLowStockThreshold(
      productId: product['id'] as String,
      threshold: threshold,
    );
  } on DatabaseException {
    _showMessage(messenger,'Could not save the threshold.');
  } on ArgumentError catch (error) {
    _showMessage(messenger, error.message.toString());
  } on StateError catch (error) {
    _showMessage(messenger, error.message.toString());
  } finally {
    controller.dispose();
  }
}

  @override
  void initState() {
    super.initState();
    _initialization = Future<void>.microtask(() {
      return context.read<SettingsViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SettingsViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings'),
        elevation: 10.0,
        actions: [
          IconButton(
            onPressed: () {
              context.read<ThemeProvider>().toggleTheme();
            },
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.sunny
                  : Icons.nightlight_round,
            ),
          ),
          TextButton(
            onPressed: () {
              //allow the user to toggle language (?)
            },
            child: Text('En', style: TextStyle()),
          ),
          IconButton(
            onPressed: () => context.go('/dashboard/settings/profile'),
            icon: Icon(Icons.person),
          ),
        ],
      ),
      body: _buildRoleAwareBody(viewModel),
    );
  }
}
