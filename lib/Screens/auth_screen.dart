import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../theme/app_spacing.dart';

enum AuthPage { signIn, register, resetPassword }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  AuthPage _page = AuthPage.signIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = theme.extension<AppSpacing>()!.medium;
    final title = switch (_page) {
      AuthPage.signIn => 'Sign in',
      AuthPage.register => 'Create account',
      AuthPage.resetPassword => 'Reset password',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('SmartStore Lite')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(gap),
            child: SizedBox(
              width: 360,
              child: Column(
                key: ValueKey(_page),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: theme.textTheme.headlineMedium),
                  SizedBox(height: gap),
                  const TextField(
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: 'Email'),
                  ),
                  if (_page != AuthPage.resetPassword)
                    const TextField(
                      obscureText: true,
                      decoration: InputDecoration(labelText: 'Password'),
                    ),
                  if (_page == AuthPage.register) ...[
                    SizedBox(height: gap),
                    const DropdownMenu<String>(
                      label: Text('Role'),
                      initialSelection: 'Staff',
                      expandedInsets: EdgeInsets.zero,
                      dropdownMenuEntries: [
                        DropdownMenuEntry(value: 'Staff', label: 'Staff'),
                        DropdownMenuEntry(value: 'Manager', label: 'Manager'),
                      ],
                    ),
                  ],
                  SizedBox(height: gap),
                  FilledButton(
                    onPressed: () {
                      if (_page == AuthPage.signIn) {
                        Navigator.of(
                          context,
                        ).pushReplacementNamed(AppRoutes.dashboard);
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('This is a demo screen.')),
                      );
                    },
                    child: Text(title),
                  ),
                  if (_page == AuthPage.signIn) ...[
                    TextButton(
                      onPressed: () =>
                          setState(() => _page = AuthPage.register),
                      child: const Text('Create account'),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _page = AuthPage.resetPassword),
                      child: const Text('Forgot password?'),
                    ),
                  ] else
                    TextButton(
                      onPressed: () => setState(() => _page = AuthPage.signIn),
                      child: const Text('Back to sign in'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
